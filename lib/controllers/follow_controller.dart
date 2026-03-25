import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import '../models/follow_request_model.dart';
import '../models/chat_user_model.dart';

class FollowController extends GetxController {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  final incomingRequests = <FollowRequest>[].obs;
  final followingIds = <String>[].obs;    // Users I follow
  final followerIds = <String>[].obs;     // Users who follow me
  final sentRequestIds = <String>[].obs;  // Pending outgoing requests
  final mutualFriendIds = <String>[].obs; // Both follow each other = can chat

  // Firestore subscriptions — cancelled and re-created on auth change
  StreamSubscription? _authSub;
  StreamSubscription? _requestsSub;
  StreamSubscription? _profileSub;
  StreamSubscription? _sentSub;
  StreamSubscription? _acceptedSub;
  StreamSubscription? _unfollowedSub;

  String? _currentUid; // cached uid of the signed-in user

  @override
  void onInit() {
    super.onInit();
    // Wait for Firebase Auth to emit the real signed-in user
    // (currentUser is null on cold start until the auth state is restored)
    _authSub = _auth.authStateChanges().listen((user) {
      if (user == null) {
        // Signed out — clear everything
        _currentUid = null;
        _cancelDataSubs();
        incomingRequests.clear();
        followingIds.clear();
        followerIds.clear();
        sentRequestIds.clear();
        mutualFriendIds.clear();
      } else if (user.uid != _currentUid) {
        // A (new) user signed in — set up fresh listeners
        _currentUid = user.uid;
        _cancelDataSubs();
        _listenToIncomingRequests(user.uid);
        _listenToMyProfile(user.uid);
        _listenToSentRequests(user.uid);
        _listenToAcceptedRequests(user.uid);
        _listenToUnfollowedNotifications(user.uid);
      }
    });
  }

  void _cancelDataSubs() {
    _requestsSub?.cancel();
    _profileSub?.cancel();
    _sentSub?.cancel();
    _acceptedSub?.cancel();
    _unfollowedSub?.cancel();
  }

  void _listenToIncomingRequests(String uid) {
    _requestsSub = _db
        .collection('users')
        .doc(uid)
        .collection('follow_requests')
        .snapshots()
        .listen((snap) {
      incomingRequests.assignAll(
        snap.docs
            .map((doc) => FollowRequest.fromMap(doc.data(), doc.id))
            .toList(),
      );
    });
  }

  void _listenToMyProfile(String uid) {
    _profileSub = _db.collection('users').doc(uid).snapshots().listen((doc) {
      if (doc.exists) {
        final data = doc.data();
        final following = List<String>.from(data?['following'] ?? []);
        final followers = List<String>.from(data?['followers'] ?? []);

        followingIds.assignAll(following);
        followerIds.assignAll(followers);

        // Mutual friends = users I follow AND who follow me back
        final mutual = following.where((id) => followers.contains(id)).toList();
        mutualFriendIds.assignAll(mutual);
      }
    });
  }

  void _listenToSentRequests(String uid) {
    _sentSub = _db
        .collection('users')
        .doc(uid)
        .collection('sent_requests')
        .snapshots()
        .listen((snap) {
      sentRequestIds.assignAll(snap.docs.map((doc) => doc.id).toList());
    });
  }

  void _listenToAcceptedRequests(String uid) {
    _acceptedSub = _db.collection('users').doc(uid).collection('accepted_requests').snapshots().listen((snap) {
      for (var change in snap.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final acceptedByUid = change.doc.id;
          _db.collection('users').doc(uid).update({
            'following': FieldValue.arrayUnion([acceptedByUid]),
            'followers': FieldValue.arrayUnion([acceptedByUid]),
          }).then((_) {
            change.doc.reference.delete();
          }).catchError((_) {});
        }
      }
    });
  }

  void _listenToUnfollowedNotifications(String uid) {
    _unfollowedSub = _db.collection('users').doc(uid).collection('unfollowed_notifications').snapshots().listen((snap) {
      for (var change in snap.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final unfollowedByUid = change.doc.id;
          _db.collection('users').doc(uid).update({
            'following': FieldValue.arrayRemove([unfollowedByUid]),
            'followers': FieldValue.arrayRemove([unfollowedByUid]),
          }).then((_) {
            change.doc.reference.delete();
          }).catchError((_) {});
        }
      }
    });
  }

  // ─── Actions ────────────────────────────────────────────────────────────────

  Future<void> sendFollowRequest(ChatUser targetUser) async {
    final uid = _currentUid ?? _auth.currentUser?.uid;
    if (uid == null) return;

    // Guard: don't send if already friends or request already sent
    if (mutualFriendIds.contains(targetUser.id) ||
        sentRequestIds.contains(targetUser.id)) {
      return;
    }

    // Get current user details
    final currentUserDoc = await _db.collection('users').doc(uid).get();
    final currentUserName = currentUserDoc.data()?['name'] ?? 'User';
    final currentUserImg = currentUserDoc.data()?['imageUrl'] ?? '';

    final request = FollowRequest(
      id: uid,
      fromId: uid,
      fromName: currentUserName,
      fromImageUrl: currentUserImg,
      toId: targetUser.id,
      timestamp: DateTime.now(),
    );

    // Write to target user's incoming requests sub-collection
    await _db
        .collection('users')
        .doc(targetUser.id)
        .collection('follow_requests')
        .doc(uid)
        .set(request.toMap());

    // Write to our own sent_requests sub-collection (for UI state tracking)
    await _db
        .collection('users')
        .doc(uid)
        .collection('sent_requests')
        .doc(targetUser.id)
        .set({'timestamp': FieldValue.serverTimestamp()});

    Get.snackbar(
      'Request Sent ✉️',
      'Follow request sent to ${targetUser.name}',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> acceptRequest(FollowRequest request) async {
    final uid = _currentUid ?? _auth.currentUser?.uid;
    if (uid == null) return;

    // Make the connection mutual in one logical batch:
    // uid follows request.fromId  AND  request.fromId follows uid
    await _db.collection('users').doc(uid).update({
      'followers': FieldValue.arrayUnion([request.fromId]),
      'following': FieldValue.arrayUnion([request.fromId]),
    });

    try {
      await _db.collection('users').doc(request.fromId).update({
        'following': FieldValue.arrayUnion([uid]),
        'followers': FieldValue.arrayUnion([uid]),
      });
    } catch (e) {
      // Permission Denied fallback: Subcollections are typically open.
      // Ask them to self-update their list.
      await _db.collection('users').doc(request.fromId).collection('accepted_requests').doc(uid).set({'timestamp': FieldValue.serverTimestamp()}).catchError((_) {});
    }

    // Clean up request documents
    await Future.wait([
      // Remove from OUR incoming
      _db
          .collection('users')
          .doc(uid)
          .collection('follow_requests')
          .doc(request.fromId)
          .delete(),
      // Remove from THEIR sent_requests
      _db
          .collection('users')
          .doc(request.fromId)
          .collection('sent_requests')
          .doc(uid)
          .delete(),
      // Also clean up any reverse pending request just in case
      _db
          .collection('users')
          .doc(request.fromId)
          .collection('follow_requests')
          .doc(uid)
          .delete()
          .catchError((_) {}),
      _db
          .collection('users')
          .doc(uid)
          .collection('sent_requests')
          .doc(request.fromId)
          .delete()
          .catchError((_) {}),
    ]);

    Get.snackbar(
      'Connected! 🎉',
      'You and ${request.fromName} are now friends. Chat is enabled!',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> rejectRequest(FollowRequest request) async {
    final uid = _currentUid ?? _auth.currentUser?.uid;
    if (uid == null) return;

    await Future.wait([
      _db
          .collection('users')
          .doc(uid)
          .collection('follow_requests')
          .doc(request.fromId)
          .delete(),
      _db
          .collection('users')
          .doc(request.fromId)
          .collection('sent_requests')
          .doc(uid)
          .delete(),
    ]);

    Get.snackbar(
      'Declined',
      'Follow request from ${request.fromName} declined.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> cancelSentRequest(
    String targetUserId,
    String targetUserName,
  ) async {
    final uid = _currentUid ?? _auth.currentUser?.uid;
    if (uid == null) return;

    await Future.wait([
      // Remove from target's incoming requests
      _db
          .collection('users')
          .doc(targetUserId)
          .collection('follow_requests')
          .doc(uid)
          .delete(),
      // Remove from our sent_requests
      _db
          .collection('users')
          .doc(uid)
          .collection('sent_requests')
          .doc(targetUserId)
          .delete(),
    ]);

    Get.snackbar(
      'Request Cancelled',
      'Follow request to $targetUserName cancelled.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> unfollow(String targetUserId) async {
    final uid = _currentUid ?? _auth.currentUser?.uid;
    if (uid == null) return;

    // Remove mutual connection
    await _db.collection('users').doc(uid).update({
      'following': FieldValue.arrayRemove([targetUserId]),
      'followers': FieldValue.arrayRemove([targetUserId]),
    });

    try {
      await _db.collection('users').doc(targetUserId).update({
        'followers': FieldValue.arrayRemove([uid]),
        'following': FieldValue.arrayRemove([uid]),
      });
    } catch (e) {
      await _db.collection('users').doc(targetUserId).collection('unfollowed_notifications').doc(uid).set({'timestamp': FieldValue.serverTimestamp()}).catchError((_) {});
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  bool isFollowing(String userId) => followingIds.contains(userId);
  bool isFollowedBy(String userId) => followerIds.contains(userId);
  bool isRequestSent(String userId) => sentRequestIds.contains(userId);
  bool isMutualFriend(String userId) => mutualFriendIds.contains(userId);

  /// 'friends' | 'requested' | 'none'
  String getRelationshipStatus(String userId) {
    if (isMutualFriend(userId)) return 'friends';
    if (isRequestSent(userId)) return 'requested';
    return 'none';
  }

  @override
  void onClose() {
    _authSub?.cancel();
    _cancelDataSubs();
    super.onClose();
  }
}
