import 'package:cloud_firestore/cloud_firestore.dart';

class Reel {
  String id;
  String userId;
  String userName;
  String userImageUrl;
  String videoUrl;
  String caption;
  int likeCount;
  List<String> likedBy;
  int commentCount;
  Timestamp? createdAt;

  Reel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userImageUrl,
    required this.videoUrl,
    required this.caption,
    this.likeCount = 0,
    this.likedBy = const [],
    this.commentCount = 0,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'authorId': userId,
      'authorName': userName,
      'authorImageUrl': userImageUrl,
      'imageUrl': '', // Compatible with posts collection
      'videoUrl': videoUrl,
      'caption': caption,
      'location': '',
      'likeCount': likeCount,
      'likedBy': likedBy,
      'commentCount': commentCount,
      'hideLikeCount': false,
      'turnOffCommenting': false,
      'createdAt': createdAt ?? FieldValue.serverTimestamp(),
    };
  }

  factory Reel.fromMap(Map<String, dynamic> map, String id) {
    return Reel(
      id: id,
      userId: map['authorId'] ?? map['userId'] ?? '',
      userName: map['authorName'] ?? map['userName'] ?? 'User',
      userImageUrl: map['authorImageUrl'] ?? map['userImageUrl'] ?? '',
      videoUrl: map['videoUrl'] ?? '',
      caption: map['caption'] ?? '',
      likeCount: map['likeCount'] ?? 0,
      likedBy: List<String>.from(map['likedBy'] ?? []),
      commentCount: map['commentCount'] ?? 0,
      createdAt: map['createdAt'] as Timestamp?,
    );
  }
}
