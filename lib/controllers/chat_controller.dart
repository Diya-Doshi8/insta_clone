import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../models/chat_user_model.dart';
import '../models/message_model.dart';
import '../controllers/story_controller.dart';
import '../models/story_model.dart';
import '../services/storage_service.dart';

class ChatController extends GetxController {
  final ChatUser otherUser;
  ChatController({required this.otherUser});

  final messages = <Message>[].obs;
  final messageController = TextEditingController();
  final scrollController = ScrollController();
  final isTyping = false.obs;

  StreamSubscription? _messagesSub;
  String? currentUserId;
  String? chatId;

  @override
  void onInit() {
    super.onInit();
    currentUserId = FirebaseAuth.instance.currentUser?.uid;

    if (currentUserId != null) {
      chatId = _getChatId(currentUserId!, otherUser.id);
      _listenToMessages();
    }

    messageController.addListener(() {
      isTyping.value = messageController.text.trim().isNotEmpty;
    });
  }

  String _getChatId(String uid1, String uid2) {
    return (uid1.compareTo(uid2) < 0) ? '${uid1}_$uid2' : '${uid2}_$uid1';
  }

  void _listenToMessages() {
    if (chatId == null) return;

    _messagesSub = FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .listen((snapshot) {
          final List<Message> newMessages = snapshot.docs.map((doc) {
            return Message.fromMap(doc.data(), currentUserId ?? '', doc.id);
          }).toList();

          messages.assignAll(newMessages);
          _scrollToBottom();
        });
  }

  Future<void> sendImageMessage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 70,
      );

      if (image == null || currentUserId == null || chatId == null) return;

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
              child: const Text('Send', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );

      if (confirmShare != true) return; // User cancelled

      // 1. Upload image using StorageService
      String? imageUrl = await StorageService.uploadImage(File(image.path));
      if (imageUrl == null) {
        Get.snackbar("Error", "Failed to upload image to storage");
        return;
      }

      // 2. Save message with image URL to Firestore
      final newMessage = Message(
        senderId: currentUserId!,
        text: 'Photo',
        imageUrl: imageUrl,
        timestamp: DateTime.now(),
        isMe: true,
      );

      await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId!)
          .collection('messages')
          .add(newMessage.toMap());

      _updateRecentMessage('Photo');
    } catch (e) {
      debugPrint("Image send error: $e");
      Get.snackbar("Error", "Failed to send image");
    }
  }

  Future<void> sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty || currentUserId == null || chatId == null) return;

    final newMessage = Message(
      senderId: currentUserId!,
      text: text,
      timestamp: DateTime.now(),
      isMe: true,
    );

    messageController.clear();

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .add(newMessage.toMap());

    _updateRecentMessage(text);
    _scrollToBottom();
  }

  void _updateRecentMessage(String text) async {
    final timeStr =
        "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";

    final updateData = {
      'lastMessage': text,
      'lastMessageTime': timeStr,
      'lastMessageTimestamp':
          FieldValue.serverTimestamp(), // Added for reliable sorting
      'chattedWith': FieldValue.arrayUnion([otherUser.id]),
    };

    final otherUpdateData = {
      'lastMessage': text,
      'lastMessageTime': timeStr,
      'lastMessageTimestamp':
          FieldValue.serverTimestamp(), // Added for reliable sorting
      'chattedWith': FieldValue.arrayUnion([currentUserId!]),
    };

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .update(updateData);
      await FirebaseFirestore.instance
          .collection('users')
          .doc(otherUser.id)
          .update(otherUpdateData);
    } catch (_) {}
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void onClose() {
    messageController.dispose();
    scrollController.dispose();
    _messagesSub?.cancel();
    super.onClose();
  }

  Future<void> addToMyStory(Message message) async {
    if (message.storyMediaUrl == null) return;
    try {
      final HttpClient httpClient = HttpClient();
      final request = await httpClient.getUrl(
        Uri.parse(message.storyMediaUrl!),
      );
      final response = await request.close();
      final bytes = await consolidateHttpClientResponseBytes(response);
      final file = File(
        '${Directory.systemTemp.path}/${DateTime.now().millisecondsSinceEpoch}_${(DateTime.now().microsecond % 1000)}.jpg',
      );
      await file.writeAsBytes(bytes);

      if (Get.isRegistered<StoryController>()) {
        final storyCtrl = Get.put(StoryController());
        final permanentFile = await storyCtrl.saveToDocuments(file);
        final newStory = Story(
          file: permanentFile,
          media: MediaType.image,
          duration: const Duration(seconds: 5),
          caption: message.originalCaption ?? "Reshared from ${otherUser.name}",
          taggedUsers: message.originalTaggedUsers != null
              ? List<String>.from(message.originalTaggedUsers!)
              : [],
        );
        storyCtrl.stories.add(newStory);
        storyCtrl.saveStories();
        Get.snackbar(
          "Success",
          "Story added to your stories!",
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
      } else {
        Get.snackbar("Error", "Story Controller not active.");
      }
    } catch (e) {
      debugPrint("Add to story error: $e");
      Get.snackbar(
        "Error",
        "Failed to download and add story",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> deleteChat() async {
    if (currentUserId == null || chatId == null) return;

    try {
      // 1. Remove from our chattedWith array so it disappears from our home feed
      await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .update({
            'chattedWith': FieldValue.arrayRemove([otherUser.id]),
          });

      // 2. Delete all messages inside this specific chat document
      final messagesSnapshot = await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .get();

      for (var doc in messagesSnapshot.docs) {
        await doc.reference.delete();
      }

      // Close the current chat screen
      Get.back();

      Get.snackbar(
        "Chat Deleted",
        "The conversation has been entirely cleared and removed.",
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    } catch (e) {
      debugPrint("Error deleting chat: $e");
      Get.snackbar(
        "Error",
        "Failed to delete the chat. Please try again.",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> deleteMessage(String messageId) async {
    if (chatId == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .collection('messages')
          .doc(messageId)
          .delete();

      Get.snackbar(
        "Message Deleted",
        "The message has been removed from the chat.",
        backgroundColor: Colors.black54,
        colorText: Colors.white,
      );
    } catch (e) {
      debugPrint("Error deleting message: $e");
      Get.snackbar(
        "Error",
        "Failed to delete the message.",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }
}
