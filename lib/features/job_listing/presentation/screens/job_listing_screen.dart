import 'package:giveandtake/features/job_listing/presentation/controllers/job_details_controller.dart';
import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/theme/app_colors.dart';
import 'package:giveandtake/features/company/presentation/screen/public_view_seach_screen.dart';
import '../controller/job_listing_controller.dart';
import '../controllers/applied_job_status_controller.dart';
import '../../../recruiter_account/presentation/screens/recruiter_public_view.dart';
import '../widgets/job_card.dart';

class JobListingScreen extends StatelessWidget {
  const JobListingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final JobListingController controller =
        Get.isRegistered<JobListingController>()
        ? Get.find<JobListingController>()
        : Get.put(JobListingController(getJobsUseCase: Get.find()));
    final appliedJobStatus = Get.find<AppliedJobStatusController>();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Color(0xffF5F6FF),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textBlack),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          'All Jobs',
          style: TextStyle(
            color: AppColors.textBlack,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Search bar (single field)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color(0xffF5F6FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                // Search TextField
                TextField(
                  inputFormatters: FormValidation.limit(200),
                  onChanged: controller.updateSearchQuery,
                  decoration: InputDecoration(
                    hintText:
                        'Search by job title, keywords, company or country',
                    hintStyle: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textGrey,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: AppColors.textGrey,
                    ),
                    filled: true,
                    fillColor: AppColors.primaryWhite,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(
                        color: AppColors.primaryLightBlue.withValues(
                          alpha: 0.3,
                        ),
                        width: 0.5,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Job list
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.primaryBlue,
                    ),
                  ),
                );
              }

              final jobs = controller.filteredJobs;
              if (jobs.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.work_off, size: 64, color: AppColors.textGrey),
                      SizedBox(height: 16),
                      Text(
                        'No jobs found',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textGrey,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Try adjusting your search criteria',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textGrey,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => controller.fetchJobs(showLoading: false),
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(top: 8, bottom: 20),
                  itemCount: jobs.length,
                  itemBuilder: (context, index) {
                    final job = jobs[index];
                    final jobId = (job['id'] ?? job['_id'] ?? '').toString();
                    return JobCard(
                      key: ValueKey(jobId),
                      jobId: jobId,
                      showJobFit: controller.isCandidate,
                      isApplied: appliedJobStatus.isApplied(jobId),
                      isApplyStatusLoading: appliedJobStatus.isLoading.value,
                      title: job['title'] ?? 'Unknown Title',
                      company: job['company'] ?? 'Unknown Company',
                      location: job['location'] ?? 'Unknown Location',
                      duration: job['duration'] ?? 'Unknown Duration',
                      salary: job['salary'] ?? 'Salary not specified',
                      timePosted: job['timePosted'] ?? 'Unknown',
                      applicantCount: job['applicantCount'] as int?,
                      description: job['description'] as String?,
                      locationType: job['locationType'] as String?,
                      datePosted: job['datePosted'] as DateTime?,
                      availabilityData: job['raw'] as Map<String, dynamic>?,
                      canApply: controller.canApply,
                      logoUrl: job['logoUrl'] as String?,
                      onCompanyTap: () {
                        final slug = (job['postedBySlug'] ?? '').toString();
                        final type = (job['postedByType'] ?? '').toString();

                        if (slug.isEmpty) {
                          Get.snackbar(
                            'Unavailable',
                            'This public profile is not available.',
                            snackPosition: SnackPosition.BOTTOM,
                          );
                          return;
                        }

                        if (type == 'company') {
                          Get.to(() => PublicViewSeachScreen(slug: slug));
                          return;
                        }

                        Get.to(() => RecruiterPublicViewScreen(slug: slug));
                      },
                      onTap: () => controller.onJobTap(job),
                      onEasyApply: appliedJobStatus.isApplied(jobId)
                          ? null
                          : () {
                              final details =
                                  Get.isRegistered<JobDetailsController>()
                                  ? Get.find<JobDetailsController>()
                                  : Get.put(JobDetailsController());
                              details.checkResumeAndApply(job);
                            },
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
