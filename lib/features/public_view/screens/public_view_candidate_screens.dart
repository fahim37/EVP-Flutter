import 'package:giveandtake/core/common/widgets/profile_photo_viewer.dart';
import 'package:giveandtake/core/common/widgets/profile_placeholders.dart';
import 'package:giveandtake/core/common/widgets/profile_credentials.dart';
import 'package:giveandtake/core/utils/candidate_display.dart';
import 'package:giveandtake/core/common/widgets/profile_education_entry.dart';
import 'package:giveandtake/core/services/qualification_catalog_service.dart';

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/network/constants/api_constants.dart';
import '../../../core/network/services/auth_storage_service.dart';
import '../../messaging/presentation/screens/messaging_screen.dart';
import '../../messaging/presentation/widgets/invite_to_apply_sheet.dart';
import '../../company/presentation/controller/company_details_controller.dart';
import '../models/get_resume_public_view_response_model.dart';
import '../widgets/public_profile_action_row.dart';


class PublicViewCandidateScreen extends StatefulWidget {
  final String slug;
  const PublicViewCandidateScreen({super.key, required this.slug});

  @override
  State<PublicViewCandidateScreen> createState() =>
      _PublicViewCandidateScreenState();
}

class _PublicViewCandidateScreenState extends State<PublicViewCandidateScreen> {
  final controller = Get.find<CompanyDetailsController>();

  /// Recruiters and companies can invite the candidate or message them.
  bool _canInvite = false;
  String? _myId;

  @override
  void initState() {
    super.initState();
    QualificationCatalogService.refresh();
    final auth = Get.find<AuthStorageService>();
    Future.wait([auth.getUserRole(), auth.getUserId()]).then((r) {
      if (mounted) {
        setState(() {
          _canInvite = r[0] == 'recruiter' || r[0] == 'company';
          _myId = r[1];
        });
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.getCandidatePublicView(widget.slug);
    });
  }

  Future<void> _inviteToApply(Resume resume) async {
    final roomId = await showInviteToApplySheet(
      context,
      candidateId: resume.userId!,
      candidateName: resume.firstName,
    );
    if (roomId != null && roomId.isNotEmpty && mounted) {
      await Get.to(() => MessagingScreen(roomId: roomId));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_sharp, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text('Public view', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF2B7FD0),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SafeArea(
        child: Obx(() {
          /// ================= LOADING =================
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          /// ================= ERROR =================
          if (controller.errorMessage.value.isNotEmpty) {
            return Center(child: Text(controller.errorMessage.value));
          }

          final data = controller.candidateView.value;

          if (data == null || data.resume == null) {
            return const Center(child: Text("No data found"));
          }

          final resume = data.resume!;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                /// ================= HEADER =================
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    /// Banner
                    SizedBox(
                      height: 200,
                      width: double.infinity,
                      child: ProfilePhotoTap(url: resume.banner, title: 'Cover photo', child: ProfileBannerImage(url: resume.banner),),
                    ),

                    /// Profile Image
                    Positioned(
                      bottom: -48,
                      left: 16,
                      child: Container(
                        width: 96,
                        height: 96,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(.15),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: ProfilePhotoTap(url: resume.photo, title: 'Profile photo', child: ProfileAvatarImage(
                            url: resume.photo,
                            name: [resume.firstName, resume.lastName],
                            fontSize: 28,
                          ),),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -45,
                      left: 128,
                      right: 16,
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Obx(
                          () => PublicProfileActionRow(
                            isFollowing: controller.isFollowing.value,
                            onFollow: controller.toggleFollow,
                            onShare: _shareProfile,
                            showFollow: false,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 58),

                /// ====== SOCIAL + FOLLOW + SHARE (after profile image) ======
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_candidateSocialLinks(resume)],
                  ),
                ),

                const SizedBox(height: 12),

                /// ================= NAME =================
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${resume.firstName ?? ""} ${resume.lastName ?? ""}",
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (candidateHeadline(resume.title) != null)
                        Text(
                          candidateHeadline(resume.title)!,
                          style: const TextStyle(color: Colors.grey),
                        ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 16,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "${resume.country ?? ""}${resume.city != null && resume.city!.isNotEmpty ? ", ${resume.city}" : ""}",
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (resume.immediatelyAvailable == true)
                        const Row(
                          children: [
                            Icon(Icons.circle, size: 10, color: Colors.green),
                            SizedBox(width: 6),
                            Text(
                              "Immediately Available",
                              style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),

                if (_canInvite &&
                    (resume.userId ?? '').isNotEmpty &&
                    resume.userId != _myId) ...[
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => _inviteToApply(resume),
                            icon: const Icon(Icons.work_outline, size: 18),
                            label: const Text('Invite to apply'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2B7FD0),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => Get.to(
                              () => MessagingScreen(
                                candidateUserId: resume.userId,
                              ),
                            ),
                            icon: const Icon(Icons.message_outlined, size: 18),
                            label: const Text('Message'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFF2B7FD0),
                              side: const BorderSide(color: Color(0xFF2B7FD0)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                /// ================= ABOUT =================
                _sectionTitle("About"),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    resume.aboutUs ?? "No description provided",
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),

                const SizedBox(height: 20),

                /// ================= EXPERIENCE =================
                _divider(),
                _sectionTitle("Experience"),
                const SizedBox(height: 10),

                if (data.experiences != null && data.experiences!.isNotEmpty)
                  ...data.experiences!.map((e) => _experienceItem(e)).toList()
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                    child: Text("No experience added"),
                  ),

                const SizedBox(height: 20),

                /// ================= EDUCATION =================
                _divider(),
                _sectionTitle("Education"),
                const SizedBox(height: 10),

                if (data.education != null && data.education!.isNotEmpty)
                  ...data.education!.map((e) => _educationItem(e)).toList()
                else
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                    child: Text("No education added"),
                  ),

                ProfileCredentials(
                  skills: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// ================= SKILLS =================
                      if (resume.skills != null &&
                          resume.skills!.isNotEmpty) ...[
                        _sectionTitle("Skills"),
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: resume.skills!
                                .map((e) => _skillChip(e))
                                .toList(),
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),
                    ],
                  ),
                  certifications: resume.certifications,
                  languages: resume.languages,
                  awards: data.awardsAndHonors
                      .map((award) => award.toJson())
                      .toList(),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        }),
      ),
    );
  }

  /// ================= UI HELPERS =================

  /// Opens the OS share sheet with this candidate's public profile link.
  Future<void> _shareProfile() async {
    final resume = controller.candidateView.value?.resume;
    final name = resume != null
        ? "${resume.firstName ?? ''} ${resume.lastName ?? ''}".trim()
        : '';
    final url = "${ApiConstants.webBaseUrl}/cp/${widget.slug}";
    final text = name.isNotEmpty
        ? "Check out $name on EVPitch:\n$url"
        : "Check out this profile on EVPitch:\n$url";
    await Share.share(text, subject: 'EVPitch profile');
  }

  /// Candidate social links (URLs only — rendered as generic link icons).
  Widget _candidateSocialLinks(Resume resume) {
    final links = resume.sLink
        .where((l) => (l.url ?? '').trim().isNotEmpty)
        .toList();
    if (links.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: links.map((l) {
        return GestureDetector(
          onTap: () async {
            final uri = Uri.parse(l.url!.trim());
            if (await canLaunchUrl(uri)) {
              await launchUrl(uri, mode: LaunchMode.externalApplication);
            } else {
              Get.snackbar('Error', 'Could not open ${l.url}');
            }
          },
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F8FF),
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: const Color(0xFF8ABAF0), width: 1),
            ),
            child: const Icon(Icons.link, color: Color(0xFF2B7FD0), size: 18),
          ),
        );
      }).toList(),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(
        title,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _divider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Divider(),
    );
  }

  Widget _skillChip(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE7EDFF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF3F51B5),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _experienceItem(Experience e) {
    final position = (e.position ?? '').trim();
    final company = (e.company ?? '').trim();
    final location = [e.city, e.country]
        .map((part) => (part ?? '').trim())
        .where((part) => part.isNotEmpty)
        .join(', ');
    final description = (e.jobDescription ?? '').trim();
    return ListTile(
      leading: const Icon(Icons.work_outline),
      title: Text(
        position.isNotEmpty ? position : company,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (position.isNotEmpty && company.isNotEmpty) Text(company),
          Text(
            "${_formatDate(e.startDate)} - ${e.endDate != null ? _formatDate(e.endDate) : "Present"}",
          ),
          if (location.isNotEmpty) Text(location),
          if (description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Html(
                data: description,
                style: {
                  "body": Style(
                    fontSize: FontSize(13),
                    color: const Color(0xFF4A5568),
                    lineHeight: const LineHeight(1.5),
                    margin: Margins.zero,
                    padding: HtmlPaddings.zero,
                  ),
                  "p": Style(margin: Margins.zero, padding: HtmlPaddings.zero),
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _educationItem(Education e) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Obx(
        () => ProfileEducationEntry(
          institution: e.instituteName,
          qualification: QualificationCatalogService.label(e.degree),
          fieldOfStudy: e.fieldOfStudy,
          dates:
              "${_formatDate(e.startDate)} - ${e.graduationDate != null
                  ? _formatDate(e.graduationDate)
                  : e.startDate != null
                  ? 'Present'
                  : 'N/A'}",
        ),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return "N/A";
    const months = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    return "${months[date.month - 1]} ${date.year}";
  }
}
