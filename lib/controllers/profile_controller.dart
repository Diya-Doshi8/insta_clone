import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'home_controller.dart';
import '../services/storage_service.dart';

class Highlight {
  final String id;
  final String title;
  final String coverUrl;
  final List<Map<String, dynamic>> stories;

  Highlight({
    required this.id,
    required this.title,
    required this.coverUrl,
    required this.stories,
  });

  factory Highlight.fromMap(Map<String, dynamic> map, String id) {
    return Highlight(
      id: id,
      title: map['title'] ?? '',
      coverUrl: map['coverUrl'] ?? '',
      stories: List<Map<String, dynamic>>.from(map['stories'] ?? []),
    );
  }
}

class ProfileController extends GetxController {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  final userBio = ''.obs;
  final userName = ''.obs;
  final userImageUrl = ''.obs;
  
  final userPosts = <FeedPost>[].obs;
  final userReels = <FeedPost>[].obs;
  final userHighlights = <Highlight>[].obs;
  
  final selectedTab = 0.obs;
  
  final followersCount = 0.obs;
  final followingCount = 0.obs;
  final followersList = <String>[].obs;
  final followingList = <String>[].obs;
  
  final isLoading = true.obs;
  final isUpdating = false.obs;

  @override
  void onInit() {
    super.onInit();
    fetchProfileData();
  }

  Future<void> fetchProfileData() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;
    
    // Clear old data to prevent seeing previous user's profile
    userName.value = '';
    userBio.value = '';
    userImageUrl.value = '';
    followersCount.value = 0;
    followingCount.value = 0;
    followersList.clear();
    followingList.clear();
    userPosts.clear();
    userReels.clear();
    userHighlights.clear();

    try {
      // 1. Fetch user doc for bio/name/image/stats
      final userDoc = await _db.collection('users').doc(uid).get();
      if (userDoc.exists) {
        final data = userDoc.data()!;
        userName.value = data['name'] ?? '';
        userBio.value = data['bio'] ?? 'No bio yet.';
        userImageUrl.value = data['imageUrl'] ?? '';
        
        final followers = List<String>.from(data['followers'] ?? []);
        final following = List<String>.from(data['following'] ?? []);
        followersCount.value = followers.length;
        followingCount.value = following.length;
        followersList.assignAll(followers);
        followingList.assignAll(following);
      }

      // 2. Fetch user's own posts
      final postsSnap = await _db
          .collection('posts')
          .where('authorId', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .get();
      
      final allPosts = postsSnap.docs.map((d) => FeedPost.fromMap(d.data(), d.id, currentUserId: uid)).toList();
      userPosts.assignAll(allPosts.where((p) => p.videoUrl.isEmpty).toList());
      userReels.assignAll(allPosts.where((p) => p.videoUrl.isNotEmpty).toList());

      // 3. Fetch Highlights from root collection (avoids sub-collection rule issues)
      final highlightsSnap = await _db
          .collection('highlights')
          .where('userId', isEqualTo: uid)
          .get();
      
      userHighlights.assignAll(
        highlightsSnap.docs.map((d) => Highlight.fromMap(d.data(), d.id)).toList()
      );

    } catch (e) {
      debugPrint('Error fetching profile: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateProfile({String? name, String? bio, File? imageFile}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    isUpdating.value = true;
    try {
      Map<String, dynamic> updates = {};
      if (name != null) updates['name'] = name;
      if (bio != null) updates['bio'] = bio;
      
      if (imageFile != null) {
        final url = await StorageService.uploadImage(imageFile);
        if (url != null) {
          updates['imageUrl'] = url;
          userImageUrl.value = url;
        }
      }

      await _db.collection('users').doc(uid).update(updates);
      
      if (name != null) userName.value = name;
      if (bio != null) userBio.value = bio;
      
      // Update local HomeController if it's active
      if (Get.isRegistered<HomeController>()) {
        final home = Get.find<HomeController>();
        if (name != null) home.currentUserName.value = name;
        if (updates.containsKey('imageUrl')) home.currentUserImage.value = updates['imageUrl'];
      }

      Get.back();
      Get.snackbar('Success', 'Profile updated!', snackPosition: SnackPosition.BOTTOM);
    } catch (e) {
      Get.snackbar('Error', 'Update failed: $e', snackPosition: SnackPosition.BOTTOM);
    } finally {
      isUpdating.value = false;
    }
  }

  Future<void> addToHighlight(String title, Map<String, dynamic> storyData) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    try {
      // Create a copy to avoid mutating the original
      final dataToSave = Map<String, dynamic>.from(storyData);
      
      // FIX: Replace serverTimestamp with client-side Timestamp.now() 
      // if it's going into the 'stories' array.
      if (dataToSave['createdAt'] is FieldValue) {
        dataToSave['createdAt'] = Timestamp.now();
      }

      final existing = userHighlights.firstWhereOrNull((h) => h.title == title);
      
      if (existing != null) {
        // Update root highlights collection
        await _db.collection('highlights').doc(existing.id).update({
          'stories': FieldValue.arrayUnion([dataToSave])
        });
      } else {
        // Create in root highlights collection
        await _db.collection('highlights').add({
          'userId': uid,
          'title': title,
          'coverUrl': dataToSave['imageUrl'] ?? '',
          'stories': [dataToSave],
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      
      fetchProfileData();
      Get.snackbar('Saved', 'Added to highlight: $title');
    } catch (e) {
      debugPrint('Error saving highlight: $e');
      Get.snackbar('Error', 'Failed to save highlight');
    }
  }

  Future<void> createHighlightFromImage(String title, File imageFile) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    try {
      final url = await StorageService.uploadImage(imageFile);
      if (url == null) throw 'Failed to upload image';
      
      final storyData = {
        'imageUrl': url,
        'caption': '',
        'createdAt': Timestamp.now(), // Fixed: Use Timestamp.now()
      };
      
      await addToHighlight(title, storyData);
    } catch (e) {
      debugPrint('Error creating highlight: $e');
      Get.snackbar('Error', 'Failed to create highlight');
    }
  }

  Future<void> deleteHighlight(String highlightId, String title) async {
    try {
      await _db.collection('highlights').doc(highlightId).delete();
      userHighlights.removeWhere((h) => h.id == highlightId);
      Get.snackbar('Deleted', 'Highlight \'$title\' has been removed');
    } catch (e) {
      debugPrint('Error deleting highlight: $e');
      Get.snackbar('Error', 'Failed to delete highlight');
    }
  }

  Future<List<Map<String, dynamic>>> fetchUsersDetails(List<String> uids) async {
    if (uids.isEmpty) return [];
    
    // Firestore 'in' query supports up to 10-30 IDs depending on version, 
    // let's do simple fetch for each if list is small, or use 'whereIn' in chunks.
    List<Map<String, dynamic>> users = [];
    
    // For simplicity and to handle more than 10, let's fetch in chunks of 10
    for (var i = 0; i < uids.length; i += 10) {
      final chunk = uids.sublist(i, i + 10 > uids.length ? uids.length : i + 10);
      final snap = await _db.collection('users').where(FieldPath.documentId, whereIn: chunk).get();
      for (var doc in snap.docs) {
        final data = doc.data();
        users.add({
          'id': doc.id,
          'name': data['name'] ?? 'Unknown',
          'imageUrl': data['imageUrl'] ?? '',
        });
      }
    }
    return users;
  }

  void showUserList(String title, List<String> uids) {
    if (uids.isEmpty) {
      Get.snackbar('Empty', 'No users to display');
      return;
    }
    
    Get.bottomSheet(
      Container(
        height: Get.height * 0.7,
        decoration: const BoxDecoration(
          color: Color(0xff121225),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [
            BoxShadow(color: Colors.black54, blurRadius: 20, offset: Offset(0, -5))
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 45,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 15),
            const Divider(color: Colors.white12, thickness: 1, height: 1),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: fetchUsersDetails(uids),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Colors.blueAccent,
                        strokeWidth: 2,
                      ),
                    );
                  }
                  if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.person_off_outlined, color: Colors.white24, size: 64),
                          const SizedBox(height: 16),
                          Text(
                            'No $title found',
                            style: const TextStyle(color: Colors.white38, fontSize: 16),
                          ),
                        ],
                      ),
                    );
                  }
                  
                  final users = snapshot.data!;
                  return ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                    itemCount: users.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final user = users[index];
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.05)),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          leading: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.blueAccent.withOpacity(0.3), width: 1.5),
                            ),
                            padding: const EdgeInsets.all(2),
                            child: CircleAvatar(
                              radius: 22,
                              backgroundColor: Colors.blueGrey.shade900,
                              backgroundImage: user['imageUrl'].isNotEmpty 
                                  ? NetworkImage(user['imageUrl']) 
                                  : null,
                              child: user['imageUrl'].isEmpty 
                                  ? const Icon(Icons.person, color: Colors.white70) 
                                  : null,
                            ),
                          ),
                          title: Text(
                            user['name'],
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
                          onTap: () {
                            Get.back(); // close bottom sheet
                            // Maybe navigate to their profile in future
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
      enterBottomSheetDuration: const Duration(milliseconds: 300),
      exitBottomSheetDuration: const Duration(milliseconds: 250),
    );
  }

  @override
  void onClose() {
    super.onClose();
  }
}
