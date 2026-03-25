import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/story_controller.dart';
import '../views/chat_list_screen.dart';
import '../views/follow_requests_screen.dart';
import '../widgets/animated_bar.dart';
import '../widgets/user_info.dart';

const List<String> kEmojis = ['❤️', '😂', '😮', '😍', '😢', '🔥'];

class PulsingIcon extends StatefulWidget {
  const PulsingIcon({super.key});

  @override
  State<PulsingIcon> createState() => _PulsingIconState();
}

class _PulsingIconState extends State<PulsingIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulse = Tween(
      begin: 0.85,
      end: 1.15,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _pulse,
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [
              Colors.purpleAccent.withValues(alpha: 0.4),
              Colors.blueAccent.withValues(alpha: 0.4),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.purpleAccent.withValues(alpha: 0.25),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: const Icon(Icons.auto_stories, size: 72, color: Colors.white),
      ),
    );
  }
}

class GradientButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const GradientButton({
    required this.label,
    required this.icon,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xff8E54E9), Color(0xff4776E6)],
          ),
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: const Color(0xff8E54E9).withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class GradientDialogButton extends StatelessWidget {
  final String label;
  final List<Color> colors;
  final VoidCallback onTap;

  const GradientDialogButton({
    required this.label,
    required this.colors,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class PickerCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<Color> gradient;
  final VoidCallback onTap;

  const PickerCard({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient.last.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: Colors.white, size: 34),
            const SizedBox(height: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StoryActionIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const StoryActionIcon({required this.icon, this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class StoryBottomBar extends StatefulWidget {
  final VoidCallback onPickerTap;

  const StoryBottomBar({required this.onPickerTap, super.key});

  @override
  State<StoryBottomBar> createState() => _StoryBottomBarState();
}

class _StoryBottomBarState extends State<StoryBottomBar>
    with TickerProviderStateMixin {
  bool _showEmojiTray = false;
  final List<EmojiParticleData> _particles = [];

  late AnimationController _likeController;
  late Animation<double> _likeScale;

  @override
  void initState() {
    super.initState();
    _likeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _likeScale = TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.45), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.45, end: 1.0), weight: 60),
    ]).animate(CurvedAnimation(parent: _likeController, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _likeController.dispose();
    super.dispose();
  }

  void _onLikeTap() {
    final c = Get.put(StoryController());
    c.toggleLike();
    _likeController.forward(from: 0);
    _addParticle('❤️');
  }

  void _onEmojiTap(String emoji) {
    setState(() => _showEmojiTray = false);

    final storyCtrl = Get.put(StoryController());
    if (storyCtrl.stories.isNotEmpty) {
      final story = storyCtrl.stories[storyCtrl.currentIndex.value];
      story.reactions = List<String>.from(story.reactions)..add(emoji);
      storyCtrl.stories.refresh();
      storyCtrl.saveStories();
    }

    _addParticle(emoji);
  }

  void _addParticle(String emoji) {
    final key = UniqueKey();
    final controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );
    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _particles.removeWhere((p) => p.key == key);
        });
        controller.dispose();
      }
    });
    setState(() {
      _particles.add(
        EmojiParticleData(key: key, emoji: emoji, controller: controller),
      );
    });
    controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    final storyCtrl = Get.put(StoryController());

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          color: Colors.black.withValues(alpha: 0.2),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSize(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                    child: _showEmojiTray
                        ? Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: kEmojis.map((e) {
                                return GestureDetector(
                                  onTap: () => _onEmojiTap(e),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      e,
                                      style: const TextStyle(fontSize: 22),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  Row(
                    children: [
                      Obx(() {
                        final stories = storyCtrl.stories;
                        if (stories.isEmpty) return const SizedBox.shrink();
                        final idx = storyCtrl.currentIndex.value.clamp(0, stories.length - 1);
                        final s = stories[idx];
                        
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StoryActionIcon(
                              icon: Icons.remove_red_eye,
                              onTap: () {
                                if (s.firestoreId != null) {
                                  storyCtrl.showViewersBottomSheet(context, s.firestoreId!);
                                }
                              },
                            ),
                            if (s.viewCount > 0)
                              Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Text(
                                  '${s.viewCount}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        );
                      }),
                      const SizedBox(width: 6),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Get.to(() => ChatListScreen()),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 10,
                              ),
                              child: Text(
                                'Send message…',
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      StoryActionIcon(
                        icon: _showEmojiTray
                            ? Icons.keyboard_arrow_down
                            : Icons.mood_outlined,
                        onTap: () =>
                            setState(() => _showEmojiTray = !_showEmojiTray),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: _onLikeTap,
                        child: Obx(() {
                          final stories = storyCtrl.stories;
                          if (stories.isEmpty) {
                            return const SizedBox(width: 38, height: 38);
                          }
                          final idx = storyCtrl.currentIndex.value.clamp(
                            0,
                            stories.length - 1,
                          );
                          final story = stories[idx];
                          return ScaleTransition(
                            scale: _likeScale,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  story.isLiked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: story.isLiked
                                      ? Colors.redAccent
                                      : Colors.white,
                                  size: 28,
                                ),
                                if (story.likeCount > 0)
                                  Text(
                                    '${story.likeCount}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10,
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ),
                      const SizedBox(width: 6),
                      // StoryActionIcon(
                      //   icon: Icons.send_rounded,
                      //   onTap: () => Get.to(() => ChatListScreen()),
                      // ),
                    ],
                  ),
                ],
              ),
              ..._particles.map((p) => p.build()),
            ],
          ),
        ),
      ),
    );
  }
}

class EmojiParticleData {
  final Key key;
  final String emoji;
  final AnimationController controller;

  EmojiParticleData({
    required this.key,
    required this.emoji,
    required this.controller,
  });

  Widget build() {
    return Positioned(
      bottom: 60,
      right: 40,
      child: AnimatedBuilder(
        animation: controller,
        builder: (_, _) {
          final t = controller.value;

          // Creative Path: Emojis float up and expand/fade
          final double yTranslation = -250 * Curves.easeOut.transform(t);
          final double xTranslation =
              (entryIndex(key) % 2 == 0 ? 1 : -1) *
              40 *
              Curves.elasticIn.transform(t);
          final double scale = 1.0 + (1.5 * Curves.fastOutSlowIn.transform(t));
          final double opacity = (1.0 - (t * 1.2)).clamp(0.0, 1.0);

          return Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(xTranslation, yTranslation),
              child: Transform.scale(
                scale: scale,
                child: Text(emoji, style: const TextStyle(fontSize: 35)),
              ),
            ),
          );
        },
      ),
    );
  }

  int entryIndex(Key key) => key.hashCode;
}

class StoryReactionsPopup extends StatefulWidget {
  final List<String> reactions;
  final int storyIndex;

  const StoryReactionsPopup({
    required this.reactions,
    required this.storyIndex,
    super.key,
  });

  @override
  State<StoryReactionsPopup> createState() => _StoryReactionsPopupState();
}

class _StoryReactionsPopupState extends State<StoryReactionsPopup>
    with TickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4), // SLOWED DOWN: from 2 to 4
    );
    _startAnim();
  }

  @override
  void didUpdateWidget(StoryReactionsPopup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.storyIndex != widget.storyIndex ||
        oldWidget.reactions.length != widget.reactions.length) {
      _startAnim();
    }
  }

  void _startAnim() {
    if (widget.reactions.isNotEmpty) {
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.reactions.isEmpty) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = _ctrl.value;
        if (t == 0.0 || t == 1.0) return const SizedBox.shrink();

        return Stack(
          children: widget.reactions.asMap().entries.map((entry) {
            final idx = entry.key;
            final emoji = entry.value;

            // Refined random-style spread
            final double horizontalOffset = (idx * 43) % 180.0;
            final double verticalTravel =
                -400 * Curves.easeOutQuint.transform(t);
            final double startBottom = 120 + ((idx * 17) % 40.0);

            return Positioned(
              bottom: startBottom - verticalTravel,
              left: 40 + horizontalOffset,
              child: Opacity(
                opacity: (1.0 - (t * 1.1)).clamp(0.0, 1.0),
                child: Transform.scale(
                  scale: 1.0 + (t * 0.8),
                  child: Text(emoji, style: const TextStyle(fontSize: 45)),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class StoryTopBar extends StatelessWidget {
  final StoryController controller;
  final VoidCallback onAddTap;
  final VoidCallback onTagTap;
  final VoidCallback onHighlightTap;
  final VoidCallback onDeleteTap;
  final VoidCallback onLogoutTap;

  const StoryTopBar({
    required this.controller,
    required this.onAddTap,
    required this.onTagTap,
    required this.onHighlightTap,
    required this.onDeleteTap,
    required this.onLogoutTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            color: Colors.black.withOpacity(0.15),
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
            child: Column(
              children: [
                Obx(
                  () => Row(
                    children: controller.stories
                        .asMap()
                        .map((i, _) => MapEntry(i, AnimatedBar(position: i)))
                        .values
                        .toList(),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Expanded(child: UserInfo()),
                    const SizedBox(width: 6),
                    StoryActionIcon(
                      icon: Icons.add_a_photo_outlined,
                      onTap: onAddTap,
                    ),
                    const SizedBox(width: 6),
                    PopupMenuButton<String>(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.more_vert,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      color: const Color(0xff1a1a2e),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      onCanceled: () => controller.resumeStory(),
                      onOpened: () => controller.pauseStory(),
                      onSelected: (val) {
                        if (val == 'edit') {
                          controller.editCurrentStory();
                        } else if (val == 'tag') {
                          onTagTap();
                        } else if (val == 'highlight') {
                          onHighlightTap();
                        } else if (val == 'delete') {
                          onDeleteTap();
                        } else if (val == 'logout') {
                          onLogoutTap();
                        } else if (val == 'requests') {
                          Get.to(() => const FollowRequestsScreen());
                        }
                      },
                      itemBuilder: (context) => [
                        _menuItem('edit', Icons.edit, 'Edit Story'),
                        _menuItem('tag', Icons.person_add, 'Tag User'),
                        _menuItem(
                          'highlight',
                          Icons.stars,
                          'Save to Highlight',
                        ),
                        _menuItem(
                          'requests',
                          Icons.favorite_border_rounded,
                          'Follow Requests',
                        ),
                        _menuItem(
                          'delete',
                          Icons.delete_outline,
                          'Delete Story',
                          isDestructive: true,
                        ),
                        _menuItem(
                          'logout',
                          Icons.logout,
                          'Logout',
                          isGreyed: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String text, {
    bool isDestructive = false,
    bool isGreyed = false,
  }) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(
            icon,
            color: isDestructive
                ? Colors.redAccent
                : (isGreyed ? Colors.white54 : Colors.white),
            size: 20,
          ),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: isDestructive
                  ? Colors.redAccent
                  : (isGreyed ? Colors.white54 : Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class StoryViewerOverlay extends StatelessWidget {
  final StoryController controller;
  final VoidCallback onReshareTap;

  const StoryViewerOverlay({
    required this.controller,
    required this.onReshareTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        children: [
          // Caption
          Obx(() {
            final stories = controller.stories;
            if (stories.isEmpty) return const SizedBox.shrink();
            final idx = controller.currentIndex.value.clamp(
              0,
              stories.length - 1,
            );
            final caption = stories[idx].caption;
            if (caption == null || caption.isEmpty) {
              return const SizedBox.shrink();
            }
            return Positioned(
              bottom: 100,
              left: 20,
              right: 20,
              child: Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.35),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white24, width: 1),
                      ),
                      child: Text(
                        caption,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),

          // Reactions
          Obx(() {
            final stories = controller.stories;
            if (stories.isEmpty) return const SizedBox.shrink();
            final idx = controller.currentIndex.value.clamp(
              0,
              stories.length - 1,
            );
            return StoryReactionsPopup(
              reactions: stories[idx].reactions,
              storyIndex: idx,
            );
          }),
        ],
      ),
    );
  }
}

class StoryPageView extends GetView<StoryController> {
  const StoryPageView({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return PageView.builder(
        controller: controller.pageController,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: controller.stories.length,
        itemBuilder: (context, index) {
          if (index >= controller.stories.length) {
            return const SizedBox.shrink();
          }
          final story = controller.stories[index];
          return Stack(
            key: ValueKey('story_${story.file.path}_$index'),
            children: [
              // BACKGROUND: Pure Black
              Container(color: Colors.black),

              // THE MEDIA: Fully visible and resized perfectly
              Center(
                child: Image.file(
                  story.file,
                  fit: BoxFit.contain, // Ensures the entire image is visible
                  width: double.infinity,
                  height: double.infinity,
                  key: ValueKey('img_${story.file?.path}'),
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Text(
                        'Error loading media',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  },
                ),
              ),

              // Tagged Users Stickers (Instagram Style)
              if (story.taggedUsers.isNotEmpty)
                Positioned(
                  top: 180,
                  left: 30,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: story.taggedUsers.map((user) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.blueAccent.withOpacity(0.7),
                              Colors.purpleAccent.withOpacity(0.7),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.alternate_email,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              user,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          );
        },
      );
    });
  }
}
