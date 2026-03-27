import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../controllers/notification_controller.dart';
import '../controllers/follow_controller.dart';
import '../models/notification_model.dart';
import 'follow_requests_screen.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final notifCtrl = Get.find<NotificationController>();
    final followCtrl = Get.find<FollowController>();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text(
          'Activity',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 22),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
      ),
      body: Obx(() {
        final hasFollowRequests = followCtrl.incomingRequests.isNotEmpty;
        final hasNotifications = notifCtrl.notifications.isNotEmpty;

        if (!hasFollowRequests && !hasNotifications) {
          return _buildEmptyState();
        }

        return ListView(
          children: [
            if (hasFollowRequests) _buildFollowRequestsTile(followCtrl),
            const Divider(color: Colors.white12, height: 1),
            ...notifCtrl.notifications.map((n) => _NotificationTile(notification: n, controller: notifCtrl)),
          ],
        );
      }),
    );
  }

  Widget _buildFollowRequestsTile(FollowController followCtrl) {
    return ListTile(
      onTap: () => Get.to(() => const FollowRequestsScreen()),
      leading: Stack(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.white12,
            child: Icon(Icons.person_add_outlined, color: Colors.white),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              width: 12, height: 12,
              decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
            ),
          )
        ],
      ),
      title: const Text('Follow Requests', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      subtitle: Text('Approve or ignore requests', style: TextStyle(color: Colors.white.withOpacity(0.5))),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: Colors.blueAccent, borderRadius: BorderRadius.circular(12)),
            child: Text('${followCtrl.incomingRequests.length}', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right, color: Colors.white24),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.favorite_border, size: 80, color: Colors.white24),
          const SizedBox(height: 20),
          const Text('No Activity Yet', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text('When someone likes or comments on\nyour posts, you\'ll see it here.', 
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withOpacity(0.5)),
          ),
        ],
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final UserNotification notification;
  final NotificationController controller;

  const _NotificationTile({required this.notification, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () {
        controller.markAsRead(notification.id);
        // In a real app, navigate to the specific post/reel
      },
      leading: CircleAvatar(
        backgroundColor: Colors.white10,
        backgroundImage: notification.fromImageUrl.isNotEmpty ? NetworkImage(notification.fromImageUrl) : null,
        child: notification.fromImageUrl.isEmpty ? Text(notification.fromName[0].toUpperCase()) : null,
      ),
      title: RichText(
        text: TextSpan(
          children: [
            TextSpan(text: '${notification.fromName} ', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            TextSpan(
              text: notification.type == 'comment_tag' 
                  ? 'mentioned you in a ${notification.isReel ? 'reel' : 'post'}.' 
                  : 'mentioned you in their story.',
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (notification.text.isNotEmpty)
            Text(notification.text, style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            DateFormat('MMM d, h:mm a').format(notification.createdAt),
            style: TextStyle(color: Colors.white24, fontSize: 10),
          ),
        ],
      ),
      trailing: !notification.read 
          ? Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle))
          : null,
    );
  }
}
