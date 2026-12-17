import '../../../../core/utils/job_card_display.dart';
import 'job_description_preview.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import 'job_fit_panel.dart';
import 'job_availability_builder.dart';
import '../../domain/job_availability.dart';

class JobCard extends StatelessWidget {
  final String jobId;
  final String title;
  final String company;
  final String location;
  final String duration;
  final String salary;
  final String timePosted;
  final int? applicantCount;
  final String? description;
  final String? locationType;
  final DateTime? datePosted;
  final String? logoUrl;
  final VoidCallback? onTap;
  final VoidCallback? onEasyApply;
  final VoidCallback? onCompanyTap;

  /// Apply is candidate-only — recruiters/companies pass false to hide it.
  final bool canApply;
  final bool isApplied;
  final bool isApplyStatusLoading;
  final bool showJobFit;
  final Map<String, dynamic>? availabilityData;

  const JobCard({
    super.key,
    this.jobId = '',
    required this.title,
    required this.company,
    required this.location,
    required this.duration,
    required this.salary,
    required this.timePosted,
    this.applicantCount,
    this.description,
    this.locationType,
    this.datePosted,
    this.logoUrl,
    this.onTap,
    this.onEasyApply,
    this.onCompanyTap,
    this.canApply = true,
    this.isApplied = false,
    this.isApplyStatusLoading = false,
    this.showJobFit = false,
    this.availabilityData,
  });

  @override
  Widget build(BuildContext context) {
    return JobAvailabilityBuilder(
      job: availabilityData ?? const {},
      builder: _buildCard,
    );
  }

  Widget _buildCard(BuildContext context, JobAvailability availability) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(context, availability),
          const SizedBox(height: 16),

          JobDescriptionPreview(description: description),

          const SizedBox(height: 16),

          if (showJobFit && jobId.isNotEmpty) ...[
            JobFitPanel(key: ValueKey(jobId), jobId: jobId),
            const SizedBox(height: 16),
          ],

          // Chips / Tags
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildChip(Icons.location_on_outlined, location),
              _buildChip(null, salary),
              _buildChip(null, locationTypeLabel(locationType)),
              _buildChip(null, employmentTypeLabel(duration)),
              if (applicantCount != null)
                _buildChip(
                  Icons.people_outline,
                  applicantLabel(applicantCount)!,
                ),
            ],
          ),

          const SizedBox(height: 16),

          // Footer Date
          Text(
            jobCardDate(
              datePosted ??
                  jobCardDateValue([
                    availabilityData?["updatedAt"],
                    availabilityData?["publishDate"],
                    availabilityData?["createdAt"],
                  ]),
            ),
            style: const TextStyle(
              color: Colors.green,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _header(BuildContext context, JobAvailability availability) {
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: logoUrl != null && logoUrl!.isNotEmpty
          ? Image.network(
              logoUrl!,
              width: 40,
              height: 40,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.business, size: 40, color: Colors.grey),
            )
          : const Icon(Icons.business, size: 40, color: Colors.grey),
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: onCompanyTap,
          child: Text(
            company,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.primaryBlue,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
    final applyLabel = isApplied
        ? 'Applied'
        : !availability.canApply
        ? availability.closedButtonLabel
        : isApplyStatusLoading
        ? 'Checking...'
        : 'Apply';
    final onApply = isApplied || isApplyStatusLoading || !availability.canApply
        ? null
        : onEasyApply;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Phones: two equal buttons under the title, easy to tap.
        if (constraints.maxWidth < 480) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  image,
                  const SizedBox(width: 12),
                  Expanded(child: info),
                ],
              ),
              const SizedBox(height: 14),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _detailsButton()),
                    if (canApply) ...[
                      const SizedBox(width: 10),
                      Expanded(child: _phoneApplyButton(applyLabel, onApply)),
                    ],
                  ],
                ),
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            image,
            const SizedBox(width: 12),
            Expanded(child: info),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (canApply)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: _wideApplyButton(applyLabel, onApply),
                  ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: GestureDetector(
                    onTap: onTap,
                    child: const Text(
                      'View details',
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  static final _phoneButtonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(8),
  );
  static const _phoneButtonPadding = EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 8,
  );
  static const _phoneButtonText = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
  );

  Widget _detailsButton() => OutlinedButton(
    onPressed: onTap,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.primaryBlue,
      side: const BorderSide(color: AppColors.primaryBlue),
      shape: _phoneButtonShape,
      padding: _phoneButtonPadding,
      minimumSize: const Size(0, 44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: const Text(
      'View details',
      textAlign: TextAlign.center,
      style: _phoneButtonText,
    ),
  );

  Widget _phoneApplyButton(String label, VoidCallback? onPressed) =>
      ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.primaryBlue,
          foregroundColor: Colors.white,
          disabledBackgroundColor: isApplied
              ? Colors.green.shade50
              : Colors.grey.shade200,
          disabledForegroundColor: isApplied
              ? Colors.green.shade700
              : Colors.black54,
          side: isApplied ? const BorderSide(color: Colors.green) : null,
          shape: _phoneButtonShape,
          padding: _phoneButtonPadding,
          minimumSize: const Size(0, 44),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: _phoneButtonText,
        ),
      );

  Widget _wideApplyButton(String label, VoidCallback? onPressed) =>
      OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.black,
          disabledForegroundColor: isApplied
              ? Colors.green.shade700
              : Colors.black54,
          backgroundColor: isApplied
              ? Colors.green.shade50
              : Colors.transparent,
          side: BorderSide(color: isApplied ? Colors.green : Colors.grey),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          minimumSize: const Size(0, 32),
        ),
        child: Text(label, style: const TextStyle(fontSize: 12)),
      );

  Widget _buildChip(IconData? icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF0FC), // Light purple/blue bg
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: Colors.black54),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }
}
