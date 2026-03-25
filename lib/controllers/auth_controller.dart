import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:async';
import '../services/auth_service.dart';
import '../views/home_screen.dart';
import '../views/login_screen.dart';
import '../controllers/story_controller.dart';
import '../controllers/home_controller.dart';
import '../controllers/follow_controller.dart';
import '../controllers/profile_controller.dart';

class AuthController extends GetxController {
  final AuthService _service = AuthService();

  final isLoggedIn = false.obs;
  final rememberMe = false.obs;
  final isLoading = false.obs;

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  StreamSubscription? _notificationsSub;

  @override
  void onInit() {
    super.onInit();
    _initRememberMe();
    _loadSavedCredentials();

    // React to Firebase auth state changes
    _service.authStateChanges.listen(_onAuthStateChanged);

    // Check if we should persist the session from a previous run
    _checkInitialAuth();
  }

  void _initRememberMe() {
    rememberMe.value = _service.isRemembered();
  }

  void _loadSavedCredentials() {
    if (rememberMe.value) {
      emailController.text = _service.getSavedEmail() ?? '';
      passwordController.text = _service.getSavedPassword() ?? '';
    }
  }

  void _checkInitialAuth() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && !_service.isRemembered()) {
      await _service.logout();
      isLoggedIn.value = false;
    } else if (user != null) {
      isLoggedIn.value = true;
    }
  }

  void _onAuthStateChanged(User? user) {
    isLoggedIn.value = user != null;
    if (user != null) {
      _listenToNotifications(user.uid);
    } else {
      _notificationsSub?.cancel();
      _notificationsSub = null;
    }
  }

  void _listenToNotifications(String uid) {
    _notificationsSub?.cancel();
    _notificationsSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .where('read', isEqualTo: false)
        .snapshots()
        .listen((snapshot) {
          for (var change in snapshot.docChanges) {
            if (change.type == DocumentChangeType.added) {
              final data = change.doc.data();
              if (data != null && data['type'] == 'story_tag') {
                final fromName = data['fromName'] ?? 'Someone';
                // Show notification popup when the user receives the tag
                if (Get.isSnackbarOpen) {
                  Get.closeCurrentSnackbar();
                }
                Get.snackbar(
                  "New Mention",
                  "@$fromName has mentioned you in their story!",
                  backgroundColor: const Color(0xff764ba2).withOpacity(0.9),
                  colorText: Colors.white,
                  duration: const Duration(seconds: 5),
                  snackPosition: SnackPosition.TOP,
                  margin: const EdgeInsets.all(12),
                  icon: const Icon(
                    Icons.notifications_active,
                    color: Colors.white,
                  ),
                );
                // Mark as read immediately to avoid refiring
                change.doc.reference.update({'read': true});
              }
            }
          }
        });
  }

  void toggleRememberMe(bool? value) {
    rememberMe.value = value ?? false;
    _service.saveRememberMe(rememberMe.value);

    if (!rememberMe.value) {
      _service.clearSavedCredentials();
    }
  }

  Future<void> _handlePostAuth(String email, String password) async {
    await _service.saveRememberMe(rememberMe.value);
    if (rememberMe.value) {
      await _service.saveEmail(email);
      await _service.savePassword(password);
    } else {
      await _service.clearSavedCredentials();
    }
  }

  Future<void> register(GlobalKey<FormState> formKey) async {
    if (formKey.currentState == null || !formKey.currentState!.validate()) {
      return;
    }

    isLoading.value = true;
    try {
      final email = emailController.text.trim();
      final password = passwordController.text.trim();
      UserCredential userCredential = await _service.registerWithEmail(
        email,
        password,
      );

      // Create the user document in Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'name': email.split('@')[0],
            'email': email,
            'imageUrl':
                'https://i.pravatar.cc/150?u=${userCredential.user!.uid}',
            'isActive': true,
            'lastMessage': 'Welcome to Insta Story!',
            'lastMessageTime': 'Now',
            'chattedWith': [],
          });

      await _handlePostAuth(email, password);
      if (!Get.isRegistered<HomeController>()) Get.put(HomeController(), permanent: true);
      if (!Get.isRegistered<FollowController>()) Get.put(FollowController(), permanent: true);
      if (!Get.isRegistered<StoryController>()) Get.put(StoryController());

      isLoggedIn.value = true;
      Get.offAll(() => HomeScreen());
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        "Registration Failed",
        _friendlyError(e.code),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xff764ba2),
        colorText: const Color(0xFFFFFFFF),
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> login(GlobalKey<FormState> formKey) async {
    if (formKey.currentState == null || !formKey.currentState!.validate()) {
      return;
    }

    isLoading.value = true;
    try {
      final email = emailController.text.trim();
      final password = passwordController.text.trim();
      await _service.loginWithEmail(email, password);

      await _handlePostAuth(email, password);
      if (!Get.isRegistered<HomeController>()) Get.put(HomeController(), permanent: true);
      if (!Get.isRegistered<FollowController>()) Get.put(FollowController(), permanent: true);
      if (!Get.isRegistered<StoryController>()) Get.put(StoryController());

      isLoggedIn.value = true;
      Get.offAll(() =>  HomeScreen());
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        "Login Failed",
        _friendlyError(e.code),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xff764ba2),
        colorText: const Color(0xFFFFFFFF),
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _service.sendPasswordResetEmail(email);
      Get.snackbar(
        "Email Sent",
        "Password reset link sent to $email",
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xff764ba2),
        colorText: const Color(0xFFFFFFFF),
      );
    } on FirebaseAuthException catch (e) {
      Get.snackbar(
        "Error",
        _friendlyError(e.code),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xff764ba2),
        colorText: const Color(0xFFFFFFFF),
      );
    }
  }

  Future<void> logout() async {
    await _service.logout();
    isLoggedIn.value = false;

    if (!rememberMe.value) {
      emailController.clear();
      passwordController.clear();
    }

    // Clear all persistent controllers safely preventing cross-contamination
    if (Get.isRegistered<StoryController>()) {
      // Get.find<StoryController>().clearAllStories();
      // Get.delete<StoryController>(force: true);
    }
    if (Get.isRegistered<HomeController>()) Get.delete<HomeController>(force: true);
    if (Get.isRegistered<FollowController>()) Get.delete<FollowController>(force: true);
    if (Get.isRegistered<ProfileController>()) Get.delete<ProfileController>(force: true);

    Get.offAll(() => const LoginScreen());
  }

  /// Maps Firebase error codes to user-friendly messages.
  String _friendlyError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-credential':
        return 'Invalid credentials. Check your email and password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'user-disabled':
        return 'This account has been disabled.';
      default:
        return 'Something went wrong. Please try again.';
    }
  }

  @override
  void onClose() {
    _notificationsSub?.cancel();
    emailController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}
