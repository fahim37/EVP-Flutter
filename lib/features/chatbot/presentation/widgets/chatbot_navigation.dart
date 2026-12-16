import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../../core/network/services/auth_storage_service.dart';
import '../../../Home/presentation/screen/candidate_profile_screen.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../../auth/presentation/screens/signup_screen.dart';
import '../../../company/presentation/screen/company_change_password_screen.dart';
import '../../../company/presentation/screen/manage_job_req_screen.dart';
import '../../../elevator/presentation/controller/resume_check_controller.dart';
import '../../../home_static_screens/data/models/contactus_model.dart';
import '../../../home_static_screens/presentation/screen/Terms_screen.dart';
import '../../../home_static_screens/presentation/screen/blog.dart';
import '../../../home_static_screens/presentation/screen/contact_us_screen.dart';
import '../../../home_static_screens/presentation/screen/frequently_questions.dart';
import '../../../home_static_screens/presentation/screen/privacy_policy.dart';
import '../../../job_listing/presentation/screens/all_jobs_screen.dart';
import '../../../job_listing/presentation/screens/bookmark_jobs_screen.dart';
import '../../../messaging/presentation/screens/messaging_screen.dart';
import '../../../profile_dasboard/presentation/screens/change_pass_screen.dart';
import '../../../profile_dasboard/presentation/screens/payment_history.dart';
import '../../../recruiter_account/presentation/screens/all_jobs_screen.dart'
    as recruiter_jobs;
import '../../../recruiter_account/presentation/screens/change_password_screen.dart';
import '../../../recruiter_account/presentation/screens/create_job_screen.dart';
import '../../../subscription/screens/subscription_screen.dart';

/// The app screen for a website path used by a chat card. Each account type
/// uses the same screens as its menu. Null when that account has no such screen.
Widget Function()? chatbotScreen(String path, String role) {
  final candidate = role == 'candidate';
  final recruiter = role == 'recruiter';
  final company = role == 'company';
  return switch (path) {
    '/user-pricing' when candidate => () => const SubscriptionScreen(),
    '/alljobs' => () => const AllJobsScreen(),
    '/account' when candidate => () => const CandidateProfileScreen(),
    '/account/payment-history' => () => const PaymentHistoryScreen(),
    '/account/change-password' when candidate => () => ChangePasswordScreen(),
    '/account/change-password' when recruiter => () => ChangePassword(),
    '/account/change-password' when company =>
      () => CompanyChangePasswordScreen(),
    '/bookmarks' when candidate => () => BookmarkJobsScreen(),
    '/messages' => () => MessagingScreen(),
    '/add-job' when recruiter || company => () => CreateJobScreen(),
    '/recruiter-dashboard' when recruiter =>
      () => recruiter_jobs.AllJobsScreen(),
    '/recruiter-dashboard' when company => () => ManageJobPostScreen(),
    '/contact-us' => () => ContactUsScreen(member: EditProfileModel()),
    '/register' => () => const SignupScreen(),
    '/login' => () => const LoginScreen(),
    '/faq' => () => FrequentlyQuestions(),
    '/blogs' => () => BlogScreen(),
    '/terms-condition' => () => TermsandConditions(),
    '/privacy-policy' => () => PrivacyPolicy(),
    _ => null,
  };
}

const _openToEveryone = {
  '/alljobs',
  '/register',
  '/login',
  '/faq',
  '/blogs',
  '/terms-condition',
  '/privacy-policy',
};

/// Opens the screen for a card, asking guests to log in first where needed.
Future<void> openChatbotPage(String path) async {
  if (!_openToEveryone.contains(path)) {
    final auth = Get.find<AuthStorageService>();
    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) {
      Get.to(() => const LoginScreen());
      return;
    }
    final role = (await auth.getUserRole())?.toLowerCase() ?? '';
    if (path == '/elevator-video-pitch' && role == 'candidate') {
      Get.put(ResumeCheckController()).checkResumeAndNavigate();
      return;
    }
    final screen = chatbotScreen(path, role);
    if (screen == null) {
      Get.snackbar(
        'Not available here',
        'This page isn\'t part of your account. Please use the menu instead.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    Get.to(screen);
    return;
  }
  Get.to(chatbotScreen(path, '')!);
}

void openChatbotJob(String id) =>
    Get.toNamed('/alljobs/${Uri.encodeComponent(id)}');
