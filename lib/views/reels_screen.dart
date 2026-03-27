import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../controllers/reel_controller.dart';
import '../controllers/home_controller.dart';
import '../models/reel_model.dart';
import '../widgets/share_sheet.dart';

class ReelsScreen extends StatefulWidget {
  const ReelsScreen({super.key});

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  late final ReelController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(ReelController());
  }

  @override
  void dispose() {
    Get.delete<ReelController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator(color: Colors.white));
              }

              if (controller.reelsList.isEmpty) {
                return _buildEmptyReels();
              }

              return PageView.builder(
                scrollDirection: Axis.vertical,
                itemCount: controller.reelsList.length,
                itemBuilder: (context, index) {
                  final reel = controller.reelsList[index];
                  return _ReelVideoItem(reel: reel);
                },
              );
            }),
            Positioned(
              top: 10,
              left: 10,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white, size: 30),
                onPressed: () => Get.back(),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Obx(() {
                if (controller.isUploading.value) {
                  return const Padding(
                    padding: EdgeInsets.all(12.0),
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                    ),
                  );
                }
                return IconButton(
                  icon: const Icon(Icons.add_a_photo, color: Colors.white, size: 30),
                  onPressed: () => controller.pickAndUploadReel(),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyReels() {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.movie_filter_outlined, size: 80, color: Colors.white38),
            const SizedBox(height: 20),
            const Text(
              'No Reels found!',
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text(
              'Be the first one to upload a reel.',
              style: TextStyle(color: Colors.white54, fontSize: 16),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueAccent,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              icon: const Icon(Icons.camera_outlined, color: Colors.white),
              label: const Text('Create Reel', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              onPressed: () => controller.pickAndUploadReel(),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReelVideoItem extends StatefulWidget {
  final Reel reel;

  const _ReelVideoItem({required this.reel});

  @override
  State<_ReelVideoItem> createState() => _ReelVideoItemState();
}

class _ReelVideoItemState extends State<_ReelVideoItem> {
  late VideoPlayerController _videoCtrl;
  bool _isPlaying = true;

  @override
  void initState() {
    super.initState();
    _videoCtrl = VideoPlayerController.networkUrl(Uri.parse(widget.reel.videoUrl))
      ..initialize().then((_) {
        if (mounted) {
          _videoCtrl.play();
          _videoCtrl.setLooping(true);
          setState(() {});
        }
      });
  }

  @override
  void dispose() {
    _videoCtrl.dispose();
    super.dispose();
  }

  void _togglePlay() {
    setState(() {
      if (_isPlaying) {
        _videoCtrl.pause();
      } else {
        _videoCtrl.play();
      }
      _isPlaying = !_isPlaying;
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _togglePlay,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Video Player
          _videoCtrl.value.isInitialized
              ? SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: SizedBox(
                      width: _videoCtrl.value.size.width,
                      height: _videoCtrl.value.size.height,
                      child: VideoPlayer(_videoCtrl),
                    ),
                  ),
                )
              : const Center(child: CircularProgressIndicator(color: Colors.white24)),

          if (!_isPlaying)
            const Center(
              child: Icon(Icons.play_arrow, size: 80, color: Colors.white54),
            ),

          // Gradient overlay for bottom section
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black87, Colors.transparent],
              ),
            ),
          ),

          // Actions / Info Panel
          Positioned(
            bottom: 20,
            left: 16,
            right: 80, // give space for right bar
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.blueGrey,
                      backgroundImage: widget.reel.userImageUrl.isNotEmpty 
                          ? NetworkImage(widget.reel.userImageUrl) 
                          : null,
                      child: widget.reel.userImageUrl.isEmpty 
                          ? Text(widget.reel.userName.isNotEmpty ? widget.reel.userName[0].toUpperCase() : '?', style: const TextStyle(color: Colors.white))
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      widget.reel.userName,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  widget.reel.caption,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                ),
              ],
            ),
          ),

          // Right Interaction Bar
          Positioned(
            bottom: 20,
            right: 16,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildLikeButton(),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => _showCommentsBottomSheet(context),
                  child: Column(
                    children: [
                      const Icon(Icons.chat_bubble_outline, color: Colors.white, size: 32),
                      const SizedBox(height: 4),
                      Text('${widget.reel.commentCount}', style: const TextStyle(color: Colors.white)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => ShareSheet.show(
                    postId: widget.reel.id,
                    postImageUrl: widget.reel.videoUrl, // Use videoUrl as preview or thumbnail?
                    isReel: true,
                  ),
                  child: const Column(
                    children: [
                      Icon(Icons.send_outlined, color: Colors.white, size: 32),
                      SizedBox(height: 4),
                      Text('Share', style: TextStyle(color: Colors.white, fontSize: 10)),
                    ],
                  ),
                ),
                if (widget.reel.userId == FirebaseAuth.instance.currentUser?.uid) ...[
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => _showDeleteDialog(context),
                    child: const Column(
                      children: [
                        Icon(Icons.delete_outline, color: Colors.redAccent, size: 32),
                        SizedBox(height: 4),
                        Text('Delete', style: TextStyle(color: Colors.redAccent, fontSize: 10)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLikeButton() {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final bool isLiked = widget.reel.likedBy.contains(uid);

    return GestureDetector(
      onTap: () {
        Get.find<ReelController>().toggleLike(widget.reel.id);
      },
      child: Column(
        children: [
          Icon(
            isLiked ? Icons.favorite : Icons.favorite_border,
            color: isLiked ? Colors.redAccent : Colors.white,
            size: 36,
          ),
          const SizedBox(height: 4),
          Text('${widget.reel.likeCount}', style: const TextStyle(color: Colors.white)),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Reel?', style: TextStyle(color: Colors.white)),
        content: const Text('This will permanently remove your reel.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(), 
            child: const Text('Cancel', style: TextStyle(color: Colors.white54))
          ),
          ElevatedButton(
            onPressed: () { 
              Navigator.of(context).pop(); 
              Get.find<ReelController>().deleteReel(widget.reel.id); 
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showCommentsBottomSheet(BuildContext context) {
    if (!Get.isRegistered<HomeController>()) {
      Get.put(HomeController());
    }
    final ctrl = Get.find<HomeController>();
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
                stream: ctrl.fetchComments(widget.reel.id),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return const Center(child: Text('Error loading comments', style: TextStyle(color: Colors.redAccent, fontSize: 12)));
                  if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Colors.white24));
                  final comments = snapshot.data ?? [];
                  if (comments.isEmpty) return const Center(child: Text('No comments yet.', style: TextStyle(color: Colors.white38)));
                  return ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: comments.length,
                    itemBuilder: (context, idx) {
                      final c = comments[idx];
                      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
                      final bool canDelete = c.authorId == currentUserId || widget.reel.userId == currentUserId;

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
                                    ctrl.deleteComment(c.id, widget.reel.id, collectionName: 'posts'); 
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
                                              ctrl.deleteComment(c.id, widget.reel.id, collectionName: 'posts'); 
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
                    TextButton(onPressed: () { if (commentController.text.trim().isNotEmpty) { ctrl.addComment(widget.reel.id, commentController.text); commentController.clear(); } }, child: const Text('Post', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold))),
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
