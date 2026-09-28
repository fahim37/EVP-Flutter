import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/common/widgets/app_scaffold.dart';
import 'package:giveandtake/core/services/get_user_profile_service.dart';
import 'package:giveandtake/features/Home/presentation/screen/candidate_profile_screen.dart';
import 'package:giveandtake/features/auth/presentation/controller/auth_controller.dart';
import 'package:giveandtake/features/profile_dasboard/presentation/screens/change_pass_screen.dart';
import 'package:giveandtake/features/profile_dasboard/presentation/screens/job_history.dart';
import 'package:giveandtake/features/profile_dasboard/presentation/screens/payment_history.dart';
import 'package:giveandtake/features/profile_dasboard/presentation/screens/personal_iformation_screen.dart';

class ProfileDashboardScreen extends StatelessWidget {
  const ProfileDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final GetUserProfileService profileService =
        Get.find<GetUserProfileService>();

    return AppScaffold(
      // backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          "Profile",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: Color(0xFF000929),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Obx(() {
              final user = profileService.userInfoRx.value;
              final isCandidate = user != null && user.role == 'candidate';

              return Column(
                children: [
                  // View My Profile - only for candidates
                  if (isCandidate)
                    _menuTile(
                      "assets/icons/personalinfo.png",
                      "View My Profile",
                      () {
                        Get.to(() => const CandidateProfileScreen());
                      },
                    ),

                  _menuTile(
                    "assets/icons/personalinfo.png",
                    "Personal Information",
                    () {
                      Get.to(() => const PersonalInfoScreen());
                    },
                  ),
                  _menuTile(
                    "assets/icons/changepass.png",
                    "Change Password",
                    () {
                      Get.to(() => ChangePasswordScreen());
                    },
                  ),
                  _menuTile("assets/icons/jobhistory.png", "Job History", () {
                    Get.to(() => const JobHistoryScreen());
                  }),
                  if (isCandidate)
                    _menuTile(
                      "assets/icons/paymenthistory.png",
                      "Payment History",
                      () {
                        Get.to(() => const PaymentHistoryScreen());
                      },
                    ),
                  _menuTile("assets/icons/logout.png", "Log out", () {
                    Get.find<AuthController>().logout();
                  }),

                  // _menuTile(
                  //     "assets/icons/profile_contactus.png", "Contact Us", () {
                  //   Get.to(() =>  ContactUsScreen(member: EditProfileModel()));
                  // }
                  // ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget _menuTile(String iconPath, String title, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      leading: Image.asset(
        iconPath,
        width: 22,
        height: 24,
        color: Colors.black,
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: Color(0xFF272727),
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
    );
  }
}
