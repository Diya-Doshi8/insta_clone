import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../controllers/home_controller.dart';
import '../screens/story_screen_widgets.dart';

/// Full-screen story viewer that supports multiple friends.
/// Uses a PageView for smooth transitions between different users' story sets.
class FriendStoryViewer extends StatefulWidget {
  final List<FriendStory> allFriendStories;
  final int initialFriendIndex;

  const FriendStoryViewer({
    super.key,
    required this.allFriendStories,
    required this.initialFriendIndex,
  });

  @override
  State<FriendStoryViewer> createState() => _FriendStoryViewerState();
}

class _FriendStoryViewerState extends State<FriendStoryViewer> {
  late PageController _friendPageController;
  late int _currentFriendIndex;

  @override
  void initState() {
    super.initState();
    _currentFriendIndex = widget.initialFriendIndex;
    _friendPageController = PageController(initialPage: widget.initialFriendIndex);
  }

  @override
  void dispose() {
    _friendPageController.dispose();
    super.dispose();
  }

  void _onFriendFinished() {
    if (_currentFriendIndex + 1 < widget.allFriendStories.length) {
      _friendPageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      Get.back();
    }
  }

  void _onFriendPrevious() {
    if (_currentFriendIndex > 0) {
      _friendPageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final homeCtrl = Get.find<HomeController>();

    return Scaffold(
      backgroundColor: Colors.black,
      body: Obx(() {
        final liveFriends = homeCtrl.friendStories;
        
        // If the entire list is suddenly empty, close
        if (liveFriends.isEmpty) {
          Future.microtask(() => Get.back());
          return const SizedBox.shrink();
        }

        return PageView.builder(
          controller: _friendPageController,
          itemCount: liveFriends.length,
          onPageChanged: (idx) => setState(() => _currentFriendIndex = idx),
          itemBuilder: (context, index) {
            final friendSet = liveFriends[index];
            return _SingleFriendStorySet(
              friendStory: friendSet,
              onAllFinished: _onFriendFinished,
              onGoPreviousFriend: _onFriendPrevious,
            );
          },
        );
      }),
    );
  }
}

/// Internal helper widget to display one specific friend's story set
class _SingleFriendStorySet extends StatefulWidget {
  final FriendStory friendStory;
  final VoidCallback onAllFinished;
  final VoidCallback onGoPreviousFriend;

  const _SingleFriendStorySet({
    required this.friendStory,
    required this.onAllFinished,
    required this.onGoPreviousFriend,
  });

  @override
  State<_SingleFriendStorySet> createState() => __SingleFriendStorySetState();
}

class __SingleFriendStorySetState extends State<_SingleFriendStorySet>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  int _storyIndex = 0;
  bool _isPaused = false;

  final Set<int> _viewedIndexes = {};

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );
    _anim.addStatusListener((status) {
      if (status == AnimationStatus.completed) _next();
    });
    _anim.forward();
    _markViewed(_storyIndex);
  }

  void _markViewed(int index) {
    if (_viewedIndexes.contains(index)) return;
    _viewedIndexes.add(index);
    final story = widget.friendStory.stories[index];
    final storyId = story['id'];
    if (storyId != null) {
      Get.find<HomeController>().markStoryAsViewed(widget.friendStory.userId, storyId);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _next() {
    if (_storyIndex + 1 < widget.friendStory.stories.length) {
      setState(() => _storyIndex++);
      _anim.reset();
      _anim.forward();
      _markViewed(_storyIndex);
    } else {
      widget.onAllFinished();
    }
  }

  void _prev() {
    if (_storyIndex > 0) {
      setState(() => _storyIndex--);
      _anim.reset();
      _anim.forward();
      _markViewed(_storyIndex);
    } else {
      widget.onGoPreviousFriend();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_storyIndex >= widget.friendStory.stories.length) {
      Future.microtask(() => widget.onAllFinished());
      return const SizedBox.shrink();
    }

    final story = widget.friendStory.stories[_storyIndex];
    final imageUrl = story['imageUrl'] as String? ?? '';
    final caption = story['caption'] as String?;

    return GestureDetector(
      onTapDown: (d) {
        if (d.globalPosition.dx < Get.width / 2) {
          _prev();
        } else {
          _next();
        }
      },
      onLongPressStart: (_) {
        _anim.stop();
        setState(() => _isPaused = true);
      },
      onLongPressEnd: (_) {
        _anim.forward();
        setState(() => _isPaused = false);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Story image
          imageUrl.isNotEmpty
              ? CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(
                    color: Colors.black,
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: Colors.white38,
                        strokeWidth: 2,
                      ),
                    ),
                  ),
                  errorWidget: (_, __, ___) => Container(
                    color: const Color(0xff1a1a2e),
                    child: const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white38,
                      size: 60,
                    ),
                  ),
                )
              : Container(color: const Color(0xff1a1a2e)),

          // Gradient overlays
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment(0, 0.4),
                colors: [Colors.black87, Colors.transparent],
              ),
            ),
          ),
          if (caption != null && caption.isNotEmpty)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment(0, -0.3),
                  colors: [Colors.black87, Colors.transparent],
                ),
              ),
            ),

          // Progress, Info, Close
          SafeArea(
            child: Column(
              children: [
                // Top progress bars
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: List.generate(
                      widget.friendStory.stories.length,
                      (i) => Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: AnimatedBuilder(
                            animation: _anim,
                            builder: (_, __) {
                              double progress = 0;
                              if (i < _storyIndex) progress = 1;
                              else if (i == _storyIndex) progress = _anim.value;
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  backgroundColor: Colors.white.withOpacity(0.3),
                                  valueColor: const AlwaysStoppedAnimation(Colors.white),
                                  minHeight: 3,
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Identity
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundImage: widget.friendStory.userImageUrl.isNotEmpty
                            ? NetworkImage(widget.friendStory.userImageUrl)
                            : null,
                        backgroundColor: Colors.blueGrey.shade700,
                        child: widget.friendStory.userImageUrl.isEmpty
                            ? Text(
                                widget.friendStory.userName.isNotEmpty
                                    ? widget.friendStory.userName[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.bold),
                              )
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.friendStory.userName,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14),
                            ),
                            Text(
                              _relativeTime(story['createdAt']),
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      if (_isPaused)
                        const Icon(Icons.pause_circle_outline,
                            color: Colors.white70, size: 20),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white, size: 24),
                        onPressed: () => Get.back(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Caption
          if (caption != null && caption.isNotEmpty)
            Positioned(
              bottom: 60,
              left: 16,
              right: 16,
              child: Text(
                caption,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  shadows: [Shadow(blurRadius: 8, color: Colors.black87)],
                ),
              ),
            ),

          // Visual Feedback for Reactions
          StoryReactionsPopup(
            reactions: List<String>.from(story['reactions'] ?? []),
            storyIndex: _storyIndex,
          ),

          // Emoji reactions
          Positioned(
            bottom: 24,
            left: 16,
            right: 64, // Space for the heart
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ['❤️', '😂', '😮', '😍', '😢', '🔥'].map((emoji) => GestureDetector(
                onTap: () {
                  final List reactions = List.from(story['reactions'] ?? []);
                  setState(() {
                    reactions.add(emoji);
                    story['reactions'] = reactions;
                  });
                  Get.find<HomeController>().reactToFriendStory(
                    widget.friendStory.userId,
                    story['id'],
                    emoji,
                  );
                },
                child: Text(emoji, style: const TextStyle(fontSize: 24)),
              )).toList(),
            ),
          ),

          Positioned(
            bottom: 24,
            right: 16,
            child: GestureDetector(
              onTap: () {
                final myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
                if (myUid.isEmpty) return;

                final List likedBy = List.from(story['likedBy'] ?? []);
                final bool isLikedLocally = likedBy.contains(myUid);

                setState(() {
                  if (isLikedLocally) {
                    likedBy.remove(myUid);
                  } else {
                    likedBy.add(myUid);
                  }
                  story['likedBy'] = likedBy;
                });

                Get.find<HomeController>().likeFriendStory(
                  widget.friendStory.userId,
                  story['id'],
                  !isLikedLocally,
                );
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOutBack,
                child: Icon(
                  ((story['likedBy'] as List?)?.contains(FirebaseAuth.instance.currentUser?.uid) ?? false)
                      ? Icons.favorite
                      : Icons.favorite_border,
                  key: ValueKey(((story['likedBy'] as List?)?.contains(FirebaseAuth.instance.currentUser?.uid) ?? false)),
                  color: ((story['likedBy'] as List?)?.contains(FirebaseAuth.instance.currentUser?.uid) ?? false)
                      ? Colors.redAccent
                      : Colors.white,
                  size: 32,
                  shadows: const [Shadow(blurRadius: 8, color: Colors.black54)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _relativeTime(dynamic ts) {
    if (ts == null) return '';
    try {
      final dt = (ts as dynamic).toDate() as DateTime;
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (_) {
      return '';
    }
  }
}
