import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/home_controller.dart';
import '../controllers/follow_controller.dart';
import '../screens/story_screen.dart';
import 'chat_list_screen.dart';
import 'follow_requests_screen.dart';
import 'friend_story_viewer.dart';
import 'profile_screen.dart';
import 'reels_screen.dart';
import '../controllers/story_controller.dart';

class HomeScreen extends StatelessWidget {
  final homeCtrl = Get.find<HomeController>();
  final followCtrl = Get.find<FollowController>();

  HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: RefreshIndicator(
        onRefresh: homeCtrl.refresh,
        color: Colors.white,
        backgroundColor: const Color(0xff1a1a2e),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              backgroundColor: Colors.black,
              floating: true,
              snap: true,
              title: const Text(
                'Insta',
                style: TextStyle(
                  fontFamily: 'serif',
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_box_outlined, color: Colors.white, size: 28),
                  onPressed: () => _showCreatePostOptions(context),
                ),
                Obx(() {
                  final count = followCtrl.incomingRequests.length;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.favorite_border,
                          color: Colors.white,
                          size: 26,
                        ),
                        onPressed: () =>
                            Get.to(() => const FollowRequestsScreen()),
                      ),
                      if (count > 0)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.redAccent,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                                minWidth: 16, minHeight: 16),
                            child: Text(
                              '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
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
                  icon: const Icon(Icons.send_outlined,
                      color: Colors.white, size: 26),
                  onPressed: () => Get.to(() => ChatListScreen()),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: _StoryRow(homeCtrl: homeCtrl),
            ),
            const SliverToBoxAdapter(
              child: Divider(color: Colors.white12, height: 1),
            ),
            Obx(() {
              if (homeCtrl.isLoadingFeed.value) {
                return const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: Colors.white38,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                );
              }
              if (homeCtrl.feedPosts.isEmpty) {
                return SliverToBoxAdapter(child: _buildEmptyFeed(followCtrl));
              }
              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final post = homeCtrl.feedPosts[index];
                    return _PostCard(post: post, ctrl: homeCtrl);
                  },
                  childCount: homeCtrl.feedPosts.length,
                ),
              );
            }),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildEmptyFeed(FollowController followCtrl) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white24, width: 2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.photo_camera_outlined,
              color: Colors.white38,
              size: 36,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Welcome to Insta',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Obx(() {
            final hasFriends = followCtrl.mutualFriendIds.isNotEmpty;
            return Text(
              hasFriends
                  ? 'Your friends haven\'t posted yet.\nCheck back later!'
                  : 'Follow people to see their photos\nand videos here.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 14,
                height: 1.5,
              ),
            );
          }),
          const SizedBox(height: 24),
          Obx(() {
            if (followCtrl.mutualFriendIds.isNotEmpty) {
              return const SizedBox.shrink();
            }
            return ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 10),
              ),
              onPressed: () => Get.to(() => ChatListScreen()),
              child: const Text(
                'Find People to Follow',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      backgroundColor: Colors.black,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: Colors.white,
      unselectedItemColor: Colors.white54,
      showSelectedLabels: false,
      showUnselectedLabels: false,
      currentIndex: 0,
      onTap: (idx) {
        if (idx == 1) {
          Get.to(() => const StoryScreen());
        } else if (idx == 2) {
          Get.to(() => ReelsScreen());
        } else if (idx == 3) {
          Get.to(() => const ProfileScreen());
        }
      },
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home_outlined, size: 28),
          activeIcon: Icon(Icons.home, size: 28),
          label: 'Home',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.grass_sharp, size: 28),
          activeIcon: Icon(Icons.grass_sharp, size: 28),
          label: 'Story',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.video_library_outlined, size: 28),
          activeIcon: Icon(Icons.video_library, size: 28),
          label: 'Reels',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline, size: 28),
          activeIcon: Icon(Icons.person, size: 28),
          label: 'Profile',
        ),
      ],
    );
  }

  void _showCreatePostOptions(BuildContext context) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: const BoxDecoration(
          color: Color(0xff1a1a2e),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Create New Post',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined, color: Colors.white),
              title: const Text('From Gallery', style: TextStyle(color: Colors.white)),
              onTap: () async {
                Get.back();
                final XFile? image = await homeCtrl.picker.pickImage(source: ImageSource.gallery);
                if (image != null) _showCaptionDialog(context, File(image.path));
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: Colors.white),
              title: const Text('Take a Photo', style: TextStyle(color: Colors.white)),
              onTap: () async {
                Get.back();
                final XFile? image = await homeCtrl.picker.pickImage(source: ImageSource.camera);
                if (image != null) _showCaptionDialog(context, File(image.path));
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showCaptionDialog(BuildContext context, File image) {
    final TextEditingController captionController = TextEditingController();
    Get.dialog(
      Dialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Add Caption', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(image, height: 150, width: double.infinity, fit: BoxFit.cover),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: captionController,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Write a caption...',
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Get.back(), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {
                      Get.back();
                      homeCtrl.createPost(imageFile: image, caption: captionController.text);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                    child: const Text('Share', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StoryRow extends StatelessWidget {
  final HomeController homeCtrl;
  const _StoryRow({required this.homeCtrl});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 108,
      child: Obx(() {
        final friends = homeCtrl.friendStories;
        return ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          itemCount: 1 + friends.length,
          itemBuilder: (context, index) {
            if (index == 0) return _MyStoryBubble(homeCtrl: homeCtrl);
            final friend = friends[index - 1];
            return _FriendStoryBubble(friend: friend, allStories: friends, index: index - 1);
          },
        );
      }),
    );
  }
}

class _MyStoryBubble extends StatelessWidget {
  final HomeController homeCtrl;
  const _MyStoryBubble({required this.homeCtrl});

  @override
  Widget build(BuildContext context) {
    final storyCtrl = Get.find<StoryController>();
    return GestureDetector(
      onTap: () => Get.to(() => const StoryScreen()),
      child: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Obx(() {
              final hasStories = storyCtrl.stories.isNotEmpty;
              final img = homeCtrl.currentUserImage.value;
              
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(hasStories ? 2.5 : 0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: hasStories 
                          ? const LinearGradient(colors: [Color(0xffF58529), Color(0xffDD2A7B), Color(0xff8134AF), Color(0xff515BD4)])
                          : null,
                    ),
                    child: Container(
                      padding: EdgeInsets.all(hasStories ? 2 : 0),
                      decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.black),
                      child: CircleAvatar(
                        radius: hasStories ? 29 : 33, // Match friend size when ring is on
                        backgroundColor: Colors.blueGrey.shade800,
                        backgroundImage: img.isNotEmpty ? NetworkImage(img) : null,
                        child: img.isEmpty ? const Icon(Icons.person, color: Colors.white, size: 32) : null,
                      ),
                    ),
                  ),
                  if (!hasStories)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                          border: Border.fromBorderSide(BorderSide(color: Colors.black, width: 2)),
                        ),
                        child: const Icon(Icons.add, color: Colors.white, size: 14),
                      ),
                    ),
                ],
              );
            }),
            const SizedBox(height: 5),
            const Text('Your Story', style: TextStyle(color: Colors.white, fontSize: 11), overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _FriendStoryBubble extends StatelessWidget {
  final FriendStory friend;
  final List<FriendStory> allStories;
  final int index;
  const _FriendStoryBubble({required this.friend, required this.allStories, required this.index});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.to(() => FriendStoryViewer(allFriendStories: allStories, initialFriendIndex: index)),
      child: Padding(
        padding: const EdgeInsets.only(right: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(2.5),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [Color(0xffF58529), Color(0xffDD2A7B), Color(0xff8134AF), Color(0xff515BD4)]),
              ),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.black),
                child: CircleAvatar(
                  radius: 29,
                  backgroundColor: Colors.blueGrey.shade800,
                  backgroundImage: friend.userImageUrl.isNotEmpty ? NetworkImage(friend.userImageUrl) : null,
                  child: friend.userImageUrl.isEmpty ? Text(friend.userName.isNotEmpty ? friend.userName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)) : null,
                ),
              ),
            ),
            const SizedBox(height: 5),
            SizedBox(width: 66, child: Text(friend.userName, style: const TextStyle(color: Colors.white, fontSize: 11), overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, maxLines: 1)),
          ],
        ),
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  final FeedPost post;
  final HomeController ctrl;
  const _PostCard({required this.post, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isMe = post.authorId == currentUserId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: post.authorImageUrl.isNotEmpty ? NetworkImage(post.authorImageUrl) : null,
                backgroundColor: Colors.blueGrey.shade800,
                child: post.authorImageUrl.isEmpty ? Text(post.authorName.isNotEmpty ? post.authorName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)) : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(post.authorName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                    if (post.location.isNotEmpty)
                      Text(post.location, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    Text(_relativeTime(post.createdAt), style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz, color: Colors.white54),
                color: const Color(0xff1a1a2e),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                onSelected: (val) {
                  if (val == 'edit') _showEditCaptionDialog(context);
                  else if (val == 'delete') _showDeletePostConfirmation(context);
                },
                itemBuilder: (context) => [
                  // if (isMe) ...[
                  //   const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Edit Post', style: TextStyle(color: Colors.white))])),
                  //   const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline, color: Colors.redAccent, size: 20), SizedBox(width: 8), Text('Delete Post', style: TextStyle(color: Colors.redAccent))])),
                  // ],
                  const PopupMenuItem(value: 'share', child: Row(children: [Icon(Icons.share_outlined, color: Colors.white, size: 20), SizedBox(width: 8), Text('Share', style: TextStyle(color: Colors.white))])),
                ],
              ),
            ],
          ),
        ),
        if (post.imageUrl.isNotEmpty)
          CachedNetworkImage(
            imageUrl: post.imageUrl,
            width: double.infinity,
            height: 400,
            fit: BoxFit.cover,
            placeholder: (_, _) => Container(height: 400, color: const Color(0xff1a1a2e), child: const Center(child: CircularProgressIndicator(color: Colors.white24, strokeWidth: 2))),
            errorWidget: (_, _, _) => Container(height: 300, color: const Color(0xff1a1a2e), child: const Icon(Icons.image_not_supported, color: Colors.white24, size: 48)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: [
              Obx(() {
                final wasLikedInitially = post.isLiked;
                final isLikedNow = ctrl.likedPostIds.contains(post.postId);
                
                bool liked = wasLikedInitially;
                if (wasLikedInitially && !isLikedNow) liked = false;
                else if (!wasLikedInitially && isLikedNow) liked = true;

                return GestureDetector(
                  onTap: () => ctrl.toggleLike(post),
                  child: AnimatedSwitcher(duration: const Duration(milliseconds: 200), child: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? Colors.redAccent : Colors.white, size: 28, key: ValueKey(liked))),
                );
              }),
              const SizedBox(width: 16),
              if (!post.turnOffCommenting)
                GestureDetector(onTap: () => _showCommentsBottomSheet(context), child: const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 26)),
              if (!post.turnOffCommenting)
                const SizedBox(width: 16),
              const Icon(Icons.send_outlined, color: Colors.white, size: 26),
              const Spacer(),
              const Icon(Icons.bookmark_border, color: Colors.white, size: 26),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
          child: Obx(() {
            final wasLikedInitially = post.isLiked;
            final isLikedNow = ctrl.likedPostIds.contains(post.postId);

            int delta = 0;
            if (wasLikedInitially && !isLikedNow) delta = -1;
            else if (!wasLikedInitially && isLikedNow) delta = 1;

            final total = (post.likeCount + delta).clamp(0, 999999);

            if (post.hideLikeCount) {
              return Text(total > 0 ? 'Liked by others' : '0 likes', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13));
            }
            return Text('$total ${total == 1 ? 'like' : 'likes'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13));
          }),
        ),
        if (post.caption.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
            child: RichText(text: TextSpan(children: [TextSpan(text: '${post.authorName} ', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)), TextSpan(text: post.caption, style: const TextStyle(color: Colors.white70, fontSize: 13))])),
          ),
        if (!post.turnOffCommenting)
          GestureDetector(
            onTap: () => _showCommentsBottomSheet(context),
            child: Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), child: Text(post.commentCount > 0 ? 'View all ${post.commentCount} comments' : 'Add a comment...', style: const TextStyle(color: Colors.white38, fontSize: 13))),
          ),
        const Divider(color: Colors.white10, height: 1),
      ],
    );
  }

  void _showDeletePostConfirmation(BuildContext context) {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Post?', style: TextStyle(color: Colors.white)),
        content: const Text('This will permanently remove your post.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          ElevatedButton(
            onPressed: () { Get.back(); ctrl.deletePost(post.postId); },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showEditCaptionDialog(BuildContext context) {
    final captionController = TextEditingController(text: post.caption);
    Get.dialog(
      Dialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Edit Post', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              TextField(
                controller: captionController,
                style: const TextStyle(color: Colors.white),
                maxLines: 4,
                decoration: InputDecoration(hintText: 'Add a new caption...', hintStyle: const TextStyle(color: Colors.white38), filled: true, fillColor: Colors.white.withOpacity(0.05), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Get.back(), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () { if (captionController.text.trim().isNotEmpty) { Get.back(); ctrl.editPost(post.postId, newCaption: captionController.text.trim()); } },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent),
                    child: const Text('Save', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCommentsBottomSheet(BuildContext context) {
    final commentController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(color: Color(0xff0d0d1a), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            const Text('Comments', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Divider(color: Colors.white10, height: 1),
            Expanded(
              child: StreamBuilder<List<Comment>>(
                stream: ctrl.fetchComments(post.postId),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return Center(child: Text('Error loading comments', style: const TextStyle(color: Colors.redAccent, fontSize: 12)));
                  if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.white24));
                  final comments = snapshot.data ?? [];
                  if (comments.isEmpty) return const Center(child: Text('No comments yet.', style: TextStyle(color: Colors.white38)));
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: comments.length,
                    itemBuilder: (context, idx) {
                      final c = comments[idx];
                      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
                      final bool canDelete = c.authorId == currentUserId || post.authorId == currentUserId;

                      return GestureDetector(
                        onLongPress: canDelete ? () {
                          Get.dialog(
                            AlertDialog(
                              backgroundColor: const Color(0xff1a1a2e),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                              title: const Text('Delete Comment?', style: TextStyle(color: Colors.white)),
                              content: const Text('This will permanently remove the comment.', style: TextStyle(color: Colors.white70)),
                              actions: [
                                TextButton(onPressed: () => Get.back(), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
                                ElevatedButton(
                                  onPressed: () { 
                                    Get.back(); 
                                    ctrl.deleteComment(c.id, post.postId, collectionName: 'posts'); 
                                  },
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                  child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          );
                        } : null,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(radius: 16, backgroundImage: c.authorImageUrl.isNotEmpty ? NetworkImage(c.authorImageUrl) : null, backgroundColor: Colors.white12, child: c.authorImageUrl.isEmpty ? Text(c.authorName[0], style: const TextStyle(fontSize: 10)) : null),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [RichText(text: TextSpan(children: [TextSpan(text: '${c.authorName} ', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)), TextSpan(text: c.text, style: const TextStyle(color: Colors.white, fontSize: 13))])), const SizedBox(height: 4), Text(_relativeTime(c.createdAt), style: const TextStyle(color: Colors.white38, fontSize: 11))])),
                              if (canDelete) 
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.white24, size: 18),
                                  onPressed: () {
                                    Get.dialog(
                                      AlertDialog(
                                        backgroundColor: const Color(0xff1a1a2e),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                        title: const Text('Delete Comment?', style: TextStyle(color: Colors.white)),
                                        content: const Text('This will permanently remove the comment.', style: TextStyle(color: Colors.white70)),
                                        actions: [
                                          TextButton(onPressed: () => Get.back(), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
                                          ElevatedButton(
                                            onPressed: () { 
                                              Get.back(); 
                                              ctrl.deleteComment(c.id, post.postId, collectionName: 'posts'); 
                                            },
                                            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                                            child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const Divider(color: Colors.white10, height: 1),
            Container(padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16), child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: ['❤️', '🙌', '🔥', '👏', '😢', '😍', '😮', '😂'].map((e) => GestureDetector(onTap: () => commentController.text += e, child: Text(e, style: const TextStyle(fontSize: 24)))).toList())),
            SafeArea(
              child: Container(
                padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 12),
                child: Row(
                  children: [
                    Expanded(child: TextField(controller: commentController, style: const TextStyle(color: Colors.white), decoration: InputDecoration(hintText: 'Add a comment...', hintStyle: const TextStyle(color: Colors.white38), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), filled: true, fillColor: Colors.white.withOpacity(0.05), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8)))),
                    TextButton(onPressed: () { if (commentController.text.trim().isNotEmpty) { ctrl.addComment(post.postId, commentController.text); commentController.clear(); } }, child: const Text('Post', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold))),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }
}
