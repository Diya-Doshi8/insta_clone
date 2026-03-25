import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:insta_clone/views/home_screen.dart';
import 'package:insta_clone/views/login_screen.dart';
import '../controllers/auth_controller.dart';

class Root extends GetView<AuthController> {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Scaffold(
          backgroundColor: Color(0xff000000),
          body: Center(child: CircularProgressIndicator(color: Colors.white)),
        );
      }
      return controller.isLoggedIn.value
          ?  HomeScreen()
          : const LoginScreen();
    });
  }
}
