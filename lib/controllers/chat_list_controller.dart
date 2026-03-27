import 'dart:async';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../models/chat_user_model.dart';
import '../models/message_model.dart';
import '../controllers/follow_controller.dart';

class ChatListController extends GetxController {
  final chatUsers = <ChatUser>[].obs;
  final searchUsers = <ChatUser>[].obs;
  final searchText = ''.obs;
  final isSearching = false.obs;
  final sentToUids = <String>{}.obs;

  StreamSubscription? _authSub;
  StreamSubscription? _usersSub;

  List<ChatUser> _allUsers = [];
  String? _currentUid;

  FollowController get _followCtrl => Get.find<FollowController>();

  @override
  void onInit() {
    super.onInit();

    // Debounce the search field
    debounce(
      searchText,
      (_) => _filterUsers(),
      time: const Duration(milliseconds: 300),
    );

    // Re-filter instantly whenever the mutual-friends list changes
    ever(_followCtrl.mutualFriendIds, (_) => _filterUsers());

    // Wait for auth to resolve before setting up Firestore listeners
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        _currentUid = null;
        _cancelDataSubs();
        _allUsers = [];
        chatUsers.clear();
        searchUsers.clear();
      } else if (user.uid != _currentUid) {
        _currentUid = user.uid;
        _cancelDataSubs();
        _listenToUsers(user.uid);
      }
    });
  }

  void _cancelDataSubs() {
    _usersSub?.cancel();
  }

  void _listenToUsers(String currentUserId) {
    // Listen to ALL users except self, update whenever Firestore changes
    _usersSub = FirebaseFirestore.instance
        .collection('users')
        .snapshots()
        .listen((snapshot) {
      final List<ChatUser> users = [];

      for (var doc in snapshot.docs) {
        if (doc.id == currentUserId) continue;

        // Auto-Heal mutual friendships: If another user already follows us, but our local array
        // rejected the cross-update due to Firebase permissions, we naturally heal our own document!
        final followers = List<String>.from(doc.data()['followers'] ?? []);
        if (followers.contains(currentUserId)) {
          if (!_followCtrl.followingIds.contains(doc.id)) {
            FirebaseFirestore.instance.collection('users').doc(currentUserId).update({
              'following': FieldValue.arrayUnion([doc.id]),
              'followers': FieldValue.arrayUnion([doc.id]),
            }).catchError((_) {});

            FirebaseFirestore.instance
                .collection('users')
                .doc(currentUserId)
                .collection('sent_requests')
                .doc(doc.id)
                .delete()
                .catchError((_) {});
          }
        }

        users.add(ChatUser.fromMap(doc.data(), doc.id));
      }

      // Sort: most recent message first, then users with no message at the end
      users.sort((a, b) {
        final aTime = a.lastMessageTimestamp;
        final bTime = b.lastMessageTimestamp;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });

      _allUsers = users;
      _filterUsers();
    });
  }

  void updateSearchText(String text) {
    searchText.value = text;
    // We remain in searching state once started, until cancelled explicitly or naturally resolved
    if (text.isNotEmpty) isSearching.value = true;
    _filterUsers();
  }

  void _filterUsers() {
    final mutualIds = _followCtrl.mutualFriendIds;

    // If searching, always do search logic
    if (isSearching.value) {
      if (searchText.value.isEmpty) {
        // Show suggestions globally
        searchUsers.assignAll(_allUsers);
      } else {
        final query = searchText.value.toLowerCase();
        searchUsers.assignAll(
          _allUsers.where((u) => u.name.toLowerCase().contains(query)).toList(),
        );
      }
      chatUsers.clear();
    } else {
      // Default view: only mutual friends (chat-enabled)
      chatUsers.assignAll(
        _allUsers.where((u) => mutualIds.contains(u.id)).toList(),
      );
      searchUsers.clear();
    }
  }

  void showSuggestions() {
    isSearching.value = true;
    _filterUsers();
  }

  void cancelSearch() {
    searchText.value = '';
    isSearching.value = false;
    _filterUsers();
  }

  Future<void> sendSharedPost(ChatUser targetUser, {required String? postId, required String? postImageUrl, bool isReel = false}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || postId == null) return;

    final chatId = (uid.compareTo(targetUser.id) < 0) ? '${uid}_${targetUser.id}' : '${targetUser.id}_$uid';

    final newMessage = Message(
      senderId: uid,
      text: isReel ? 'Shared a reel' : 'Shared a post',
      timestamp: DateTime.now(),
      isMe: true,
      isSharedPost: true,
      sharedPostId: postId,
      sharedPostImageUrl: postImageUrl,
      isReel: isReel,
    );

    try {
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .add(newMessage.toMap());

      // Update recent message for both users
      final text = isReel ? 'Shared a reel' : 'Shared a post';
      final timeStr = "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";

      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'lastMessage': text,
        'lastMessageTime': timeStr,
        'lastMessageTimestamp': FieldValue.serverTimestamp(),
        'chattedWith': FieldValue.arrayUnion([targetUser.id]),
      });

      await FirebaseFirestore.instance.collection('users').doc(targetUser.id).update({
        'lastMessage': text,
        'lastMessageTime': timeStr,
        'lastMessageTimestamp': FieldValue.serverTimestamp(),
        'chattedWith': FieldValue.arrayUnion([uid]),
      });

      Get.snackbar(
        'Shared!',
        'Sent to ${targetUser.name}',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.white12,
        colorText: Colors.white,
        duration: const Duration(seconds: 1),
      );
      
      sentToUids.add(targetUser.id);
    } catch (e) {
      debugPrint('Share error: $e');
      Get.snackbar('Error', 'Failed to share content');
    }
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _cancelDataSubs();
    super.onClose();
  }
}
