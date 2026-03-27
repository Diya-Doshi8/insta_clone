import 'package:cloud_firestore/cloud_firestore.dart';

class UserNotification {
  final String id;
  final String targetUserId;
  final String type; // 'comment_tag', 'story_tag', 'follow_request', 'new_follower'
  final String fromId;
  final String fromName;
  final String fromImageUrl;
  final String entityId; // Post ID, Reel ID, or Story ID
  final String collectionName; // 'posts', 'reels', etc.
  final String text; // The comment text or message
  final bool isReel;
  final bool read;
  final DateTime createdAt;

  UserNotification({
    required this.id,
    required this.targetUserId,
    required this.type,
    required this.fromId,
    required this.fromName,
    required this.fromImageUrl,
    required this.entityId,
    required this.collectionName,
    required this.text,
    this.isReel = false,
    this.read = false,
    required this.createdAt,
  });

  factory UserNotification.fromMap(Map<String, dynamic> map, String id) {
    return UserNotification(
      id: id,
      targetUserId: map['targetUserId'] ?? '',
      type: map['type'] ?? '',
      fromId: map['fromId'] ?? '',
      fromName: map['fromName'] ?? '',
      fromImageUrl: map['fromImageUrl'] ?? '',
      entityId: map['entityId'] ?? '',
      collectionName: map['collectionName'] ?? 'posts',
      text: map['text'] ?? '',
      isReel: map['isReel'] ?? false,
      read: map['read'] ?? false,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'targetUserId': targetUserId,
      'type': type,
      'fromId': fromId,
      'fromName': fromName,
      'fromImageUrl': fromImageUrl,
      'entityId': entityId,
      'collectionName': collectionName,
      'text': text,
      'isReel': isReel,
      'read': read,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
