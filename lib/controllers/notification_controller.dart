import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/notification_model.dart';

class NotificationController extends GetxController {
  final _db = FirebaseFirestore.instance;
  final notifications = <UserNotification>[].obs;
  final unreadCount = 0.obs;
  StreamSubscription? _notifSub;

  @override
  void onInit() {
    super.onInit();
    _startListening();
  }

  void _startListening() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    _notifSub?.cancel();
    _notifSub = _db
        .collection('notifications')
        .where('targetUserId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snap) {
      final list = snap.docs
          .map((doc) => UserNotification.fromMap(doc.data(), doc.id))
          .toList();
      notifications.assignAll(list);
      unreadCount.value = list.where((n) => !n.read).length;
      
      // Handle the visual alert (snackbar) for NEW unread notifications
      for (var change in snap.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data != null && data['read'] == false) {
             _showMentionAlert(data);
          }
        }
      }
    });
  }

  void _showMentionAlert(Map<String, dynamic> data) {
    if (data['type'] == 'comment_tag' || data['type'] == 'story_tag') {
      final fromName = data['fromName'] ?? 'Someone';
      final isStory = data['type'] == 'story_tag';
      final isReel = data['isReel'] == true;

      String message = isStory 
          ? "@$fromName mentioned you in their story!" 
          : isReel 
              ? "@$fromName mentioned you in a reel!" 
              : "@$fromName mentioned you in their post!";

      if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();
      Get.snackbar(
        "New Mention",
        message,
        backgroundColor: const Color(0xff764ba2).withOpacity(0.9),
        colorText: Colors.white,
        snackPosition: SnackPosition.TOP,
        margin: const EdgeInsets.all(12),
        duration: const Duration(seconds: 4),
        icon: const Icon(Icons.notifications_active, color: Colors.white),
      );
    }
  }

  Future<void> markAsRead(String notifId) async {
    await _db
        .collection('notifications')
        .doc(notifId)
        .update({'read': true});
  }

  Future<void> markAllAsRead() async {
    final unread = notifications.where((n) => !n.read).toList();
    for (var n in unread) {
      markAsRead(n.id);
    }
  }

  @override
  void onClose() {
    _notifSub?.cancel();
    super.onClose();
  }
}
