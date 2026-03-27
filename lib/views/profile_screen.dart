import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:insta_clone/controllers/home_controller.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../controllers/profile_controller.dart';
import '../controllers/auth_controller.dart';
import 'highlight_viewer.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profileCtrl = Get.isRegistered<ProfileController>()
        ? Get.find<ProfileController>()
        : Get.put(ProfileController());

    // trigger data refresh every time we visit
    profileCtrl.fetchProfileData();

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Get.back(), 
          icon: const Icon(Icons.arrow_back_ios_new_outlined, color: Colors.white, size: 22)
        ),
        title: Obx(() => Text(
              profileCtrl.userName.value.isNotEmpty ? profileCtrl.userName.value : "Profile",
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            )),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => Get.find<AuthController>().logout(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: profileCtrl.fetchProfileData,
        color: Colors.white,
        backgroundColor: const Color(0xff1a1a2e),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Stats Section ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Obx(() => CircleAvatar(
                          radius: 40,
                          backgroundColor: Colors.blueGrey.shade800,
                          backgroundImage: profileCtrl.userImageUrl.value.isNotEmpty
                              ? NetworkImage(profileCtrl.userImageUrl.value)
                              : null,
                          child: profileCtrl.userImageUrl.value.isEmpty
                              ? const Icon(Icons.person, size: 40, color: Colors.white)
                              : null,
                        )),
                    Expanded(
                      child: Obx(() => Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildStatColumn('Posts', (profileCtrl.userPosts.length + profileCtrl.userReels.length).toString()),
                          _buildStatColumn('Followers', profileCtrl.followersCount.value.toString(), onTap: () => profileCtrl.showUserList('Followers', profileCtrl.followersList)),
                          _buildStatColumn('Following', profileCtrl.followingCount.value.toString(), onTap: () => profileCtrl.showUserList('Following', profileCtrl.followingList)),
                        ],
                      )),
                    ),
                  ],
                ),
              ),

              // ── Name & Bio ──
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Obx(() => Text(
                          profileCtrl.userName.value,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        )),
                    const SizedBox(height: 4),
                    Obx(() => Text(
                          profileCtrl.userBio.value,
                          style: const TextStyle(color: Colors.white70, fontSize: 13),
                        )),
                  ],
                ),
              ),

              // ── Edit Profile Button ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _showEditProfileDialog(context, profileCtrl),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                    child: const Text('Edit Profile',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),

              // ── Highlights Section ───
              const SizedBox(height: 24),
              _buildHighlightsRow(profileCtrl),

              // ── Post Grid Section ───
              const SizedBox(height: 24),
              const Divider(color: Colors.white12, height: 1),
              Obx(() => Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => profileCtrl.selectedTab.value = 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: profileCtrl.selectedTab.value == 0 ? Colors.white : Colors.transparent, width: 2)),
                        ),
                        child: Icon(Icons.grid_on, color: profileCtrl.selectedTab.value == 0 ? Colors.white : Colors.white38),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => profileCtrl.selectedTab.value = 1,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: profileCtrl.selectedTab.value == 1 ? Colors.white : Colors.transparent, width: 2)),
                        ),
                        child: Icon(Icons.movie_filter_outlined, color: profileCtrl.selectedTab.value == 1 ? Colors.white : Colors.white38),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => profileCtrl.selectedTab.value = 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: profileCtrl.selectedTab.value == 2 ? Colors.white : Colors.transparent, width: 2)),
                        ),
                        child: Icon(Icons.bookmark_border, color: profileCtrl.selectedTab.value == 2 ? Colors.white : Colors.white38),
                      ),
                    ),
                  ),
                ],
              )),
              Obx(() {
                List<FeedPost> displayList = [];
                if (profileCtrl.selectedTab.value == 0) displayList = profileCtrl.userPosts;
                else if (profileCtrl.selectedTab.value == 1) displayList = profileCtrl.userReels;
                else displayList = profileCtrl.savedPosts;

                if (displayList.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 50),
                      child: Column(
                        children: [
                          Icon(
                            profileCtrl.selectedTab.value == 0 ? Icons.photo_library_outlined : Icons.movie_filter_outlined, 
                            color: Colors.white24, size: 64
                          ),
                          const SizedBox(height: 12),
                          Text(
                            profileCtrl.selectedTab.value == 0 
                                ? 'No posts yet' 
                                : profileCtrl.selectedTab.value == 1 
                                    ? 'No reels yet' 
                                    : 'No saved posts yet', 
                            style: const TextStyle(color: Colors.white24)
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 1,
                    mainAxisSpacing: 1,
                  ),
                  itemCount: displayList.length,
                  itemBuilder: (context, index) {
                    final post = displayList[index];
                    return GestureDetector(
                      onTap: () {
                         if (profileCtrl.selectedTab.value == 2) {
                           // For saved posts, maybe show full post or just open it
                           // For now, let's show the manage sheet but with "Unsave" option if it's not mine
                           _showSavedPostOptions(context, post, profileCtrl);
                         } else {
                           _showManagePostSheet(context, post, profileCtrl);
                         }
                      },
                      child: post.imageUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: post.imageUrl,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(color: Colors.white10),
                            )
                          : Container(
                              color: Colors.white10,
                              child: const Center(child: Icon(Icons.play_circle_outline, color: Colors.white54, size: 36)),
                            ),
                    );
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildHighlightsRow(ProfileController profileCtrl) {
    return Obx(() {
      final highlights = profileCtrl.userHighlights;
      return SizedBox(
        height: 100,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: highlights.length + 1,
          itemBuilder: (context, index) {
            if (index == highlights.length) {
              return _buildNewHighlightButton();
            }
            final h = highlights[index];
            return GestureDetector(
              onTap: () => Get.to(() => HighlightViewer(
                    highlights: highlights,
                    initialIndex: index,
                  )),
              onLongPress: () {
                Get.bottomSheet(
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: const BoxDecoration(
                      color: Color(0xff121225),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          title: const Text('Delete Highlight', style: TextStyle(color: Colors.redAccent)),
                          onTap: () {
                            Get.back();
                            Get.dialog(
                              AlertDialog(
                                backgroundColor: const Color(0xff1a1a2e),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                title: const Text('Delete Highlight?', style: TextStyle(color: Colors.white)),
                                content: Text('Remove \'${h.title}\' from your profile?', style: const TextStyle(color: Colors.white70)),
                                actions: [
                                  TextButton(
                                    onPressed: () => Get.back(), 
                                    child: const Text('Cancel', style: TextStyle(color: Colors.white54))
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Get.back();
                                      profileCtrl.deleteHighlight(h.id, h.title);
                                    }, 
                                    child: const Text('Delete', style: TextStyle(color: Colors.redAccent))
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
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white24, width: 1),
                      ),
                      padding: const EdgeInsets.all(3),
                      child: CircleAvatar(
                        backgroundImage: NetworkImage(h.coverUrl),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(h.title,
                        style: const TextStyle(color: Colors.white, fontSize: 11)),
                  ],
                ),
              ),
            );
          },
        ),
      );
    });
  }

  Widget _buildNewHighlightButton() {
    return GestureDetector(
      onTap: () async {
        final picker = ImagePicker();
        final img = await picker.pickImage(source: ImageSource.gallery);
        if (img == null) return;
        final file = File(img.path);
        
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
                child: const Text('Cancel', style: TextStyle(color: Colors.white54))
              ),
              ElevatedButton(
                onPressed: () {
                  final title = textController.text.trim();
                  if (title.isNotEmpty) {
                    Get.back();
                    Get.snackbar('Processing', 'Uploading highlight...', showProgressIndicator: true);
                    Get.find<ProfileController>().createHighlightFromImage(title, file);
                  }
                },
                child: const Text('Add'),
              ),
            ],
          ),
        );
      },
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 1),
            ),
            child: const Icon(Icons.add, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 4),
          const Text('New', style: TextStyle(color: Colors.white, fontSize: 11)),
        ],
      ),
    );
  }

  void _showEditProfileDialog(BuildContext context, ProfileController profileCtrl) {
    final nameCtrl = TextEditingController(text: profileCtrl.userName.value);
    final bioCtrl = TextEditingController(text: profileCtrl.userBio.value);
    final selectedImage = Rxn<File>();

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Color(0xff1a1a2e),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Edit Profile',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () async {
                final picker = ImagePicker();
                final img = await picker.pickImage(source: ImageSource.gallery);
                if (img != null) {
                  selectedImage.value = File(img.path);
                }
              },
              child: Obx(() {
                return CircleAvatar(
                  radius: 40,
                  backgroundImage: selectedImage.value != null
                      ? FileImage(selectedImage.value!)
                      : (profileCtrl.userImageUrl.value.isNotEmpty
                          ? NetworkImage(profileCtrl.userImageUrl.value) as ImageProvider
                          : null),
                  child: selectedImage.value == null && profileCtrl.userImageUrl.value.isEmpty
                      ? const Icon(Icons.camera_alt, color: Colors.white)
                      : null,
                );
              }),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Name',
                labelStyle: TextStyle(color: Colors.white70),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bioCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Bio',
                labelStyle: TextStyle(color: Colors.white70),
                enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
              ),
            ),
            const SizedBox(height: 24),
            Obx(() => profileCtrl.isUpdating.value
                ? const CircularProgressIndicator(color: Colors.white)
                : ElevatedButton(
                    onPressed: () {
                      profileCtrl.updateProfile(
                        name: nameCtrl.text.trim(),
                        bio: bioCtrl.text.trim(),
                        imageFile: selectedImage.value,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueAccent,
                      minimumSize: const Size(double.infinity, 45),
                    ),
                    child: const Text('Save Changes', style: TextStyle(color: Colors.white)),
                  )),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _showManagePostSheet(BuildContext context, FeedPost post, ProfileController ctrl) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        decoration: const BoxDecoration(
          color: Color(0xff1a1a2e),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined, color: Colors.white),
              title: const Text('Edit Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
              onTap: () {
                Get.back();
                _showEditPostOptions(context, post, ctrl);
              },
            ),
            const Divider(color: Colors.white10),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: const Text('Delete Post', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
              onTap: () {
                Get.back();
                _showDeletePostConfirmation(context, post, ctrl);
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showSavedPostOptions(BuildContext context, FeedPost post, ProfileController ctrl) {
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;
    final isMe = post.authorId == currentUserId;

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        decoration: const BoxDecoration(
          color: Color(0xff1a1a2e),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
            if (isMe) ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined, color: Colors.white),
                title: const Text('Edit Post', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                onTap: () {
                  Get.back();
                  _showEditPostOptions(context, post, ctrl);
                },
              ),
              const Divider(color: Colors.white10),
            ],
            ListTile(
              leading: const Icon(Icons.bookmark_remove_outlined, color: Colors.orangeAccent),
              title: const Text('Unsave Post', style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.w500)),
              onTap: () async {
                Get.back();
                final homeCtrl = Get.isRegistered<HomeController>() ? Get.find<HomeController>() : Get.put(HomeController());
                await homeCtrl.toggleSavePost(post);
                ctrl.fetchProfileData();
              },
            ),
            if (isMe) ...[
              const Divider(color: Colors.white10),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text('Delete Post', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                onTap: () {
                  Get.back();
                  _showDeletePostConfirmation(context, post, ctrl);
                },
              ),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _showEditPostOptions(BuildContext context, FeedPost post, ProfileController ctrl) {
    final captionController = TextEditingController(text: post.caption);
    final locationController = TextEditingController(text: post.location);
    final hideLikes = post.hideLikeCount.obs;
    final turnOffComments = post.turnOffCommenting.obs;

    final filteredLocations = <String>[].obs;

    Get.bottomSheet(
      Container(
        height: Get.height * 0.8,
        decoration: const BoxDecoration(
          color: Color(0xff121225),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(onPressed: () => Get.back(), child: const Text('Cancel', style: TextStyle(color: Colors.white70))),
                  const Text('Edit Info', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  TextButton(
                    onPressed: () async {
                      Get.back();
                      final homeCtrl = Get.isRegistered<HomeController>() ? Get.find<HomeController>() : Get.put(HomeController());
                      await homeCtrl.editPost(
                        post.postId,
                        newCaption: captionController.text.trim(),
                        newLocation: locationController.text.trim(),
                        hideLikeCount: hideLikes.value,
                        turnOffCommenting: turnOffComments.value,
                      );
                      ctrl.fetchProfileData();
                    },
                    child: const Text('Save', style: TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 60, height: 60,
                        margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(image: NetworkImage(post.imageUrl), fit: BoxFit.cover),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: captionController,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          maxLines: 4,
                          decoration: const InputDecoration(
                            hintText: 'Write a caption...',
                            hintStyle: TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white12, height: 32),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.location_on_outlined, color: Colors.white),
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: locationController,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          onChanged: (val) async {
                            final currentVal = val.trim();
                            if (currentVal.isEmpty) {
                              filteredLocations.clear();
                              return;
                            }
                            // Debounce logic simulation
                            await Future.delayed(const Duration(milliseconds: 500));
                            if (locationController.text.trim() != currentVal) return;

                            try {
                              final query = Uri.encodeComponent(currentVal);
                              final response = await http.get(
                                Uri.parse('https://nominatim.openstreetmap.org/search?q=$query&format=json&addressdetails=1&limit=5'),
                                headers: {'User-Agent': 'InstaCloneDevApp/1.0'},
                              );
                              if (response.statusCode == 200) {
                                final List data = json.decode(response.body);
                                filteredLocations.assignAll(
                                  data.map((item) {
                                    final rawName = item['display_name']?.toString() ?? '';
                                    final parts = rawName.split(',').take(3).map((e) => e.trim()).toList();
                                    return parts.join(', ');
                                  }).toList()
                                );
                              }
                            } catch (e) {
                              debugPrint('Location fetch error: $e');
                            }
                          },
                          decoration: const InputDecoration(
                            hintText: 'Add Location',
                            hintStyle: TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                          ),
                        ),
                        // Horizontal row of suggestions
                        Obx(() {
                          if (filteredLocations.isEmpty) return const SizedBox.shrink();
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: filteredLocations.map((loc) => 
                                GestureDetector(
                                  onTap: () {
                                    locationController.text = loc;
                                    filteredLocations.clear();
                                  },
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 8, top: 4, bottom: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.blueAccent.withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: Colors.blueAccent.withOpacity(0.3)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.location_on, color: Colors.blueAccent, size: 14),
                                        const SizedBox(width: 4),
                                        Text(loc, style: const TextStyle(color: Colors.white, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                )
                              ).toList(),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white12, height: 32),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text('Advanced Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  Obx(() => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Hide like and view counts on this post', style: TextStyle(color: Colors.white, fontSize: 13)),
                    value: hideLikes.value,
                    onChanged: (val) => hideLikes.value = val,
                    activeColor: Colors.blueAccent,
                  )),
                  Obx(() => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Turn off commenting', style: TextStyle(color: Colors.white, fontSize: 13)),
                    value: turnOffComments.value,
                    onChanged: (val) => turnOffComments.value = val,
                    activeColor: Colors.blueAccent,
                  )),
                ],
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _showDeletePostConfirmation(BuildContext context, FeedPost post, ProfileController ctrl) {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xff1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Post?', style: TextStyle(color: Colors.white)),
        content: const Text('This will remove your post permanently.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel', style: TextStyle(color: Colors.white54))),
          TextButton(
            onPressed: () async {
              Get.back();
              final homeCtrl = Get.isRegistered<HomeController>() ? Get.find<HomeController>() : Get.put(HomeController());
              await homeCtrl.deletePost(post.postId);
              ctrl.fetchProfileData();
            },
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
