import 'package:cloud_firestore/cloud_firestore.dart';

class ChatUser {
  final String id;
  final String name;
  final String imageUrl;
  final String lastMessage;
  final String lastMessageTime;
  final Timestamp? lastMessageTimestamp; // Added for sorting
  final bool isActive;

  ChatUser({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.lastMessage = '',
    this.lastMessageTime = '',
    this.lastMessageTimestamp,
    this.isActive = false,
  });

  factory ChatUser.fromMap(Map<String, dynamic> map, String id) {
    return ChatUser(
      id: id,
      name: map['name'] ?? 'Unknown User',
      imageUrl: map['imageUrl'] ?? 'https://via.placeholder.com/150',
      isActive: map['isActive'] ?? false,
      lastMessage: map['lastMessage'] ?? '',
      lastMessageTime: map['lastMessageTime'] ?? '',
      lastMessageTimestamp: map['lastMessageTimestamp'] as Timestamp?,
    );
  }
}
