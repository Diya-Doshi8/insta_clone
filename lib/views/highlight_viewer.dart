import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../controllers/profile_controller.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Full-screen highlight viewer.
/// Reuses logic from FriendStoryViewer but adapted for Highlights.
class HighlightViewer extends StatefulWidget {
  final List<Highlight> highlights;
  final int initialIndex;

  const HighlightViewer({
    super.key,
    required this.highlights,
    required this.initialIndex,
  });

  @override
  State<HighlightViewer> createState() => _HighlightViewerState();
}

class _HighlightViewerState extends State<HighlightViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onHighlightFinished() {
    if (_currentIndex + 1 < widget.highlights.length) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      Get.back();
    }
  }

  void _onHighlightPrevious() {
    if (_currentIndex > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.highlights.length,
        onPageChanged: (idx) => setState(() => _currentIndex = idx),
        itemBuilder: (context, index) {
          return _SingleHighlightSet(
            highlight: widget.highlights[index],
            onAllFinished: _onHighlightFinished,
            onGoPreviousHighlight: _onHighlightPrevious,
          );
        },
      ),
    );
  }
}

class _SingleHighlightSet extends StatefulWidget {
  final Highlight highlight;
  final VoidCallback onAllFinished;
  final VoidCallback onGoPreviousHighlight;

  const _SingleHighlightSet({
    required this.highlight,
    required this.onAllFinished,
    required this.onGoPreviousHighlight,
  });

  @override
  State<_SingleHighlightSet> createState() => __SingleHighlightSetState();
}

class __SingleHighlightSetState extends State<_SingleHighlightSet>
    with SingleTickerProviderStateMixin {
  late AnimationController _anim;
  int _storyIndex = 0;
  bool _isPaused = false;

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
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _next() {
    if (_storyIndex + 1 < widget.highlight.stories.length) {
      setState(() => _storyIndex++);
      _anim.reset();
      _anim.forward();
    } else {
      widget.onAllFinished();
    }
  }

  void _prev() {
    if (_storyIndex > 0) {
      setState(() => _storyIndex--);
      _anim.reset();
      _anim.forward();
    } else {
      widget.onGoPreviousHighlight();
    }
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.highlight.stories[_storyIndex];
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
                      widget.highlight.stories.length,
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
                        backgroundImage: widget.highlight.coverUrl.isNotEmpty
                            ? NetworkImage(widget.highlight.coverUrl)
                            : null,
                        backgroundColor: Colors.blueGrey.shade700,
                        child: widget.highlight.coverUrl.isEmpty
                            ? Text(
                                widget.highlight.title.isNotEmpty
                                    ? widget.highlight.title[0].toUpperCase()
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
                              widget.highlight.title,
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
        ],
      ),
    );
  }

  String _relativeTime(dynamic ts) {
    if (ts == null) return '';
    try {
      DateTime dt;
      if (ts is Timestamp) {
        dt = ts.toDate();
      } else if (ts is String) {
        dt = DateTime.parse(ts);
      } else {
        return '';
      }
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${diff.inDays}d ago';
    } catch (_) {
      return '';
    }
  }
}
