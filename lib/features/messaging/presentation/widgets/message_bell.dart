import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/bottomNavbar/controllers/bottom_nav_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../controller/messaging_controller.dart';
import '../screens/messaging_screen.dart';

class MessageBell extends StatelessWidget {
  MessageBell({super.key, this.iconColor});

  final Color? iconColor;

  final MessagingController _controller =
      Get.isRegistered<MessagingController>()
      ? Get.find<MessagingController>()
      : Get.put(MessagingController(Get.find(), Get.find(), Get.find()));

  Future<void> _openMessages() async {
    await _controller.loadRooms();
    if (Get.isRegistered<BottomNavController>()) {
      Get.find<BottomNavController>().changeIndex(1);
    } else {
      Get.to(() => MessagingScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = iconColor ?? AppColors.textBlack;

    return Obx(() {
      final count = _controller.unreadCount.value;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          IconButton(
            tooltip: 'Messages',
            onPressed: _openMessages,
            icon: Icon(Icons.message_outlined, color: color),
          ),
          if (count > 0)
            Positioned(
              right: 6,
              top: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                child: Text(
                  count > 99 ? '99+' : '$count',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}
