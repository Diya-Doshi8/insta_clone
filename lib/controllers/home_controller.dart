import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../services/storage_service.dart';

class FriendStory {
  final String userId;
  final String userName;
  final String userImageUrl;
  final List<Map<String, dynamic>> stories;

  FriendStory({
    required this.userId,
    required this.userName,
    required this.userImageUrl,
    required this.stories,
  });
}

class Comment {
  final String id;
  final String authorId;
  final String authorName;
  final String authorImageUrl;
  final String text;
  final DateTime createdAt;

  Comment({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorImageUrl,
    required this.text,
    required this.createdAt,
  });

  factory Comment.fromMap(Map<String, dynamic> map, String id) {
    return Comment(
      id: id,
      authorId: map['authorId'] ?? '',
      authorName: map['authorName'] ?? 'User',
      authorImageUrl: map['authorImageUrl'] ?? '',
      text: map['text'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class FeedPost {
  final String postId;
  final String authorId;
  final String authorName;
  final String authorImageUrl;
  final String imageUrl;
  final String videoUrl;
  final String caption;
  final String location;
  final int likeCount;
  final int commentCount;
  final bool isLiked;
  final bool hideLikeCount;
  final bool turnOffCommenting;
  final DateTime createdAt;

  FeedPost({
    required this.postId,
    required this.authorId,
    required this.authorName,
    required this.authorImageUrl,
    required this.imageUrl,
    this.videoUrl = '',
    required this.caption,
    required this.location,
    required this.likeCount,
    required this.commentCount,
    required this.isLiked,
    required this.hideLikeCount,
    required this.turnOffCommenting,
    required this.createdAt,
  });

  factory FeedPost.fromMap(Map<String, dynamic> map, String id, {String? currentUserId}) {
    final likedBy = List<String>.from(map['likedBy'] ?? []);
    return FeedPost(
      postId: id,
      authorId: map['authorId'] ?? map['userId'] ?? '',
      authorName: map['authorName'] ?? 'Unknown',
      authorImageUrl: map['authorImageUrl'] ?? '',
      imageUrl: map['imageUrl'] ?? '',
      videoUrl: map['videoUrl'] ?? '',
      caption: map['caption'] ?? '',
      location: map['location'] ?? '',
      likeCount: map['likeCount'] ?? 0,
      commentCount: map['commentCount'] ?? 0,
      isLiked: currentUserId != null && likedBy.contains(currentUserId),
      hideLikeCount: map['hideLikeCount'] ?? false,
      turnOffCommenting: map['turnOffCommenting'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class HomeController extends GetxController {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;
  final picker = ImagePicker();

  final currentUserName = ''.obs;
  final currentUserImage = ''.obs;
  final currentUserId = ''.obs;

  final friendStories = <FriendStory>[].obs;
  final feedPosts = <FeedPost>[].obs;
  final likedPostIds = <String>{}.obs;

  final isLoadingStories = true.obs;
  final isLoadingFeed = true.obs;
  final isPosting = false.obs;

  StreamSubscription? _authSub;
  StreamSubscription? _profileSub;
  StreamSubscription? _followSub;
  final List<StreamSubscription> _storySubs = [];

  // Persisted across re-subscriptions so all async listeners share the same map
  final Map<String, FriendStory> _storyMap = {};
  List<String> _storyOrder = [];

  @override
  void onInit() {
    super.onInit();
    _authSub = _auth.authStateChanges().listen((user) {
      if (user != null) {
        currentUserId.value = user.uid;
        _listenToProfile(user.uid);
        _listenToFollowedUsersAndStories(user.uid);
      } else {
        currentUserId.value = '';
        currentUserName.value = '';
        currentUserImage.value = '';
        friendStories.clear();
        feedPosts.clear();
      }
    });
  }

  void _listenToProfile(String uid) {
    _profileSub?.cancel();
    _profileSub = _db.collection('users').doc(uid).snapshots().listen((doc) {
      if (doc.exists) {
        final data = doc.data()!;
        currentUserName.value = data['name'] ?? '';
        currentUserImage.value = data['imageUrl'] ?? '';
      }
    });
  }

  void _listenToFollowedUsersAndStories(String uid) {
    _followSub?.cancel();
    _followSub = _db.collection('users').doc(uid).snapshots().listen((doc) {
      if (!doc.exists) return;
      final data = doc.data()!;
      final following = List<String>.from(data['following'] ?? []);

      // Ensure my own expired stories are gone from cloud so others don't see them
      _cleanupExpiredStories(uid);

      _loadFriendStories(following);
      _loadFeedPosts([...following, uid]);
    });
  }

  Future<void> _cleanupExpiredStories(String uid) async {
    try {
      final now = DateTime.now();
      final storiesSnap = await _db.collection('users').doc(uid).collection('stories').get();
      
      final List<Future> deleteTasks = [];
      for (var d in storiesSnap.docs) {
        final data = d.data();
        final ts = (data['createdAt'] as Timestamp?)?.toDate();
        if (ts != null && now.difference(ts).inHours >= 24) {
          deleteTasks.add(d.reference.delete());
        }
      }
      
      if (deleteTasks.isNotEmpty) {
        await Future.wait(deleteTasks);
        debugPrint('Cleaned up ${deleteTasks.length} expired stories for: $uid');
      }
    } catch (e) {
      debugPrint('Cleanup error: $e');
    }
  }

  Future<void> _loadFriendStories(List<String> mutualIds) async {
    isLoadingStories.value = true;

    // Cancel existing subscriptions before re-subscribing
    for (final sub in _storySubs) sub.cancel();
    _storySubs.clear();

    // Clear the shared map and update the ordering reference
    _storyMap.clear();
    _storyOrder = List<String>.from(mutualIds);

    if (mutualIds.isEmpty) {
      friendStories.clear();
      isLoadingStories.value = false;
      return;
    }

    for (final friendId in mutualIds) {
      final sub = _db
          .collection('users')
          .doc(friendId)
          .collection('stories')
          .orderBy('createdAt', descending: false)
          .snapshots()
          .listen((storiesSnap) async {
        // Fetch the friend's profile document to get name/avatar
        final userDoc = await _db.collection('users').doc(friendId).get();
        if (!userDoc.exists) return;

        final now = DateTime.now();
        final activeStories = storiesSnap.docs.map((d) {
          final data = d.data();
          data['id'] = d.id;
          return data;
        }).where((s) {
          final ts = (s['createdAt'] as Timestamp?)?.toDate();
          return ts == null || now.difference(ts).inHours < 24;
        }).toList();

        if (activeStories.isNotEmpty) {
          // Update the class-level shared map; all listeners converge here
          _storyMap[friendId] = FriendStory(
            userId: friendId,
            userName: userDoc.data()!['name'] ?? 'User',
            userImageUrl: userDoc.data()!['imageUrl'] ?? '',
            stories: activeStories,
          );
        } else {
          _storyMap.remove(friendId);
        }

        // Rebuild the observable list preserving the original mutual-friend order
        _updateFriendStoriesList(_storyMap, _storyOrder);
        isLoadingStories.value = false;
      });
      _storySubs.add(sub);
    }
  }

  void _updateFriendStoriesList(Map<String, FriendStory> storyMap, List<String> order) {
    final List<FriendStory> result = [];
    for (final id in order) {
      if (storyMap.containsKey(id)) result.add(storyMap[id]!);
    }
    friendStories.assignAll(result);
  }


  Future<void> _loadFeedPosts(List<String> userIds) async {
    isLoadingFeed.value = true;
    try {
      final List<FeedPost> loadedPosts = [];
      final uid = currentUserId.value;
      final snap = await _db.collection('posts').where('authorId', whereIn: userIds.take(30).toList()).orderBy('createdAt', descending: true).get();
      
      final newLikedPostIds = <String>{};
      for (var doc in snap.docs) {
        final post = FeedPost.fromMap(doc.data(), doc.id, currentUserId: uid);
        if (post.videoUrl.isNotEmpty) continue; // Explicitly filter reels from home feed
        
        loadedPosts.add(post);
        if (post.isLiked) newLikedPostIds.add(post.postId);
      }
      feedPosts.assignAll(loadedPosts);
      
      // Sync local reactive state natively to real backend boolean checks to prevent double increments cleanly
      likedPostIds.assignAll(newLikedPostIds);
    } catch (e) {
      debugPrint('Feed error: $e');
    } finally {
      isLoadingFeed.value = false;
    }
  }

  Future<void> markStoryAsViewed(String friendId, String storyId) async {
    final uid = currentUserId.value;
    if (uid.isEmpty) return;
    try {
      await _db.collection('users').doc(friendId).collection('stories').doc(storyId).update({
        'viewers': FieldValue.arrayUnion([uid])
      });
    } catch (e) {
      debugPrint('View update error: $e');
    }
  }

  Future<void> reactToFriendStory(String friendId, String storyId, String emoji) async {
    final uid = currentUserId.value;
    if (uid.isEmpty) return;
    try {
      await _db.collection('users').doc(friendId).collection('stories').doc(storyId).update({
        'reactions': FieldValue.arrayUnion([emoji])
      });
    } catch (e) {
      debugPrint('Reaction error: $e');
    }
  }

  Future<void> likeFriendStory(String friendId, String storyId, bool like) async {
    final uid = currentUserId.value;
    if (uid.isEmpty) return;
    try {
      await _db.collection('users').doc(friendId).collection('stories').doc(storyId).update({
        'likedBy': like ? FieldValue.arrayUnion([uid]) : FieldValue.arrayRemove([uid])
      });
    } catch (e) {
      debugPrint('Like friend story error: $e');
    }
  }

  Future<void> toggleLike(FeedPost post) async {
    final uid = currentUserId.value;
    if (uid.isEmpty) return;
    final liked = likedPostIds.contains(post.postId);
    if (liked) {
      likedPostIds.remove(post.postId);
      await _db.collection('posts').doc(post.postId).update({'likeCount': FieldValue.increment(-1), 'likedBy': FieldValue.arrayRemove([uid])});
    } else {
      likedPostIds.add(post.postId);
      await _db.collection('posts').doc(post.postId).update({'likeCount': FieldValue.increment(1), 'likedBy': FieldValue.arrayUnion([uid])});
    }
  }

  Future<void> addComment(String entityId, String text, {String collectionName = 'posts'}) async {
    final uid = currentUserId.value;
    if (uid.isEmpty || text.trim().isEmpty) return;
    try {
      await _db.collection('comments').add({
        'postId': entityId, // Kept 'postId' to avoid breaking existing models/fetching
        'authorId': uid,
        'authorName': currentUserName.value,
        'authorImageUrl': currentUserImage.value,
        'text': text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await _db.collection(collectionName).doc(entityId).update({'commentCount': FieldValue.increment(1)});
    } catch (e) { debugPrint('Comment error: $e'); }
  }

  Future<void> deleteComment(String commentId, String entityId, {String collectionName = 'posts'}) async {
    try {
      await _db.collection('comments').doc(commentId).delete();
      await _db.collection(collectionName).doc(entityId).update({'commentCount': FieldValue.increment(-1)});
      Get.snackbar('Deleted', 'Comment removed', backgroundColor: Colors.black87, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      debugPrint('Delete comment error: $e');
    }
  }

  Stream<List<Comment>> fetchComments(String postId) {
    return _db.collection('comments').where('postId', isEqualTo: postId).snapshots().map((snap) {
      final comments = snap.docs.map((doc) => Comment.fromMap(doc.data(), doc.id)).toList();
      comments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return comments;
    });
  }

  Future<void> createPost({
    required File imageFile, 
    required String caption,
    String location = '',
    bool hideLikeCount = false,
    bool turnOffCommenting = false,
  }) async {
    final uid = currentUserId.value;
    if (uid.isEmpty) return;
    isPosting.value = true;
    try {
      final imageUrl = await StorageService.uploadImage(imageFile);
      if (imageUrl == null) throw 'Upload failed';
      await _db.collection('posts').add({
        'authorId': uid,
        'authorName': currentUserName.value,
        'authorImageUrl': currentUserImage.value,
        'imageUrl': imageUrl,
        'caption': caption,
        'location': location,
        'hideLikeCount': hideLikeCount,
        'turnOffCommenting': turnOffCommenting,
        'likeCount': 0,
        'commentCount': 0,
        'likedBy': [],
        'createdAt': FieldValue.serverTimestamp(),
      });
      refresh();
    } catch (e) { debugPrint('Post failed: $e'); }
    finally { isPosting.value = false; }
  }

  Future<void> deletePost(String postId) async {
    try {
      await _db.collection('posts').doc(postId).delete();
      feedPosts.removeWhere((p) => p.postId == postId);
      refresh();
      Get.snackbar('Deleted', 'Post removed');
    } catch (e) { debugPrint('Delete error: $e'); }
  }

  Future<void> editPost(String postId, {String? newCaption, String? newLocation, bool? hideLikeCount, bool? turnOffCommenting}) async {
    try {
      final updates = <String, dynamic>{};
      if (newCaption != null) updates['caption'] = newCaption;
      if (newLocation != null) updates['location'] = newLocation;
      if (hideLikeCount != null) updates['hideLikeCount'] = hideLikeCount;
      if (turnOffCommenting != null) updates['turnOffCommenting'] = turnOffCommenting;

      await _db.collection('posts').doc(postId).update(updates);
      refresh();
    } catch (e) { debugPrint('Edit error: $e'); }
  }

  @override
  Future<void> refresh() async {
    final uid = currentUserId.value;
    if (uid.isNotEmpty) {
      final userDoc = await _db.collection('users').doc(uid).get();
      final data = userDoc.data() ?? {};
      final following = List<String>.from(data['following'] ?? []);
      
      _loadFriendStories(following);
      _loadFeedPosts([...following, uid]);
    }
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _profileSub?.cancel();
    _followSub?.cancel();
    for (final sub in _storySubs) sub.cancel();
    super.onClose();
  }
}
