import 'package:cloud_firestore/cloud_firestore.dart';

class Message {
  final String id;
  final String senderId;
  final String text;
  final String? imageUrl;
  final DateTime timestamp;
  final bool isMe;
  final bool isStoryTag;
  final String? storyMediaUrl;
  final String? originalCaption;
  final List<String>? originalTaggedUsers;
  
  // Shared Post/Reel fields
  final bool isSharedPost;
  final String? sharedPostId;
  final String? sharedPostImageUrl;
  final bool isReel;

  Message({
    this.id = '',
    required this.senderId,
    required this.text,
    this.imageUrl,
    required this.timestamp,
    required this.isMe,
    this.isStoryTag = false,
    this.storyMediaUrl,
    this.originalCaption,
    this.originalTaggedUsers,
    this.isSharedPost = false,
    this.sharedPostId,
    this.sharedPostImageUrl,
    this.isReel = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'text': text,
      'imageUrl': imageUrl,
      'timestamp': Timestamp.fromDate(timestamp),
      'isStoryTag': isStoryTag,
      'storyMediaUrl': storyMediaUrl,
      'originalCaption': originalCaption,
      'originalTaggedUsers': originalTaggedUsers,
      'isSharedPost': isSharedPost,
      'sharedPostId': sharedPostId,
      'sharedPostImageUrl': sharedPostImageUrl,
      'isReel': isReel,
    };
  }

  factory Message.fromMap(
    Map<String, dynamic> map,
    String currentUserId,
    String docId,
  ) {
    return Message(
      id: docId,
      senderId: map['senderId'] ?? '',
      text: map['text'] ?? '',
      imageUrl: map['imageUrl'],
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isMe: map['senderId'] == currentUserId,
      isStoryTag: map['isStoryTag'] ?? false,
      storyMediaUrl: map['storyMediaUrl'],
      originalCaption: map['originalCaption'],
      originalTaggedUsers: map['originalTaggedUsers'] != null
          ? List<String>.from(map['originalTaggedUsers'])
          : null,
      isSharedPost: map['isSharedPost'] ?? false,
      sharedPostId: map['sharedPostId'],
      sharedPostImageUrl: map['sharedPostImageUrl'],
      isReel: map['isReel'] ?? false,
    );
  }
}
