import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/theme/app_colors.dart';
import 'package:giveandtake/features/job_listing/presentation/controller/job_application_controller.dart';
import 'package:giveandtake/features/job_listing/presentation/widgets/custom_question_field.dart';
import 'package:giveandtake/features/job_listing/presentation/widgets/resume_upload_section.dart';
import 'package:giveandtake/features/job_listing/presentation/widgets/user_profile_header.dart';
import '../widgets/job_availability_builder.dart';

class JobApplicationScreen extends StatelessWidget {
  final Map<String, dynamic> jobData;

  const JobApplicationScreen({super.key, required this.jobData});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(
      JobApplicationController(
        getUserProfileUseCase: Get.find(),
        submitJobApplicationUseCase: Get.find(),
        getJobDetailsUseCase: Get.find(),
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.initializeJob(jobData);
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Job Application',
          style: TextStyle(
            color: AppColors.textBlack,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      // Tapping empty space or scrolling the form dismisses the keyboard.
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(() {
                final data = controller.jobData.value;
                final loadError = controller.jobLoadError.value;
                final loading = controller.isLoadingJob.value;
                return JobAvailabilityBuilder(
                  job: data,
                  builder: (context, availability) {
                    final message = loadError ?? availability.message;
                    if (message == null) return const SizedBox.shrink();
                    return Container(
                      width: double.infinity,
                      color: Colors.amber.shade50,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Text(message),
                          if (loadError != null)
                            TextButton(
                              onPressed: loading
                                  ? null
                                  : () => controller.fetchJobDetails(
                                      (jobData['_id'] ?? jobData['id'] ?? '')
                                          .toString(),
                                    ),
                              child: const Text('Try again'),
                            ),
                        ],
                      ),
                    );
                  },
                );
              }),
              // User Profile Header
              Obx(
                () => UserProfileHeader(
                  userProfile: controller.userProfile.value,
                  isLoading: controller.isLoadingProfile.value,
                ),
              ),

              const SizedBox(height: 16),

              // Custom Questions Section
              Obx(() {
                if (controller.customQuestions.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Custom Questions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textBlack,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ...controller.customQuestions.map((q) {
                      final id = q['_id'] ?? q['id'] ?? q['question'] ?? '';
                      final questionText = q['question'] ?? 'Question';
                      final textCtrl =
                          controller.answerControllers[id.toString()];

                      if (textCtrl == null) return const SizedBox.shrink();

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16.0),
                        child: CustomQuestionField(
                          label: '$questionText *',
                          hintText: '',
                          controller: textCtrl,
                        ),
                      );
                    }).toList(),
                    const Divider(),
                    const SizedBox(height: 16),
                  ],
                );
              }),
              const SizedBox(height: 16),

              Obx(() {
                if (!controller.shouldAskVisa) {
                  return const SizedBox.shrink();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.isVisaRequired
                          ? 'Have you got a valid visa for this location? *'
                          : 'Have you got a valid visa for this location?',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textBlack,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Radio<String>(
                              value: 'Yes',
                              groupValue: controller.visaOption.value,
                              onChanged: (value) =>
                                  controller.visaOption.value = value ?? '',
                              visualDensity: VisualDensity.compact,
                            ),
                            const Text('Yes', style: TextStyle(fontSize: 16)),
                          ],
                        ),
                        const SizedBox(width: 24),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Radio<String>(
                              value: 'No',
                              groupValue: controller.visaOption.value,
                              onChanged: (value) =>
                                  controller.visaOption.value = value ?? '',
                              visualDensity: VisualDensity.compact,
                            ),
                            const Text('No', style: TextStyle(fontSize: 16)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              }),

              // Resume Upload Section Title
              Obx(() {
                final isRequired = controller.isResumeRequired;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isRequired ? 'Resume (Required) *' : 'Resume',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textBlack,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Divider(),
                    const SizedBox(height: 16),
                  ],
                );
              }),

              // Resume Upload Section
              Obx(
                () => ResumeUploadSection(
                  selectedResume: controller.selectedResume.value,
                  // The profile id from /get-resume is not an uploaded resume file,
                  // so no "existing resume on file" banner is shown here.
                  onUpload: controller.pickResume,
                  onRemove: controller.removeResume,
                  onDownload: controller.downloadFile,
                  isLoading: controller.isPickingResume.value,
                  showTitle: false, // We handle the title above
                ),
              ),
              const SizedBox(height: 16),

              // Agreement Checkbox
              Obx(
                () => CheckboxListTile(
                  title: const Text(
                    'I agree with my video pitch being shared with the recruiter *',
                    style: TextStyle(fontSize: 14),
                  ),
                  value: controller.agreeToShareCV.value,
                  onChanged: (value) {
                    controller.agreeToShareCV.value = value ?? false;
                  },
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              Obx(() {
                // Read observables here so GetX tracks them outside the child builder.
                final data = controller.jobData.value;
                final submitting = controller.isSubmittingApplication.value;
                final verified = controller.hasVerifiedJob.value;
                final loadingJob = controller.isLoadingJob.value;
                return JobAvailabilityBuilder(
                  job: data,
                  builder: (context, availability) => SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          submitting ||
                              loadingJob ||
                              !verified ||
                              !availability.canApply
                          ? null
                          : () {
                              final jobId =
                                  jobData['_id']?.toString() ??
                                  jobData['id']?.toString() ??
                                  '';
                              final resumeId = jobData['resumeId']?.toString();
                              controller.submitApplication(
                                jobId,
                                resumeId: resumeId,
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        backgroundColor: AppColors.primaryBlue,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: submitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                              loadingJob
                                  ? 'Checking job...'
                                  : !availability.canApply
                                  ? availability.closedButtonLabel
                                  : !verified
                                  ? 'Unable to check availability'
                                  : 'Submit Application',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color:
                                    loadingJob ||
                                        !verified ||
                                        !availability.canApply
                                    ? Colors.black54
                                    : Colors.white,
                              ),
                            ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJobInfoSection() {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            jobData['jobTitle'] ?? 'Job Title',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            jobData['companyName'] ?? 'Company Name',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.location_on, size: 16, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                jobData['location'] ?? 'Location',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
