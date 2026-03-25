import 'dart:io';

enum MediaType { image, video }

class Story {
  File file;
  final MediaType media;
  final Duration duration;
  bool isLiked;
  int likeCount;
  String? caption;
  final DateTime createdAt;
  int viewCount;

  List<String> taggedUsers;
  List<String> reactions;
  String? firestoreId;

  Story({
    required this.file,
    required this.media,
    required this.duration,
    this.isLiked = false,
    this.likeCount = 0,
    this.viewCount = 0,
    this.caption,
    DateTime? createdAt,
    List<String>? taggedUsers,
    List<String>? reactions,
    this.firestoreId,
  }) : createdAt = createdAt ?? DateTime.now(),
       taggedUsers = taggedUsers ?? [],
       reactions = reactions ?? [];

  /// Returns a human-readable relative time string
  String get relativeTime {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Map<String, dynamic> toJson() {
    return {
      'filePath': file.path,
      'media': media.toString(),
      'duration': duration.inMilliseconds,
      'isLiked': isLiked,
      'likeCount': likeCount,
      'caption': caption,
      'createdAt': createdAt.toIso8601String(),
      'taggedUsers': taggedUsers,
      'reactions': reactions,
      'firestoreId': firestoreId,
      'viewCount': viewCount,
    };
  }

  factory Story.fromJson(Map<String, dynamic> json) {
    return Story(
      file: File(json['filePath']),
      media: MediaType.values.firstWhere(
        (e) => e.toString() == json['media'],
        orElse: () => MediaType.image,
      ),
      duration: Duration(milliseconds: json['duration'] ?? 5000),
      isLiked: json['isLiked'] ?? false,
      likeCount: json['likeCount'] ?? 0,
      caption: json['caption'],
      createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
      taggedUsers: List<String>.from(json['taggedUsers'] ?? []),
      reactions: List<String>.from(json['reactions'] ?? []),
      firestoreId: json['firestoreId'],
      viewCount: json['viewCount'] ?? 0,
    );
  }
}
