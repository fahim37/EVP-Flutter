import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/features/auth/presentation/screens/login_screen.dart';
import 'auth_storage_service.dart';

/// Keep the current route and its controllers alive while signing in again.
class SessionRecoveryService {
  static bool pending = false;
  static String? ownerId;

  static Future<void> requireLogin() async {
    if (pending) return;
    pending = true;
    final storage = Get.isRegistered<AuthStorageService>()
        ? Get.find<AuthStorageService>()
        : AuthStorageService();
    ownerId = await storage.getUserId();
    await storage.clearAuthData();
    if (Get.currentRoute.contains('LoginScreen')) {
      pending = false;
      return;
    }
    Get.snackbar(
      'Session expired',
      'Sign in again to continue. Your current work is kept.',
    );
    await Get.to(
      () => const LoginScreen(),
      fullscreenDialog: true,
      preventDuplicates: true,
      curve: Curves.easeInOut,
    );
    pending = false;
  }

  static bool resumeFor(String userId) {
    if (!pending || ownerId != userId) return false;
    pending = false;
    ownerId = null;
    Get.back();
    return true;
  }
}
