import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../controllers/story_controller.dart';

class UserInfo extends StatelessWidget {
  final bool showCloseButton;
  final VoidCallback? onClose;

  const UserInfo({super.key, this.showCloseButton = true, this.onClose});

  @override
  Widget build(BuildContext context) {
    // Get currently authenticated user
    final currentUser = FirebaseAuth.instance.currentUser;
    // Default fallback name
    String defaultName = currentUser?.email?.split('@')[0] ?? 'User';
    String defaultImage =
        'https://i.pravatar.cc/150?u=${currentUser?.uid ?? 'default'}';

    return StreamBuilder<DocumentSnapshot>(
      // Stream the user doc from firestore to get live updates to profile image/name if added later
      stream: currentUser != null
          ? FirebaseFirestore.instance
                .collection('users')
                .doc(currentUser.uid)
                .snapshots()
          : const Stream.empty(),
      builder: (context, snapshot) {
        String displayName = defaultName;
        String displayImage = defaultImage;

        if (snapshot.hasData && snapshot.data!.exists) {
          final data = snapshot.data!.data() as Map<String, dynamic>;
          displayName = data['name'] ?? defaultName;
          displayImage = data['imageUrl'] ?? defaultImage;
        }

        return Row(
          children: <Widget>[
            // Avatar with gradient story-ring
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFf9ce34),
                    Color(0xFFee2a7b),
                    Color(0xFF6228d7),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black,
                ),
                child: CircleAvatar(
                  radius: 18.0,
                  backgroundColor: Colors.grey,
                  backgroundImage: NetworkImage(displayImage),
                ),
              ),
            ),
            const SizedBox(width: 10.0),
            // Username + relative time
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    displayName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      shadows: [
                        Shadow(
                          color: Colors.black45,
                          offset: Offset(0, 1),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const _RelativeTime(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Reactive relative-time label from the current story
class _RelativeTime extends GetView<StoryController> {
  const _RelativeTime();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (!Get.isRegistered<StoryController>()) {
        return const SizedBox.shrink();
      }
      final stories = controller.stories;
      if (stories.isEmpty) return const SizedBox.shrink();
      final idx = controller.currentIndex.value.clamp(0, stories.length - 1);
      final time = stories[idx].relativeTime;
      return Text(
        time,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 11,
          fontWeight: FontWeight.w400,
        ),
      );
    });
  }
}
