import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/story_controller.dart';

class AnimatedBar extends GetView<StoryController> {
  final int position;

  const AnimatedBar({super.key, required this.position});

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2.0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: <Widget>[
                // Background track
                Obx(
                  () => _buildContainer(
                    double.infinity,
                    position < controller.currentIndex.value
                        ? Colors.white.withOpacity(0.9)
                        : Colors.white.withOpacity(0.35),
                    glow: position < controller.currentIndex.value,
                  ),
                ),
                // Animated fill
                Obx(
                  () => position == controller.currentIndex.value
                      ? AnimatedBuilder(
                          animation: controller.animController,
                          builder: (context, child) {
                            return _buildContainer(
                              constraints.maxWidth *
                                  controller.animController.value,
                              Colors.white,
                              glow: true,
                            );
                          },
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildContainer(double width, Color color, {bool glow = false}) {
    return Container(
      height: 3.5,
      width: width,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10.0),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: Colors.white.withOpacity(0.6),
                  blurRadius: 4,
                  spreadRadius: 0.5,
                ),
              ]
            : null,
      ),
    );
  }
}
