import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import '../controllers/chat_list_controller.dart';
import '../controllers/follow_controller.dart';
import '../models/chat_user_model.dart';
import '../models/message_model.dart';
import '../services/storage_service.dart';
import 'chat_screen.dart';
import 'follow_requests_screen.dart';

class ChatListScreen extends StatelessWidget {
  final controller = Get.put(ChatListController());
  final followCtrl = Get.find<FollowController>();

  ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff141E30), Color(0xff243B55)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAppBar(),
              _buildSearchBar(),
              Expanded(
                child: Obx(() {
                  if (controller.isSearching.value) {
                    return _buildSearchResults();
                  }
                  return _buildChatList();
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Chats',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
          // Follow Requests Bell
          Obx(() {
            final count = followCtrl.incomingRequests.length;
            return Stack(
              alignment: Alignment.topRight,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.person_add_outlined,
                    color: Colors.white,
                    size: 26,
                  ),
                  onPressed: () => Get.to(() => const FollowRequestsScreen()),
                ),
                if (count > 0)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 18,
                        minHeight: 18,
                      ),
                      child: Text(
                        '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            );
          }),
          IconButton(
            icon: const Icon(Icons.edit_note, color: Colors.white, size: 28),
            onPressed: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: TextField(
          onTap: () => controller.showSuggestions(),
          onChanged: controller.updateSearchText,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Search people...',
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
            prefixIcon: Icon(
              Icons.search,
              color: Colors.white.withOpacity(0.5),
            ),
            suffixIcon: Obx(() => controller.isSearching.value
                ? IconButton(
                    icon: Icon(
                      Icons.clear,
                      color: Colors.white.withOpacity(0.5),
                      size: 20,
                    ),
                    onPressed: () {
                      controller.cancelSearch();
                    },
                  )
                : const SizedBox.shrink()),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildChatList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildActiveUsers(),
        Obx(() {
          if (followCtrl.mutualFriendIds.isNotEmpty) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Messages',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          }
          return const SizedBox.shrink();
        }),
        Expanded(
          child: Obx(() {
            if (followCtrl.mutualFriendIds.isEmpty) {
              return _buildEmptyState();
            }
            if (controller.chatUsers.isEmpty) {
              return _buildNoMessagesState();
            }
            return ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 20),
              itemCount: controller.chatUsers.length,
              itemBuilder: (context, index) {
                final user = controller.chatUsers[index];
                return _ChatUserTile(user: user);
              },
            );
          }),
        ),
      ],
    );
  }

  Widget _buildSearchResults() {
    return Obx(() {
      final users = controller.searchUsers;
      if (users.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, color: Colors.white38, size: 64),
              const SizedBox(height: 16),
              const Text(
                'No users found',
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            ],
          ),
        );
      }

      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];
          return _SearchUserTile(user: user, followCtrl: followCtrl);
        },
      );
    });
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.people_outline,
                size: 50,
                color: Colors.white38,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'No friends yet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Search for people above and send them a follow request. '
              'Once they accept, you can start chatting!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
              ),
              icon: const Icon(Icons.person_search, color: Colors.white),
              label: const Text(
                'Find People',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                controller.showSuggestions();
              },
            ),
            const SizedBox(height: 16),
            Obx(() {
              final count = followCtrl.incomingRequests.length;
              if (count == 0) return const SizedBox.shrink();
              return OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white30),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24)),
                ),
                icon: const Icon(Icons.notifications_outlined),
                label: Text(
                  'View $count pending request${count > 1 ? 's' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onPressed: () => Get.to(() => const FollowRequestsScreen()),
              );
            }),
          ],
        ),
      ),
    ));
  }

  Widget _buildNoMessagesState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.chat_bubble_outline,
              size: 60,
              color: Colors.white24,
            ),
            const SizedBox(height: 16),
            const Text(
              'No messages yet',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start a conversation with one of your friends!',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.4),
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveUsers() {
    return Obx(() {
      final activeUsers = controller.chatUsers
          .where((u) => u.isActive && followCtrl.isMutualFriend(u.id))
          .toList();
      if (activeUsers.isEmpty) return const SizedBox.shrink();

      return SizedBox(
        height: 110,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: activeUsers.length,
          itemBuilder: (context, index) {
            final user = activeUsers[index];
            return Padding(
              padding: const EdgeInsets.only(right: 16),
              child: GestureDetector(
                onTap: () => Get.to(() => ChatScreen(user: user)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.blueAccent,
                              width: 2,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 28,
                            backgroundImage: NetworkImage(user.imageUrl),
                          ),
                        ),
                        Positioned(
                          right: 2,
                          bottom: 2,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: Colors.greenAccent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xff141E30),
                                width: 3,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      user.name.split('_').first,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

/// Tile shown in the SEARCH results: shows the user with follow/pending/message action
class _SearchUserTile extends StatelessWidget {
  final ChatUser user;
  final FollowController followCtrl;

  const _SearchUserTile({required this.user, required this.followCtrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Row(
        children: [
          // Avatar with online indicator
          Stack(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundImage: user.imageUrl.isNotEmpty &&
                        !user.imageUrl.contains('via.placeholder')
                    ? NetworkImage(user.imageUrl)
                    : null,
                backgroundColor: Colors.blueGrey.shade800,
                child: (user.imageUrl.isEmpty ||
                        user.imageUrl.contains('via.placeholder'))
                    ? Text(
                        user.name.isNotEmpty
                            ? user.name[0].toUpperCase()
                            : '?',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      )
                    : null,
              ),
              if (user.isActive)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: Colors.greenAccent,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xff141E30), width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                Obx(() {
                  final status = followCtrl.getRelationshipStatus(user.id);
                  String statusLabel = '';
                  Color statusColor = Colors.white54;
                  if (status == 'friends') {
                    statusLabel = '✓ Friends · Can chat';
                    statusColor = Colors.greenAccent.shade400;
                  } else if (status == 'requested') {
                    statusLabel = 'Request sent';
                    statusColor = Colors.amber.shade400;
                  }
                  if (statusLabel.isEmpty) return const SizedBox.shrink();
                  return Text(
                    statusLabel,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Obx(() {
            final status = followCtrl.getRelationshipStatus(user.id);

            if (status == 'friends') {
              // Can open chat
              return ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff007cf0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const Icon(Icons.chat_bubble_outline,
                    color: Colors.white, size: 16),
                label: const Text(
                  'Message',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
                onPressed: () => Get.to(() => ChatScreen(user: user)),
              );
            } else if (status == 'requested') {
              // Already sent, allow cancel
              return OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.amber.shade400,
                  side: BorderSide(color: Colors.amber.shade400),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                onPressed: () => _confirmCancelRequest(user),
                child: const Text(
                  'Requested',
                  style: TextStyle(fontSize: 13),
                ),
              );
            } else {
              // Send follow request
              return ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const Icon(Icons.person_add_outlined,
                    color: Colors.white, size: 16),
                label: const Text(
                  'Follow',
                  style: TextStyle(color: Colors.white, fontSize: 13),
                ),
                onPressed: () => followCtrl.sendFollowRequest(user),
              );
            }
          }),
        ],
      ),
    );
  }

  void _confirmCancelRequest(ChatUser user) {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Cancel Request?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Cancel your follow request to ${user.name}?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('No', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () {
              Get.back();
              followCtrl.cancelSentRequest(user.id, user.name);
            },
            child:
                const Text('Cancel Request', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _ChatUserTile extends StatelessWidget {
  final ChatUser user;

  const _ChatUserTile({required this.user});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => Get.to(() => ChatScreen(user: user)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundImage: user.imageUrl.isNotEmpty &&
                          !user.imageUrl.contains('via.placeholder')
                      ? NetworkImage(user.imageUrl)
                      : null,
                  backgroundColor: Colors.blueGrey.shade800,
                  child: (user.imageUrl.isEmpty ||
                          user.imageUrl.contains('via.placeholder'))
                      ? Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 22,
                          ),
                        )
                      : null,
                ),
                if (user.isActive)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: Colors.greenAccent,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xff141E30),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildLastMessageStream(),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: Icon(
                Icons.camera_alt_outlined,
                color: Colors.white.withOpacity(0.4),
                size: 26,
              ),
              onPressed: () async {
                final ImagePicker picker = ImagePicker();
                final XFile? image = await picker.pickImage(
                  source: ImageSource.camera,
                  imageQuality: 70,
                );

                if (image == null) return;

                final currentUserId =
                    FirebaseAuth.instance.currentUser?.uid;
                if (currentUserId == null) return;

                final chatId = (currentUserId.compareTo(user.id) < 0)
                    ? '${currentUserId}_${user.id}'
                    : '${user.id}_$currentUserId';

                // Ask for confirmation before sharing
                final bool? confirmShare = await Get.dialog<bool>(
                  AlertDialog(
                    backgroundColor: const Color(0xff1a1a2e),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    title: const Text(
                      'Share Picture?',
                      style: TextStyle(color: Colors.white),
                    ),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(
                            File(image.path),
                            height: 200,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Do you want to send this picture?',
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Get.back(result: false),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(color: Colors.white54),
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                        ),
                        onPressed: () => Get.back(result: true),
                        child: const Text(
                          'Send',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                );

                if (confirmShare != true) return;

                Get.snackbar(
                  "Uploading",
                  "Sending photo...",
                  backgroundColor: Colors.blueAccent,
                  colorText: Colors.white,
                );

                String? imageUrl = await StorageService.uploadImage(
                  File(image.path),
                );
                if (imageUrl == null) {
                  Get.snackbar(
                    "Error",
                    "Failed to upload image",
                    backgroundColor: Colors.red,
                    colorText: Colors.white,
                  );
                  return;
                }

                final newMessage = Message(
                  senderId: currentUserId,
                  text: 'Photo',
                  imageUrl: imageUrl,
                  timestamp: DateTime.now(),
                  isMe: true,
                );

                await FirebaseFirestore.instance
                    .collection('chats')
                    .doc(chatId)
                    .collection('messages')
                    .add(newMessage.toMap());

                final timeStr =
                    "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";
                try {
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(currentUserId)
                      .update({
                        'lastMessage': 'Photo',
                        'lastMessageTime': timeStr,
                        'chattedWith': FieldValue.arrayUnion([user.id]),
                      });
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.id)
                      .update({
                        'lastMessage': 'Photo',
                        'lastMessageTime': timeStr,
                        'chattedWith': FieldValue.arrayUnion([currentUserId]),
                      });
                } catch (_) {}

                Get.snackbar(
                  "Success",
                  "Photo sent to ${user.name}",
                  backgroundColor: Colors.green,
                  colorText: Colors.white,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLastMessageStream() {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return const SizedBox.shrink();

    final chatId = (currentUserId.compareTo(user.id) < 0)
        ? '${currentUserId}_${user.id}'
        : '${user.id}_$currentUserId';

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        String msgText = user.lastMessage;
        String msgTime = user.lastMessageTime;

        if (snapshot.hasData && snapshot.data!.docs.isNotEmpty) {
          final doc = snapshot.data!.docs.first;
          final data = doc.data() as Map<String, dynamic>;
          final isStoryTag = data['isStoryTag'] == true;

          if (isStoryTag) {
            msgText = 'Mentioned in a story';
          } else if (data['imageUrl'] != null) {
            msgText = 'Photo';
          } else {
            msgText = data['text'] ?? '';
          }

          if (data['timestamp'] != null) {
            final time = (data['timestamp'] as Timestamp).toDate();
            msgTime =
                "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";
          }
        }

        return Row(
          children: [
            Expanded(
              child: Text(
                msgText.isEmpty ? 'Say hi! 👋' : msgText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
            ),
            if (msgTime.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: CircleAvatar(
                  radius: 2,
                  backgroundColor: Colors.white.withOpacity(0.5),
                ),
              ),
              Text(
                msgTime,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 13,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
