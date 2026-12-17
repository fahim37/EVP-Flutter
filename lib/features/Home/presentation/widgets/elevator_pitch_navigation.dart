import 'package:flutter/material.dart';
import 'package:flutx_core/core/debug_print.dart';
import 'package:get/get.dart';

import '../../../auth/presentation/controller/auth_controller.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../../company/presentation/controller/company_account_controller.dart';
import '../../../elevator/presentation/controller/resume_check_controller.dart';
import '../../../recruiter_account/presentation/controller/recruiter_controller.dart';
import '../../../recruiter_account/presentation/screens/create_recruiter_account.dart';
import '../../../recruiter_account/presentation/screens/recruiter_page.dart';

/// Handles the "Elevator Pitch & Resume" button with role-based navigation:
///  - Guest (no token)  → LoginScreen
///  - Candidate         → existing ResumeCheckController flow (unchanged)
///  - Recruiter         → calls fetchRecruiterInfo API; if not found → setup,
///                        else → RecruiterPageScreen
///  - Company           → calls fetchCompanyInfo API; if companies list is
///                        non-empty → company dashboard, else → account setup
Future<void> openElevatorPitch() async {
  final authController = Get.find<AuthController>();

  // 1. Guest: no access token → go to LoginScreen
  final accessToken = await authController.authStorageService.getAccessToken();
  if (accessToken == null || accessToken.isEmpty) {
    Get.to(() => const LoginScreen());
    return;
  }

  final userRole = await authController.authStorageService.getUserRole();

  // 2. Candidate: keep existing behaviour
  if (userRole == 'candidate') {
    final resumeController = Get.put(ResumeCheckController());
    resumeController.checkResumeAndNavigate();
    return;
  }

  // 3. Recruiter: fetch recruiter profile and navigate accordingly
  if (userRole == 'recruiter') {
    final userId = await authController.authStorageService.getUserId();
    if (userId == null || userId.isEmpty) {
      Get.snackbar('Error', 'User ID not found. Please log in again.');
      return;
    }

    // Show loading overlay
    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    try {
      // Route on a real recruiter profile, not the always-null message.
      final hasProfile = await Get.find<RecruiterController>()
          .hasRecruiterProfile();
      if (Get.isDialogOpen ?? false) Get.back();
      DPrint.log('Recruiter hasProfile: $hasProfile');
      if (hasProfile) {
        Get.to(() => const RecruiterPageScreen());
      } else {
        Get.to(() => CreateRecruiterAccount());
      }
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      DPrint.log('Recruiter fetch error: $e');
      Get.to(() => CreateRecruiterAccount());
    }
    return;
  }

  // 4. Company: fetch company info and navigate based on whether company exists
  if (userRole == 'company') {
    final companyController = Get.find<CompanyAccountController>();
    await companyController.navigateFromElevatorPitch();
    return;
  }

  // 5. Other roles: fallback
  Get.snackbar(
    'Not Available',
    'This feature is not available for your account type.',
    snackPosition: SnackPosition.BOTTOM,
  );
}
