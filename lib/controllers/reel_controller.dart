import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../models/reel_model.dart';
import '../services/storage_service.dart';

class ReelController extends GetxController {
  final reelsList = <Reel>[].obs;
  final isLoading = true.obs;
  final isUploading = false.obs;

  @override
  void onInit() {
    super.onInit();
    _fetchReels();
  }

  void _fetchReels() {
    FirebaseFirestore.instance
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .limit(60)
        .snapshots()
        .listen((QuerySnapshot snapshot) {
      final List<Reel> fetchedReels = [];
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        if (data['videoUrl'] != null && data['videoUrl'].toString().isNotEmpty) {
          fetchedReels.add(Reel.fromMap(data, doc.id));
        }
      }
      reelsList.assignAll(fetchedReels);
      isLoading.value = false;
    }, onError: (err) {
      debugPrint("Error fetching reels: $err");
      isLoading.value = false;
    });
  }

  Future<void> pickAndUploadReel() async {
    final picker = ImagePicker();
    final XFile? video = await picker.pickVideo(source: ImageSource.gallery);
    if (video == null) return;

    final File videoFile = File(video.path);

    // Provide a simple text dialog for caption
    String caption = '';
    await Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Add Reel Caption', style: TextStyle(color: Colors.white)),
        content: TextField(
          onChanged: (val) => caption = val,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Describe your reel...',
            hintStyle: const TextStyle(color: Colors.white54),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Get.back(),
            child: const Text('Upload'),
          ),
        ],
      ),
    );

    if (caption.isEmpty) caption = "New Reel";

    isUploading.value = true;
    Get.snackbar('Uploading', 'Your reel is being processed...', backgroundColor: Colors.blueAccent, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);

    final String? videoUrl = await StorageService.uploadVideo(videoFile);
    if (videoUrl == null) {
      isUploading.value = false;
      Get.snackbar('Error', 'Failed to upload video.', backgroundColor: Colors.redAccent, colorText: Colors.white);
      return;
    }

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
    final userName = userDoc.data()?['name'] ?? 'User';
    final userImageUrl = userDoc.data()?['imageUrl'] ?? '';

    final newReel = Reel(
      id: '', // Will be generated
      userId: currentUser.uid,
      userName: userName,
      userImageUrl: userImageUrl,
      videoUrl: videoUrl,
      caption: caption,
    );

    await FirebaseFirestore.instance.collection('posts').add(newReel.toMap());
    isUploading.value = false;

    Get.snackbar('Success', 'Your reel has been published!', backgroundColor: Colors.green, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
  }

  Future<void> toggleLike(String reelId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final docRef = FirebaseFirestore.instance.collection('posts').doc(reelId);
    final docSnap = await docRef.get();
    if (!docSnap.exists) return;

    final likedBy = List<String>.from(docSnap.data()?['likedBy'] ?? []);
    try {
      if (likedBy.contains(uid)) {
        await docRef.update({'likeCount': FieldValue.increment(-1), 'likedBy': FieldValue.arrayRemove([uid])});
      } else {
        await docRef.update({'likeCount': FieldValue.increment(1), 'likedBy': FieldValue.arrayUnion([uid])});
      }
    } catch (e) {
      debugPrint('Reel like error: $e');
    }
  }

  Future<void> deleteReel(String reelId) async {
    try {
      await FirebaseFirestore.instance.collection('posts').doc(reelId).delete();
      reelsList.removeWhere((r) => r.id == reelId);
      Get.snackbar('Deleted', 'Reel has been removed.', backgroundColor: Colors.black87, colorText: Colors.redAccent);
    } catch (e) {
      debugPrint('Delete reel error: $e');
      Get.snackbar('Error', 'Failed to delete reel.', backgroundColor: Colors.redAccent, colorText: Colors.white);
    }
  }
}
