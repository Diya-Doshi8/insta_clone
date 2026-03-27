import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/chat_list_controller.dart';

class ShareSheet extends StatelessWidget {
  final String postId;
  final String postImageUrl;
  final bool isReel;

  const ShareSheet({
    super.key,
    required this.postId,
    required this.postImageUrl,
    this.isReel = false,
  });

  static void show({
    required String postId,
    required String postImageUrl,
    bool isReel = false,
  }) {
    final chatListCtrl = Get.isRegistered<ChatListController>()
        ? Get.find<ChatListController>()
        : Get.put(ChatListController());
    chatListCtrl.sentToUids.clear();

    Get.bottomSheet(
      ShareSheet(
        postId: postId,
        postImageUrl: postImageUrl,
        isReel: isReel,
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Ensure ChatListController is registered
    final chatListCtrl = Get.isRegistered<ChatListController>()
        ? Get.find<ChatListController>()
        : Get.put(ChatListController());

    final searchController = TextEditingController();

    return Container(
      height: Get.height * 0.7,
      decoration: const BoxDecoration(
        color: Color(0xff121225),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Share',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: searchController,
              style: const TextStyle(color: Colors.white),
              onChanged: (val) => chatListCtrl.updateSearchText(val),
              decoration: InputDecoration(
                hintText: 'Search friends...',
                hintStyle: const TextStyle(color: Colors.white38),
                prefixIcon: const Icon(Icons.search, color: Colors.white38),
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Obx(() {
              final users = chatListCtrl.chatUsers;
              if (users.isEmpty) {
                return const Center(
                  child: Text(
                    'No mutual friends to share with',
                    style: TextStyle(color: Colors.white38),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final user = users[index];
                  return Obx(() {
                    final isSent = chatListCtrl.sentToUids.contains(user.id);
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      leading: CircleAvatar(
                        radius: 22,
                        backgroundImage: user.imageUrl.isNotEmpty
                            ? NetworkImage(user.imageUrl)
                            : null,
                        backgroundColor: Colors.white12,
                        child: user.imageUrl.isEmpty ? Text(user.name[0]) : null,
                      ),
                      title: Text(
                        user.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: ElevatedButton(
                        onPressed: isSent
                            ? null
                            : () {
                                chatListCtrl.sendSharedPost(
                                  user,
                                  postId: postId,
                                  postImageUrl: postImageUrl,
                                  isReel: isReel,
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isSent ? Colors.white12 : Colors.blueAccent,
                          foregroundColor: isSent ? Colors.white38 : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                          disabledBackgroundColor: Colors.white10,
                          disabledForegroundColor: Colors.white38,
                        ),
                        child: Text(isSent ? 'Sent' : 'Send'),
                      ),
                    );
                  });
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}
