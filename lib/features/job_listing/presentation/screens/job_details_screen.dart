import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/theme/app_colors.dart';
import 'package:giveandtake/features/company/presentation/screen/public_view_seach_screen.dart';
import 'package:giveandtake/features/job_listing/presentation/screens/bookmark_jobs_screen.dart';
import 'package:giveandtake/features/recruiter_account/presentation/screens/recruiter_public_view.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/network/constants/api_constants.dart';
import '../../../../core/network/services/auth_storage_service.dart';
import '../controllers/bookmark_controller.dart';
import '../controllers/applied_job_status_controller.dart';
import '../controllers/job_details_controller.dart';
import '../../domain/repo/job_listing_repository.dart';
import '../widgets/job_availability_builder.dart';
import '../../domain/job_availability.dart';

class JobDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> jobData;

  const JobDetailsScreen({super.key, required this.jobData});

  @override
  State<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends State<JobDetailsScreen>
    with WidgetsBindingObserver {
  late Map<String, dynamic> jobData;
  late Future<String?> _role;
  bool _refreshing = true;
  String? _loadError;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    jobData = widget.jobData;
    _role = Get.find<AuthStorageService>().getUserRole();
    WidgetsBinding.instance.addObserver(this);
    _refreshDetails();
  }

  Future<void> _refreshDetails() async {
    if (!mounted) return;
    setState(() {
      _refreshing = true;
      _loadError = null;
    });
    try {
      final raw = jobData['raw'] ?? jobData;
      final id = (raw['_id'] ?? jobData['_id'] ?? jobData['id'] ?? '')
          .toString();
      final result = await Get.find<JobListingRepository>().getJobDetails(id);
      if (!mounted) return;
      result.fold(
        (_) => setState(() {
          _loadError =
              'Could not check whether this job is still open. Tap refresh to retry.';
        }),
        (success) => setState(() {
          jobData = {...jobData, ...success.data.toDisplayMap()};
        }),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadError =
              'Could not check whether this job is still open. Tap refresh to retry.';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _refreshing = false;
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_refreshing) {
      _role = Get.find<AuthStorageService>().getUserRole();
      _refreshDetails();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _shareJob({
    required BuildContext shareContext,
    required Map<String, dynamic> raw,
    required String? title,
    required String? company,
  }) async {
    if (_sharing) return;
    final jobId = (raw['_id'] ?? jobData['_id'] ?? jobData['id'] ?? '')
        .toString()
        .trim();
    if (jobId.isEmpty) {
      Get.snackbar('Share unavailable', 'This job link is not available.');
      return;
    }

    final url =
        '${ApiConstants.webBaseUrl}/alljobs/${Uri.encodeComponent(jobId)}';
    final text = [
      'Check out this job on EVPitch:',
      if ((title ?? '').trim().isNotEmpty) title!.trim(),
      if ((company ?? '').trim().isNotEmpty) 'at ${company!.trim()}',
      url,
    ].join('\n');

    final box = shareContext.findRenderObject();
    if (box is! RenderBox || !box.hasSize || box.size.isEmpty) {
      await _showShareFallback(url);
      return;
    }
    final origin = (box.localToGlobal(Offset.zero) & box.size).intersect(
      Offset.zero & MediaQuery.sizeOf(shareContext),
    );
    if (origin.isEmpty) {
      await _showShareFallback(url);
      return;
    }

    setState(() => _sharing = true);
    try {
      // iOS 26 can require a popover origin on iPhones as well as iPads.
      await Share.share(
        text,
        subject: 'EVPitch job',
        sharePositionOrigin: origin,
      );
    } catch (error) {
      debugPrint('Could not open job share sheet: $error');
      if (mounted) await _showShareFallback(url);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _showShareFallback(String url) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Share unavailable'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The share sheet could not be opened. You can copy the job link instead.',
            ),
            const SizedBox(height: 12),
            SelectableText(url),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await Clipboard.setData(ClipboardData(text: url));
                if (!mounted || !dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Job link copied.')),
                );
              } catch (_) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unable to copy the link. Please try again.'),
                  ),
                );
              }
            },
            child: const Text('Copy link'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return JobAvailabilityBuilder(
      job: Map<String, dynamic>.from(jobData['raw'] ?? jobData),
      builder: _buildDetails,
    );
  }

  Widget _buildDetails(BuildContext context, JobAvailability availability) {
    final raw = jobData['raw'] ?? {};
    final jobId = (raw['_id'] ?? jobData['_id'] ?? jobData['id'] ?? '')
        .toString();
    final appliedJobStatus = Get.find<AppliedJobStatusController>();

    // Check if job is from company or recruiter
    final bool isCompanyJob = raw['companyId'] != null;
    final bool isRecruiterJob = raw['recruiterId'] != null;

    // Get company name or recruiter name
    final String? company = isCompanyJob
        ? raw['companyId']['cname'] as String?
        : isRecruiterJob
        ? '${raw['recruiterId']['firstName'] ?? ''} ${raw['recruiterId']['sureName'] ?? ''}'
              .trim()
        : jobData['company'] as String?;

    // Get logo URL - clogo for company, photo for recruiter
    final String? logoUrl = isCompanyJob
        ? raw['companyId']['clogo'] as String?
        : isRecruiterJob
        ? raw['recruiterId']['photo'] as String?
        : null;
    final String postedBySlug = isCompanyJob
        ? (raw['companyId']?['slug']?.toString() ?? '')
        : isRecruiterJob
        ? (raw['recruiterId']?['slug']?.toString() ?? '')
        : '';

    final String? location =
        raw['location'] as String? ?? jobData['location'] as String?;
    final String? title =
        raw['title'] as String? ?? jobData['title'] as String?;
    final String? posted = (raw['publishDate'] ?? raw['createdAt'])
        ?.toString()
        .split('T')
        .first;
    final String? description = raw['description'] as String?;
    final String? experience = raw['experience'] as String?;
    final String? employmentType = raw['employement_Type'] as String?;
    final String? positions = raw['vacancy']?.toString();
    final String? compensation =
        (raw['compensation'] as String?) ??
        (raw['salaryRange'] as String?) ??
        jobData['salary'] as String?;
    final String? deadline = (raw['deadline'] ?? raw['expiryDate'])
        ?.toString()
        .split('T')
        .first;
    final List<dynamic> applicationRequirements =
        (raw['applicationRequirement'] as List<dynamic>?) ?? [];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        actions: [
          IconButton(
            onPressed: _refreshing ? null : _refreshDetails,
            tooltip: 'Refresh job',
            icon: const Icon(Icons.refresh),
          ),
        ],
        title: const Text(
          'Job Details',
          style: TextStyle(
            color: AppColors.textBlack,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            if (_refreshing) const LinearProgressIndicator(),
            if (!availability.canApply || _loadError != null)
              Container(
                width: double.infinity,
                color: Colors.amber.shade50,
                padding: const EdgeInsets.all(16),
                child: Text(
                  availability.message ?? _loadError!,
                  style: TextStyle(color: Colors.brown.shade800),
                ),
              ),
            // ================== TOP BANNER ==================
            Container(
              constraints: const BoxConstraints(minHeight: 160),
              width: double.infinity,
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/allJobs.jpeg'),
                  fit: BoxFit.cover,
                ),
              ),
              child: Container(
                color: Colors.black.withOpacity(0.6), // Dark overlay
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Browse Jobs',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Browse our curated job openings across industries and locations. Use smart filters to find roles that match your skills, experience, and career goals—your next opportunity starts here.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1,
                      ),
                    ),
                    // Breadcrumbs
                  ],
                ),
              ),
            ),

            // ================== MAIN CONTENT ==================
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 16.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Back Button

                  // Job Header (Logo + Title + Info)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  30,
                                ), // Circular logo
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(30),
                                child: logoUrl != null && logoUrl.isNotEmpty
                                    ? Image.network(
                                        logoUrl,
                                        fit: BoxFit.cover,
                                        errorBuilder: (c, e, s) => const Icon(
                                          Icons.business,
                                          color: AppColors.primaryBlue,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.business,
                                        color: AppColors.primaryBlue,
                                      ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title ?? 'Unknown Title',
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.black,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: postedBySlug.isEmpty
                                            ? null
                                            : () {
                                                if (isCompanyJob) {
                                                  Get.to(
                                                    () => PublicViewSeachScreen(
                                                      slug: postedBySlug,
                                                    ),
                                                  );
                                                  return;
                                                }

                                                if (isRecruiterJob) {
                                                  Get.to(
                                                    () =>
                                                        RecruiterPublicViewScreen(
                                                          slug: postedBySlug,
                                                        ),
                                                  );
                                                }
                                              },
                                        child: Text(
                                          company ?? 'Unknown Company',
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: postedBySlug.isEmpty
                                                ? Colors.black87
                                                : AppColors.primaryBlue,
                                          ),
                                        ),
                                      ),
                                      if (location != null &&
                                          location.isNotEmpty) ...[
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8.0,
                                          ),
                                          child: Icon(
                                            Icons.location_on,
                                            size: 14,
                                            color: Colors.blue.shade700,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            location,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: Colors.grey.shade600,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Tags (Full Time etc)
                        Wrap(
                          spacing: 8,
                          children: [
                            if (employmentType != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFFE0E7FF,
                                  ), // Light blue bg
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  employmentType,
                                  style: const TextStyle(
                                    color: Color(0xFF3730A3), // Dark blue text
                                    fontWeight: FontWeight.w500,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Job Description
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Job Description',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Html(
                          data: description ?? '',
                          style: {
                            "body": Style(
                              fontSize: FontSize(14),
                              color: Colors.grey.shade800,
                              lineHeight: LineHeight(1.6),
                              margin: Margins.zero,
                              padding: HtmlPaddings.zero,
                            ),
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: Builder(
                      builder: (shareContext) => OutlinedButton.icon(
                        onPressed: _sharing
                            ? null
                            : () => _shareJob(
                                shareContext: shareContext,
                                raw: raw,
                                title: title,
                                company: company,
                              ),
                        icon: const Icon(Icons.share_outlined),
                        label: const Text('Share job'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF2563EB),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Buttons
                  // Save Job / Apply Now — candidates & guests only.
                  // Recruiters and companies can't apply, so hide the actions.
                  FutureBuilder<String?>(
                    future: _role,
                    builder: (context, roleSnap) {
                      final role = roleSnap.data?.trim().toLowerCase();
                      if (role == 'recruiter' || role == 'company') {
                        return const SizedBox.shrink();
                      }
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.grey.shade200),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: OutlinedButton(
                                onPressed: () async {
                                  final bookmarkCtl =
                                      Get.isRegistered<BookmarkController>()
                                      ? Get.find<BookmarkController>()
                                      : Get.put(
                                          BookmarkController(),
                                          permanent: true,
                                        );

                                  Get.dialog(
                                    const Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                    barrierDismissible: false,
                                  );
                                  final success = await bookmarkCtl.addJob(
                                    jobData,
                                  );
                                  Get.back();

                                  if (success) {
                                    Get.snackbar(
                                      'Saved',
                                      'Job bookmarked successfully',
                                    );
                                    Get.to(() => BookmarkJobsScreen());
                                  } else {
                                    Get.snackbar(
                                      'Failed',
                                      'Could not save job',
                                    );
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: Colors.grey.shade300),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text(
                                  'Save Job',
                                  style: TextStyle(
                                    color: Colors.black,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Obx(() {
                              final hasApplied = appliedJobStatus.isApplied(
                                jobId,
                              );
                              final statusLoading =
                                  appliedJobStatus.isLoading.value;

                              return SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed:
                                      hasApplied ||
                                          statusLoading ||
                                          !availability.canApply ||
                                          _refreshing ||
                                          _loadError != null
                                      ? null
                                      : () {
                                          final controller = Get.put(
                                            JobDetailsController(),
                                          );

                                          final applicationData = {
                                            ...jobData,
                                            '_id': jobId,
                                            'id': jobId,
                                            'jobTitle': title,
                                            'companyName': company,
                                            'location': location,
                                            'customQuestion':
                                                raw['customQuestion'] ?? [],
                                            'applicationRequirement':
                                                raw['applicationRequirement'] ??
                                                [],
                                            'raw': raw,
                                          };

                                          controller.checkResumeAndApply(
                                            applicationData,
                                          );
                                        },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: hasApplied
                                        ? Colors.green.shade50
                                        : const Color(0xFF2563EB),
                                    disabledBackgroundColor: hasApplied
                                        ? Colors.green.shade50
                                        : Colors.grey.shade200,
                                    disabledForegroundColor: hasApplied
                                        ? Colors.green.shade700
                                        : Colors.black54,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      side: hasApplied
                                          ? BorderSide(
                                              color: Colors.green.shade700,
                                            )
                                          : BorderSide.none,
                                    ),
                                    elevation: 0,
                                  ),
                                  child: Text(
                                    hasApplied
                                        ? 'Applied'
                                        : !availability.canApply
                                        ? availability.closedButtonLabel
                                        : _loadError != null
                                        ? 'Unable to check availability'
                                        : statusLoading || _refreshing
                                        ? 'Checking...'
                                        : 'Apply Now',
                                    style: TextStyle(
                                      color: hasApplied
                                          ? Colors.green.shade700
                                          : statusLoading ||
                                                !availability.canApply ||
                                                _refreshing ||
                                                _loadError != null
                                          ? Colors.black54
                                          : Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // Job Overview
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Job Overview',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildOverviewRow('Experience', experience),
                        _buildOverviewRow('Positions', positions),
                        _buildOverviewRow('Application Published', posted),
                        if (deadline != null)
                          _buildOverviewRow('Application Deadline', deadline),
                        _buildOverviewRow(
                          'Location Type',
                          raw['location_Type'] as String?,
                        ), // Assuming field exists or generic
                        _buildOverviewRow(
                          'Status',
                          availability.label,
                          isStatus: true,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Application Requirements
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.grey.shade200),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Application Requirements',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (applicationRequirements.isEmpty)
                          const Text(
                            "No specific requirements.",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ...applicationRequirements.map(
                          (req) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 6.0),
                                  child: Icon(
                                    Icons.circle,
                                    size: 6,
                                    color: Colors.red,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    req['requirement'] ?? req.toString(),
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewRow(
    String label,
    String? value, {
    bool isStatus = false,
  }) {
    // If value is null, use placeholder or skip? Screenshot shows labels always.
    final displayValue = value ?? '-';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 12),
          if (isStatus)
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  displayValue,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            Flexible(
              child: Text(
                displayValue,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
