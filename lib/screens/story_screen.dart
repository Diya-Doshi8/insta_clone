import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:insta_clone/screens/story_screen_widgets.dart';
import 'package:insta_clone/views/home_screen.dart';
import 'package:insta_clone/views/login_screen.dart';
import '../controllers/story_controller.dart';
import '../controllers/profile_controller.dart';

class StoryScreen extends GetView<StoryController> {
  const StoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Obx(() {
          return controller.stories.isEmpty
              ? _buildEmptyState(context)
              : _buildStoryView(context);
        }),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Stack(
      children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xff0f0c29), Color(0xff302b63), Color(0xff24243e)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const PulsingIcon(),
              const SizedBox(height: 32),
              const Text(
                'No Stories Yet',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Capture and share your moments',
                style: TextStyle(color: Colors.white60, fontSize: 14),
              ),
              const SizedBox(height: 40),
              GradientButton(
                label: 'Add Your Story',
                icon: Icons.add_a_photo_outlined,
                onTap: () => controller.showPickerOptions(context),
              ),
            ],
          ),
        ),
        Positioned(
          top: 10,
          left: 10,
          child: StoryActionIcon(
            icon: Icons.arrow_back,
            onTap: () => Get.offAll(() => HomeScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildStoryView(BuildContext context) {
    return Obx(() {
      final offset = controller.dragOffset.value;
      final opacity = controller.dragOpacity.value;

      return Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(0, offset),
          child: GestureDetector(
            // Keep swipe-to-dismiss on the outer wrapper for full-screen accessibility
            onVerticalDragUpdate: controller.onVerticalDragUpdate,
            onVerticalDragEnd: controller.onVerticalDragEnd,
            child: Stack(
              children: [
                // 1. Navigation and Media layer
                GestureDetector(
                  onTapDown: (d) => controller.onTapDown(d, Get.width),
                  onLongPress: controller.pauseStory,
                  onLongPressUp: controller.resumeStory,
                  child: const StoryPageView(),
                ),

                // 2. Dimming overlay when paused
                Obx(
                  () => controller.isPaused.value
                      ? IgnorePointer(
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.3),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),

                // 3. Functional UI bars (Now "above" the nav layer, blocking accidental skips)
                StoryTopBar(
                  controller: controller,
                  onAddTap: () => controller.showPickerOptions(context),
                  onTagTap: () => controller.showTagEditor(context),
                  onHighlightTap: () => _showHighlightDialog(context),
                  onDeleteTap: () => controller.showDeleteConfirmation(context),
                  onLogoutTap: () => controller.showLogoutConfirmation(context),
                ),
                StoryViewerOverlay(controller: controller, onReshareTap: () {}),
                
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: StoryBottomBar(
                    onPickerTap: () => controller.showPickerOptions(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  void _showHighlightDialog(BuildContext context) {
    controller.pauseStory();
    final profileCtrl = Get.isRegistered<ProfileController>() ? Get.find<ProfileController>() : Get.put(ProfileController());

    Get.bottomSheet(
      Container(
        height: Get.height * 0.5,
        decoration: const BoxDecoration(
          color: Color(0xff121225),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Text('Add to Highlight', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const Divider(color: Colors.white24, height: 1),
            Expanded(
              child: Obx(() {
                final highlights = profileCtrl.userHighlights;
                return ListView.builder(
                  itemCount: highlights.length + 1,
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ListTile(
                        leading: Container(
                          width: 50, height: 50,
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white24)),
                          child: const Icon(Icons.add, color: Colors.white),
                        ),
                        title: const Text('New Highlight', style: TextStyle(color: Colors.white)),
                        onTap: () {
                          Get.back(result: 'new');
                        },
                      );
                    }
                    final h = highlights[index - 1];
                    return ListTile(
                      leading: CircleAvatar(backgroundImage: NetworkImage(h.coverUrl), radius: 25),
                      title: Text(h.title, style: const TextStyle(color: Colors.white)),
                      onTap: () {
                        controller.saveToHighlight(h.title);
                        Get.back(result: 'saved');
                      },
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    ).then((result) {
      if (result == 'new') {
        _showNewHighlightDialog(context);
      } else {
        controller.resumeStory();
      }
    });
  }

  void _showNewHighlightDialog(BuildContext context) {
    final textController = TextEditingController();
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('New Highlight', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: textController,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Highlight Name',
            hintStyle: TextStyle(color: Colors.white24),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () {
              final title = textController.text.trim();
              if (title.isNotEmpty) {
                controller.saveToHighlight(title);
              }
              Get.back();
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ).then((_) {
      controller.resumeStory();
    });
  }
}
