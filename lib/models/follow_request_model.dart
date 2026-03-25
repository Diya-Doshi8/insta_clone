import 'package:cloud_firestore/cloud_firestore.dart';

class FollowRequest {
  final String id;
  final String fromId;
  final String fromName;
  final String fromImageUrl;
  final String toId;
  final DateTime timestamp;

  FollowRequest({
    required this.id,
    required this.fromId,
    required this.fromName,
    required this.fromImageUrl,
    required this.toId,
    required this.timestamp,
  });

  factory FollowRequest.fromMap(Map<String, dynamic> map, String id) {
    return FollowRequest(
      id: id,
      fromId: map['fromId'] ?? '',
      fromName: map['fromName'] ?? '',
      fromImageUrl: map['fromImageUrl'] ?? '',
      toId: map['toId'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fromId': fromId,
      'fromName': fromName,
      'fromImageUrl': fromImageUrl,
      'toId': toId,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }
}
