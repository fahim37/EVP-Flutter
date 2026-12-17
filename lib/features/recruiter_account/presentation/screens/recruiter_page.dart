import 'package:giveandtake/core/network/services/profile_image_service.dart';
import 'package:giveandtake/core/common/widgets/profile_photo_viewer.dart';
import 'package:giveandtake/core/common/widgets/profile_placeholders.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/common/widgets/app_scaffold.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/core/network/services/pitch_playback_service.dart';
import 'package:giveandtake/features/notifications/presentation/controller/notifications_controller.dart';
import 'package:giveandtake/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/recruiter_controller.dart';
import 'package:giveandtake/features/Home/presentation/widgets/app_drawer.dart';
import 'package:giveandtake/features/recruiter_account/presentation/widgets/elevator_pitch.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/common/widgets/dashboard_actions.dart';
import '../../../company/presentation/widget/company_invites_section.dart';
import '../widgets/social_media.dart';
import 'all_jobs_screen.dart';
import 'company_info_screen.dart';
import 'connect_with_company_page.dart';
import 'create_job_screen.dart';
import 'edit_profile_page.dart';
import 'public_view_screen.dart';

class RecruiterPageScreen extends StatefulWidget {
  const RecruiterPageScreen({super.key});

  @override
  State<RecruiterPageScreen> createState() => _RecruiterPageScreenState();
}

class _RecruiterPageScreenState extends State<RecruiterPageScreen> {
  final RecruiterController recruiterController =
      Get.find<RecruiterController>();
  final ScrollController horizontalScrollController = ScrollController();

  String _parseHtmlString(String htmlString) {
    final document = RegExp(r'<[^>]*>', multiLine: true, caseSensitive: true);
    return htmlString.replaceAll(document, '');
  }

  String? _accessToken;

  @override
  void initState() {
    super.initState();
    // Eagerly resolve the notifications controller so its onInit runs after
    // login (loads notifications + joins the user's socket room for live
    // 'newNotification' / 'notificationCountUpdated' events).
    if (!Get.isRegistered<NotificationsController>()) {
      Get.put(NotificationsController(Get.find(), Get.find(), Get.find()));
    } else {
      Get.find<NotificationsController>();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final token = await Get.find<AuthStorageService>().getAccessToken();
      if (mounted) {
        setState(() {
          _accessToken = token;
        });
      }
      await recruiterController.fetchProfile();
      await recruiterController.getJob(); // <-- ADD THIS LINE
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      drawer: const AppDrawer(),

      appBar: AppBar(
        title: const Text(
          "Recruiter Dashboard",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF2B7FD0),
        elevation: 0,

        iconTheme: const IconThemeData(
          color: Colors.white,
        ), // <-- Drawer icon visible
        actions: [
          NotificationBell(iconColor: Colors.white),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Obx(() {
          if (recruiterController.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          if (recruiterController.userInfo.value == null) {
            return const Center(child: Text("No recruiter data found."));
          }

          final user = recruiterController.userInfo.value!;
          final pitch = user.elevatorPitch;

          /// ✅ FILTER VALID SOCIAL LINKS
          final socialLinks = user.sLink
              .where((e) => e.url != null && e.url!.trim().isNotEmpty)
              .toList();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Banner + Photo — banner is full-width and flush to the top.
                SizedBox(
                  height: 260,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Banner (full width, no rounded corners / no top gap)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: 200,
                        child: OwnProfilePhoto(
                          role: ProfileImageRole.recruiter,
                          kind: ProfileImageKind.cover,
                          url: user.banner,
                          onChanged: recruiterController.fetchProfile,
                          child: ProfileBannerImage(url: user.banner),),
                      ),

                      // Avatar (sits across the banner edge — small gap below it)
                      Positioned(
                        left: 8,
                        bottom: 0,
                        child: Container(
                          height: 130,
                          width: 130,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.white, width: 2),
                            color: Colors.white,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: OwnProfilePhoto(
                          role: ProfileImageRole.recruiter,
                          kind: ProfileImageKind.photo,
                          url: user.photo,
                          onChanged: recruiterController.fetchProfile,
                          child: ProfileAvatarImage(
                              url: user.photo,
                              name: [user.firstName, user.sureName],
                              fontSize: 36,
                            ),),
                          ),
                        ),
                      ),

                      // // Edit Button
                      // Positioned(
                      //   right: 10,
                      //   bottom: 30,
                      //   child: ElevatedButton.icon(
                      //     style: ElevatedButton.styleFrom(
                      //       backgroundColor: const Color(0xFF2B7FD0),
                      //     ),
                      //     onPressed: () {
                      //       Get.to(() => EditProfilePage(recruiterResponseModel: user,));
                      //     },
                      //     icon: const Icon(Icons.edit, size: 15, color: Colors.white),
                      //     label: const Text(
                      //       'Edit Profile',
                      //       style: TextStyle(
                      //         fontSize: 15,
                      //         fontWeight: FontWeight.bold,
                      //         color: Colors.white,
                      //       ),
                      //     ),
                      //   ),
                      // ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                // ----- Basic Info -----
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${user.firstName.capitalizeFirst} ${user.sureName.capitalizeFirst}",
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "${user.city}, ${user.country}",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF898989),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

                DashboardActions(
                  actions: [
                    if (user.companyId == null)
                      DashboardAction(
                        'Connect with a Company',
                        Icons.post_add,
                        () => Get.to(() => ConnectCompanyPage()),
                      )
                    else
                      DashboardAction(
                        'Leave Company',
                        Icons.logout,
                        () => Get.to(() => CompanyInformation()),
                      ),
                    DashboardAction(
                      'Public View',
                      Icons.public,
                      () => Get.to(() => const PublicViewScreen()),
                    ),
                    DashboardAction(
                      'Post a Job',
                      Icons.business_center_outlined,
                      () => Get.to(() => CreateJobScreen()),
                    ),
                    DashboardAction(
                      'Manage Jobs',
                      Icons.business_center,
                      () => Get.to(() => const AllJobsScreen()),
                    ),
                    DashboardAction(
                      'Edit Profile',
                      Icons.edit,
                      () => Get.to(
                        () => EditProfilePage(recruiterResponseModel: user),
                      ),
                    ),
                  ],
                ),

                CompanyInvitesSection(
                  isCompany: false,
                  currentCompanyName: user.companyId?.cname,
                  onAnswered: recruiterController.fetchProfile,
                ),

                const SizedBox(height: 12),

                // ----- Social Media -----
                if (socialLinks.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: socialLinks.map((link) {
                        return GestureDetector(
                          onTap: () async {
                            final uri = Uri.parse(link.url!.trim());
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            } else {
                              Get.snackbar(
                                "Error",
                                "Could not open ${link.label}",
                                snackPosition: SnackPosition.BOTTOM,
                              );
                            }
                          },
                          child: Tooltip(
                            message: link.label ?? '',
                            child: SocialMedia(
                              image: _getSocialIcon(link.label),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                // Wrap(
                //   spacing: 8,
                //   runSpacing: 8,
                //   children: (user.sLink)
                //       .map(
                //         (link) => GestureDetector(
                //           onTap: () async {
                //             final Uri url = Uri.parse(link.url ?? '');
                //             if (await canLaunchUrl(url)) {
                //               await launchUrl(
                //                 url,
                //                 mode: LaunchMode.externalApplication,
                //               );
                //             } else {
                //               Get.snackbar(
                //                 'Error',
                //                 'Could not open ${link.url}',
                //               );
                //             }
                //           },
                //           child: SocialMedia(image: _getSocialIcon(link.label)),
                //         ),
                //       )
                //       .toList(),
                // ),
                const SizedBox(height: 12),

                const Divider(color: Color(0xFF999999)),

                const SizedBox(height: 12),

                // ----- Elevator Pitch (shown ABOVE the bio) -----
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: ElevatorPitchSection(
                    isOwnProfile: true,
                    hasPitch: pitch?.id.isNotEmpty == true,
                    processingState: pitch?.processing.state,
                    onVideoChanged: recruiterController.fetchProfile,
                    videoUrl: PitchPlaybackService.profileStreamUrl(
                      id: pitch?.id,
                      status: pitch?.status,
                      processingState: pitch?.processing.state,
                      hlsUrl: pitch?.video.hlsUrl,
                    ),
                    httpHeaders: {
                      if (_accessToken != null)
                        "Authorization": "Bearer $_accessToken",
                    },
                  ),
                ),

                const SizedBox(height: 12),

                // ----- Bio (shown BELOW the elevator pitch) -----
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(width: 1, color: Colors.grey),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        _parseHtmlString(user.bio),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF898989),
                        ),
                      ),
                    ),
                  ),
                ),

                // here make me your job list that fetched from backend and will show like listview
                // Inside your Column in RecruiterPageScreen, after ElevatorPitchSection
                const SizedBox(height: 16),

                // Obx(() {
                //   if (recruiterController.isLoading.value) {
                //     return const Center(child: CircularProgressIndicator());
                //   }
                //
                //   final jobs = recruiterController.yourJobList;
                //
                //   if (jobs.isEmpty) {
                //     return const Center(child: Text("No jobs posted yet."));
                //   }
                //
                //   return Container(
                //     margin: const EdgeInsets.all(16),
                //     padding: const EdgeInsets.all(16),
                //     decoration: BoxDecoration(
                //       color: Colors.white,
                //       borderRadius: BorderRadius.circular(12),
                //     ),
                //     child: SingleChildScrollView(
                //       scrollDirection: Axis.horizontal,
                //       child: Column(
                //         crossAxisAlignment: CrossAxisAlignment.center,
                //         mainAxisAlignment: MainAxisAlignment.center,
                //         children: [
                //           Text('Job List', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),),
                //           SizedBox(height: 20,),
                //           Divider(color: Colors.black,thickness: 2,),
                //           SizedBox(height: 20,),
                //           // HEADER ROW
                //         Row(
                //           children: const [
                //             SizedBox(width: 200, child: Text("Job Title", style: TextStyle(fontWeight: FontWeight.bold))),
                //             SizedBox(width: 100, child: Text("Status", style: TextStyle(fontWeight: FontWeight.bold))),
                //             SizedBox(width: 140, child: Text("Ordered", style: TextStyle(fontWeight: FontWeight.bold))),
                //             SizedBox(width: 140, child: Text("Published", style: TextStyle(fontWeight: FontWeight.bold))),
                //             SizedBox(width: 140, child: Text("Expiry", style: TextStyle(fontWeight: FontWeight.bold))),
                //             SizedBox(width: 120, child: Text("Applicants", style: TextStyle(fontWeight: FontWeight.bold))),
                //             SizedBox(width: 140, child: Text("Actions", style: TextStyle(fontWeight: FontWeight.bold))),
                //           ],
                //         ),
                //
                //
                //         const SizedBox(height: 10),
                //           const Divider(color: Colors.grey),
                //
                //           const SizedBox(height: 10),
                //
                //           // ----- JOB ROWS -----
                //           // ----- JOB ROWS AS CARDS -----
                //           Column(
                //             children: List.generate(jobs.length, (index) {
                //               final job = jobs[index];
                //
                //               return Container(
                //                 margin: const EdgeInsets.only(bottom: 12),
                //                 padding: const EdgeInsets.all(16),
                //                 decoration: BoxDecoration(
                //                   color: Colors.white,
                //                   borderRadius: BorderRadius.circular(12),
                //                   border: Border.all(color: Colors.grey.shade300),
                //                   boxShadow: [
                //                     BoxShadow(
                //                       color: Colors.grey.shade200,
                //                       blurRadius: 4,
                //                       offset: const Offset(0, 2),
                //                     ),
                //                   ],
                //                 ),
                //
                //                 child: Row(
                //                   children: [
                //                     SizedBox(width: 200, child: Text(job.title, style: TextStyle(fontWeight: FontWeight.w600))),
                //                     SizedBox(width: 100, child: Text(job.status ?? "")),
                //
                //                     SizedBox(width: 140, child: Text(formatDate(job.createdAt))),
                //                     SizedBox(width: 140, child: Text(formatDate(job.publishDate))),
                //                     SizedBox(width: 140, child: Text(formatDate(job.deadline))),
                //
                //                     SizedBox(
                //                       width: 120,
                //                       child: GestureDetector(
                //                         onTap: () => Get.to(() => ApplicantsListScreen(jobId: job.id)),
                //                         child: Text("View (${job.applicantCount})", style: TextStyle(color: Colors.blue)),
                //                       ),
                //                     ),
                //
                //                     SizedBox(
                //                       width: 140,
                //                       child: Row(
                //                         children: [
                //                           IconButton(
                //                             icon: Icon(Icons.remove_red_eye),
                //                             onPressed: () => Get.to(() => ArchieveJobView(jobId: job.id)),
                //                           ),
                //                           ElevatedButton(
                //                             onPressed: () { DPrint(); },
                //                             style: ElevatedButton.styleFrom(
                //                               backgroundColor: Colors.green.shade100,
                //                               foregroundColor: Colors.green.shade800,
                //                               minimumSize: Size(60, 32),
                //                               padding: EdgeInsets.symmetric(horizontal: 8),
                //                             ),
                //                             child: Text("Archive", style: TextStyle(fontSize: 12)),
                //                           ),
                //                         ],
                //                       ),
                //                     ),
                //                   ],
                //                 ),
                //
                //               );
                //             }),
                //           ),
                //
                //         ],
                //       ),
                //     ),
                //   );
                //
                //
                // }),
              ],
            ),
          );
        }),
      ),
    );
  }

  String _getSocialIcon(String? label) {
    switch (label?.toLowerCase()) {
      case 'linkedin':
        return 'assets/icons/linkedin.png';
      case 'twitter':
        return 'assets/icons/twitter.png';
      case 'upwork':
        return 'assets/icons/upwork_logo_icon_168329.png';
      case 'facebook':
        return 'assets/icons/facebook.png';
      case 'tiktok':
        return 'assets/icons/tiktok.png';
      case 'instagram':
        return 'assets/icons/instagram.png';
      case 'fiverr':
        return 'assets/icons/Fiverr.png';
      default:
        return 'assets/icons/world.png';
    }
  }

  // /// Safe date formatter — accepts String or DateTime (or null)
  // String formatDate(dynamic date) {
  //   if (date == null) return '';
  //   try {
  //     DateTime dt;
  //     if (date is DateTime) {
  //       dt = date;
  //     } else {
  //       // try parse string (handles ISO strings from backend)
  //       dt = DateTime.parse(date.toString());
  //     }
  //     // Example output: 12 Nov, 2025
  //     return DateFormat('dd MMM, yyyy').format(dt);
  //   } catch (e) {
  //     // fallback: just return the original value as string
  //     return date.toString();
  //   }
  // }
}
