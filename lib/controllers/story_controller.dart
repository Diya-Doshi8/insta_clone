import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import '../models/story_model.dart';
import '../models/message_model.dart';
import '../services/storage_service.dart';
import '../screens/story_screen_widgets.dart';
import '../controllers/auth_controller.dart';
import '../controllers/profile_controller.dart';

class StoryController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late PageController pageController;
  late AnimationController animController;

  final RxList<Story> stories = <Story>[].obs;
  final RxInt currentIndex = 0.obs;
  final _storage = GetStorage();

  String get _storageKey {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? 'local';
    return 'stories_$uid';
  }

  final ImagePicker _picker = ImagePicker();

  /// Tracks if the story is currently paused (for UI indicator)
  final RxBool isPaused = false.obs;

  /// Tracks swipe-down drag offset for dismiss animation
  final RxDouble dragOffset = 0.0.obs;
  final RxDouble dragOpacity = 1.0.obs;

  @override
  void onInit() {
    super.onInit();
    pageController = PageController();
    animController = AnimationController(vsync: this);

    animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        nextStory();
      }
    });

    _loadStoriesFromStorage();

    // Work to keep the page controller in sync with current index automatically
    ever(currentIndex, (int index) {
      if (pageController.hasClients &&
          pageController.page?.round() != index &&
          stories.isNotEmpty) {
        pageController.animateToPage(
          index.clamp(0, stories.length - 1),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    });

    // Listen to authentication changes to reload stories if user logs in
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _loadStoriesFromStorage();
        _syncStoriesWithFirestore(user.uid);
      } else {
        stories.clear();
      }
    });
  }

  StreamSubscription? _ownStoriesSub;

  void _syncStoriesWithFirestore(String uid) {
    _ownStoriesSub?.cancel();
    _ownStoriesSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('stories')
        .snapshots()
        .listen((snap) {
      bool changed = false;
      for (var d in snap.docs) {
        final data = d.data();
        final viewers = List<String>.from(data['viewers'] ?? []);
        final likedBy = List<String>.from(data['likedBy'] ?? []);
        final reactions = List<String>.from(data['reactions'] ?? []);
        
        final localStory = stories.firstWhereOrNull((s) => s.firestoreId == d.id);
        if (localStory != null) {
          bool stChanged = false;
          if (localStory.viewCount != viewers.length) { localStory.viewCount = viewers.length; stChanged = true; }
          if (localStory.likeCount != likedBy.length) { localStory.likeCount = likedBy.length; stChanged = true; }
          if (localStory.reactions.length != reactions.length) { localStory.reactions = reactions; stChanged = true; }
          
          if (stChanged) changed = true;
        }
      }
      if (changed) {
        stories.refresh();
        saveStories();
      }
    });
  }

  void _loadStoriesFromStorage() {
    final storedData = _storage.read<List<dynamic>>(_storageKey);
    if (storedData != null && storedData.isNotEmpty) {
      final now = DateTime.now();
      final loadedStories = <Story>[];
      final List<dynamic> updatedStoredData = [];

      for (var item in storedData) {
        try {
          final story = Story.fromJson(Map<String, dynamic>.from(item));

          // Sync with the 6h global expiration
          if (now.difference(story.createdAt).inHours >= 6) {
            _deleteStoryFromFirestore(story);
            continue;
          }

          // Check if file still exists
          if (story.file.existsSync()) {
            loadedStories.add(story);
            updatedStoredData.add(item);
          } else {
            // File missing? cleanup from Firestore if tracked
            _deleteStoryFromFirestore(story);
          }
        } catch (e) {
          debugPrint('Error parsing story: $e');
        }
      }

      // Update local storage with filtered list
      _storage.write(_storageKey, updatedStoredData);

      animController.stop();
      animController.reset();

      stories.assignAll(loadedStories);

      if (stories.isNotEmpty) {
        currentIndex.value = 0;
        loadStory(stories.first);
      }
    }
  }

  void saveStories() {
    final data = stories.map((s) => s.toJson()).toList();
    _storage.write(_storageKey, data);
  }

  @override
  void onClose() {
    animController.stop();
    animController.dispose();
    pageController.dispose();
    super.onClose();
  }

  void clearAllStories() {
    stories.clear();
    currentIndex.value = 0;
    animController.stop();
    animController.reset();
  }

  void loadStory(Story story, {bool animateToPage = true}) {
    animController.stop();
    animController.reset();
    animController.duration = story.duration;
    animController.forward();
    isPaused.value = false;

    if (animateToPage && pageController.hasClients) {
      final targetPage = currentIndex.value.clamp(0, stories.length - 1);
      if (pageController.page?.round() != targetPage) {
        pageController.animateToPage(
          targetPage,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      }
    }
  }

  void nextStory() {
    animController.stop();
    animController.reset();
    if (stories.isEmpty) return;

    if (currentIndex.value + 1 < stories.length) {
      currentIndex.value++;
      loadStory(stories[currentIndex.value]);
    } else {
      currentIndex.value = 0;
      loadStory(stories[currentIndex.value]);
    }
  }

  void previousStory() {
    animController.stop();
    animController.reset();
    if (stories.isEmpty) return;

    if (currentIndex.value - 1 >= 0) {
      currentIndex.value--;
      loadStory(stories[currentIndex.value]);
    }
  }

  void pauseStory() {
    if (animController.isAnimating) {
      animController.stop();
      isPaused.value = true;
    }
  }

  void resumeStory() {
    if (stories.isEmpty) return;
    if (!animController.isAnimating) {
      animController.forward();
      isPaused.value = false;
    }
  }

  void toggleLike() {
    if (stories.isEmpty) return;
    final story = stories[currentIndex.value];
    story.isLiked = !story.isLiked;
    story.likeCount += story.isLiked ? 1 : -1;
    if (story.likeCount < 0) story.likeCount = 0;
    stories.refresh();
    saveStories();
  }

  void updateCaption(String caption) {
    if (stories.isEmpty) return;
    final story = stories[currentIndex.value];
    story.caption = caption.trim().isEmpty ? null : caption.trim();
    stories.refresh();
    saveStories();

    // Sync caption update to Firestore if it was already uploaded
    _updateStoryCaptionInFirestore(story);
  }

  Future<File> saveToDocuments(File tempFile) async {
    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (1000 + (DateTime.now().microsecond % 9000));
    final fileName = '${timestamp}_${random}_${tempFile.uri.pathSegments.last}';
    final savedFile = await tempFile.copy('${directory.path}/$fileName');
    return savedFile;
  }

  Future<void> pickImage(ImageSource source) async {
    pauseStory();
    try {
      if (source == ImageSource.gallery) {
        final List<XFile> images = await _picker.pickMultiImage(
          maxWidth: 1080,
          maxHeight: 1920,
          imageQuality: 85,
        );

        if (images.isNotEmpty) {
          final int startIndex = stories.length;
          for (var image in images) {
            final permanentFile = await saveToDocuments(File(image.path));
            final newStory = Story(
              file: permanentFile,
              media: MediaType.image,
              duration: const Duration(seconds: 5),
            );
            stories.add(newStory);
            // Upload to cloud so friends can see it
            _uploadStoryToFirestore(newStory);
          }
          currentIndex.value = startIndex;
          saveStories();
          loadStory(stories[startIndex]);
        } else {
          if (stories.isNotEmpty) resumeStory();
        }
      } else {
        final XFile? image = await _picker.pickImage(
          source: source,
          maxWidth: 1080,
          maxHeight: 1920,
          imageQuality: 85,
        );

        if (image != null) {
          // Open editor for a newly captured camera photo before adding
          _openImageEditor(
            File(image.path),
            onSave: (editedFile) async {
              final permanentFile = await saveToDocuments(editedFile);
              final newStory = Story(
                file: permanentFile,
                media: MediaType.image,
                duration: const Duration(seconds: 5),
              );
              stories.add(newStory);
              currentIndex.value = stories.length - 1;
              saveStories();
              loadStory(newStory);
              // Upload to cloud so friends can see it
              _uploadStoryToFirestore(newStory);
            },
            onCancel: () {
              if (stories.isNotEmpty) resumeStory();
            },
          );
        } else {
          if (stories.isNotEmpty) resumeStory();
        }
      }
    } on PlatformException catch (e) {
      debugPrint('Failed to pick image: $e');
      if (stories.isNotEmpty) resumeStory();
      Get.snackbar(
        'Error',
        e.message ?? 'Permission denied',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } catch (e) {
      debugPrint('An unexpected error occurred: $e');
      if (stories.isNotEmpty) resumeStory();
    }
  }

  void editCurrentStory() {
    if (stories.isEmpty) return;
    pauseStory();
    final idx = currentIndex.value;
    final story = stories[idx];

    _openImageEditor(
      story.file,
      onSave: (editedFile) {
        story.file = editedFile;
        stories[idx] = story;
        stories.refresh();
        saveStories();
        loadStory(story, animateToPage: false);
        // Re-upload since content changed
        _uploadStoryToFirestore(story);
      },
      onCancel: () {
        resumeStory();
      },
    );
  }

  void _openImageEditor(
    File imageFile, {
    required Function(File) onSave,
    required VoidCallback onCancel,
  }) {
    Get.to(
      () => ProImageEditor.file(
        imageFile,
        callbacks: ProImageEditorCallbacks(
          onImageEditingComplete: (Uint8List bytes) async {
            final editedFile = File(imageFile.path)..writeAsBytesSync(bytes);
            PaintingBinding.instance.imageCache.clear();
            onSave(editedFile);
            Get.back(); // Close editor
          },
          onCloseEditor: (EditorMode mode) {
            Get.back(); // Close editor
            onCancel();
          },
        ),
      ),
    );
  }

  void onTapDown(TapDownDetails details, double screenWidth) {
    if (stories.isEmpty) return;
    final double dx = details.globalPosition.dx;
    if (dx < screenWidth / 3) {
      previousStory();
    } else if (dx > 2 * screenWidth / 3) {
      nextStory();
    }
  }

  void deleteCurrentStory() {
    final deletedStory = stories.removeAt(currentIndex.value);
    saveStories();

    // Also delete from Firestore if it was uploaded
    _deleteStoryFromFirestore(deletedStory);

    if (stories.isEmpty) {
      currentIndex.value = 0;
      animController.reset();
      return;
    }
    if (currentIndex.value >= stories.length) {
      currentIndex.value = stories.length - 1;
    }

    if (pageController.hasClients) {
      pageController.jumpToPage(currentIndex.value);
    }
    loadStory(stories[currentIndex.value], animateToPage: false);
  }

  void saveToHighlight(String title) async {
    if (stories.isEmpty) return;
    final story = stories[currentIndex.value];

    // Ensure it's uploaded and get the URL
    String? finalUrl;

    if (story.firestoreId == null) {
      Get.snackbar('Processing', 'Uploading story first...');
      final url = await StorageService.uploadImage(story.file);
      if (url == null) return;
      finalUrl = url;
    } else {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('stories')
          .doc(story.firestoreId)
          .get();
      finalUrl = doc.data()?['imageUrl'];
    }

    if (finalUrl == null) {
      Get.snackbar('Error', 'Could not get story URL');
      return;
    }

    final profileCtrl = Get.isRegistered<ProfileController>()
        ? Get.find<ProfileController>()
        : Get.put(ProfileController());

    await profileCtrl.addToHighlight(title, {
      'imageUrl': finalUrl,
      'caption': story.caption,
      'createdAt': Timestamp.now(),
    });
    resumeStory();
  }

  void _dismissStory() {
    animController.stop();
    dragOffset.value = 0;
    dragOpacity.value = 1.0;
    Get.back();
  }

  Future<void> sendTagMessage(String username, Story story) async {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    if (currentUserId == null) return;

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('name', isEqualTo: username)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        Get.snackbar(
          "Error",
          "User @$username not found",
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      final targetUid = querySnapshot.docs.first.id;
      final chatId = (currentUserId.compareTo(targetUid) < 0)
          ? '${currentUserId}_$targetUid'
          : '${targetUid}_$currentUserId';

      String? imageUrl = await StorageService.uploadImage(story.file);
      if (imageUrl == null) {
        Get.snackbar(
          "Error",
          "Failed to upload tagged story image to free storage",
        );
        return;
      }

      final newMessage = Message(
        senderId: currentUserId,
        text: 'Mentioned you in their story',
        timestamp: DateTime.now(),
        isMe: true,
        isStoryTag: true,
        storyMediaUrl: imageUrl,
        originalCaption: story.caption,
        originalTaggedUsers: story.taggedUsers,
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
              'lastMessage': 'Mentioned you in their story',
              'lastMessageTime': timeStr,
              'chattedWith': FieldValue.arrayUnion([targetUid]),
            });
        await FirebaseFirestore.instance
            .collection('users')
            .doc(targetUid)
            .update({
              'lastMessage': 'Mentioned you in their story',
              'lastMessageTime': timeStr,
              'chattedWith': FieldValue.arrayUnion([currentUserId]),
            });

        // Trigger local notification to user
        final senderDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .get();
        final senderName =
            senderDoc.data()?['name'] ??
            FirebaseAuth.instance.currentUser?.email?.split('@')[0] ??
            'Someone';

        await FirebaseFirestore.instance
            .collection('users')
            .doc(targetUid)
            .collection('notifications')
            .add({
              'type': 'story_tag',
              'from': currentUserId,
              'fromName': senderName,
              'timestamp': FieldValue.serverTimestamp(),
              'read': false,
            });
      } catch (_) {}

      Get.snackbar(
        "Success",
        "Tagged @$username and sent them a chat message!",
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    } catch (e) {
      debugPrint("Tag send error: $e");
      Get.snackbar(
        "Error",
        "Failed to send tag message",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  // ── Swipe-down dismiss helpers

  void onVerticalDragUpdate(DragUpdateDetails details) {
    if (details.delta.dy > 0) {
      dragOffset.value += details.delta.dy;
      dragOpacity.value = (1.0 - dragOffset.value / 300).clamp(0.3, 1.0);
    }
  }

  void onVerticalDragEnd(DragEndDetails details) {
    if (dragOffset.value > 100) {
      // Dismiss
      _dismissStory();
    } else {
      // Snap back
      dragOffset.value = 0;
      dragOpacity.value = 1.0;
    }
  }

  // ── UI Dialogs and Sheets

  void showPickerOptions(BuildContext context) {
    Get.bottomSheet(
      SafeArea(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Color(0xff1a1a2e),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Add to Story',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  SizedBox(
                    width: 130,
                    child: PickerCard(
                      icon: Icons.camera_alt_outlined,
                      label: 'Camera',
                      gradient: const [Color(0xff8E54E9), Color(0xff4776E6)],
                      onTap: () {
                        Get.back();
                        pickImage(ImageSource.camera);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 130,
                    child: PickerCard(
                      icon: Icons.photo_library_outlined,
                      label: 'Gallery',
                      gradient: const [Color(0xfff85032), Color(0xffe73827)],
                      onTap: () {
                        Get.back();
                        pickImage(ImageSource.gallery);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void showTagEditor(BuildContext context) {
    final textController = TextEditingController();
    pauseStory();
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Row(
          children: [
            Icon(Icons.person_add, color: Colors.blueAccent, size: 28),
            SizedBox(width: 12),
            Text(
              'Tag User',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Who is in this story?',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: textController,
              autofocus: true,
              style: const TextStyle(color: Colors.white, fontSize: 16),
              cursorColor: Colors.blueAccent,
              decoration: InputDecoration(
                hintText: 'username',
                hintStyle: const TextStyle(color: Colors.white30),
                prefixIcon: const Icon(
                  Icons.alternate_email,
                  color: Colors.blueAccent,
                  size: 20,
                ),
                filled: true,
                fillColor: Colors.white.withOpacity(0.05),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.white10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.blueAccent),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
              resumeStory();
            },
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white54, fontSize: 15),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blueAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            onPressed: () {
              final tag = textController.text.trim().replaceAll('@', '');
              if (tag.isNotEmpty) {
                if (stories.isNotEmpty) {
                  final story = stories[currentIndex.value];
                  story.taggedUsers.add(tag);
                  stories.refresh();
                  saveStories();
                  sendTagMessage(tag, story);
                }
              }
              Get.back();
              resumeStory();
            },
            child: const Text(
              'Tag User',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void showDeleteConfirmation(BuildContext context) {
    pauseStory();
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Delete Story?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Are you sure you want to delete this story?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
              resumeStory();
            },
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              deleteCurrentStory();
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  void showLogoutConfirmation(BuildContext context) {
    pauseStory();
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Logout?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
              resumeStory();
            },
            child: const Text(
              'Cancel',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              Get.find<AuthController>().logout();
            },
            child: const Text(
              'Logout',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  void showViewersBottomSheet(BuildContext context, String storyId) {
    pauseStory();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.6,
          decoration: const BoxDecoration(
            color: Color(0xff1a1a2e),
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
              const SizedBox(height: 12),
              const Text('Viewers', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const Divider(color: Colors.white24, height: 24),
              Expanded(
                child: FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('users')
                      .doc(FirebaseAuth.instance.currentUser!.uid)
                      .collection('stories')
                      .doc(storyId)
                      .get(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator(color: Colors.white24));
                    }
                    if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
                      return const Center(child: Text('Error loading viewers', style: TextStyle(color: Colors.white54)));
                    }
                    final data = snapshot.data!.data() as Map<String, dynamic>?;
                    if (data == null) return const Center(child: Text('No viewers yet', style: TextStyle(color: Colors.white54)));
                    
                    final viewers = List<String>.from(data['viewers'] ?? []);
                    final likedBy = List<String>.from(data['likedBy'] ?? []);

                    if (viewers.isEmpty) {
                      return const Center(child: Text('No viewers yet', style: TextStyle(color: Colors.white54)));
                    }
                    return FutureBuilder<List<DocumentSnapshot>>(
                      future: _fetchManyProfiles(viewers),
                      builder: (context, userSnap) {
                        if (userSnap.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator(color: Colors.white24));
                        }
                        final users = userSnap.data ?? [];
                        if (users.isEmpty) {
                           return const Center(child: Text('No viewers found', style: TextStyle(color: Colors.white54)));
                        }
                        
                        final filteredUsers = users.where((u) => viewers.contains(u.id)).toList();
                        
                        return ListView.builder(
                          itemCount: filteredUsers.length,
                          itemBuilder: (context, index) {
                            final userId = filteredUsers[index].id;
                            final uData = filteredUsers[index].data() as Map<String, dynamic>;
                            final name = uData['name'] ?? 'User';
                            final imageUrl = uData['imageUrl'] ?? '';
                            final isLiked = likedBy.contains(userId);
                            
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.blueGrey,
                                backgroundImage: imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
                                child: imageUrl.isEmpty ? Text(name[0].toUpperCase(), style: const TextStyle(color: Colors.white)) : null,
                              ),
                              title: Row(
                                children: [
                                  Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                  if (isLiked) ...[
                                    const SizedBox(width: 8),
                                    const Icon(Icons.favorite, color: Colors.redAccent, size: 16),
                                  ],
                                ],
                              ),
                              subtitle: Text(isLiked ? 'Liked your story' : 'Viewed your story', 
                                style: const TextStyle(color: Colors.white54, fontSize: 12)),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ).then((_) => resumeStory());
  }

  // Helper to fetch many profiles by chunking ids
  Future<List<DocumentSnapshot>> _fetchManyProfiles(List<String> ids) async {
    final List<DocumentSnapshot> results = [];
    for (int i = 0; i < ids.length; i += 10) {
      final chunk = ids.sublist(i, i + 10 > ids.length ? ids.length : i + 10);
      final query = await FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: chunk)
          .get();
      results.addAll(query.docs);
    }
    return results;
  }

  // ── Cloud Sync Helpers

  Future<void> _uploadStoryToFirestore(Story story) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final imageUrl = await StorageService.uploadImage(story.file);
      if (imageUrl == null) return;

      // Add to Firestore
      final docRef = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('stories')
          .add({
            'imageUrl': imageUrl,
            'caption': story.caption,
            'createdAt': FieldValue.serverTimestamp(),
            'mediaType': story.media.toString(),
            'duration': story.duration.inMilliseconds,
          });

      // Track the Firestore ID locally for updates/deletes
      story.firestoreId = docRef.id;
      stories.refresh();
      saveStories();
    } catch (e) {
      debugPrint('Story upload failed: $e');
    }
  }

  Future<void> _updateStoryCaptionInFirestore(Story story) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || story.firestoreId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('stories')
          .doc(story.firestoreId)
          .update({'caption': story.caption});
    } catch (e) {
      debugPrint('Failed to update story caption: $e');
    }
  }

  Future<void> _deleteStoryFromFirestore(Story story) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || story.firestoreId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('stories')
          .doc(story.firestoreId)
          .delete();
    } catch (e) {
      debugPrint('Failed to delete story from cloud: $e');
    }
  }
}
