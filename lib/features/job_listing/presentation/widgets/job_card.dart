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
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Logo, Title, Apply
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: logoUrl != null && logoUrl!.isNotEmpty
                    ? Image.network(
                        logoUrl!,
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.business,
                              size: 40,
                              color: Colors.grey,
                            ),
                      )
                    : const Icon(Icons.business, size: 40, color: Colors.grey),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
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
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (canApply) ...[
                    OutlinedButton(
                      onPressed:
                          isApplied ||
                              isApplyStatusLoading ||
                              !availability.canApply
                          ? null
                          : onEasyApply,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: isApplied
                            ? Colors.green
                            : Colors.black,
                        disabledForegroundColor: isApplied
                            ? Colors.green.shade700
                            : Colors.black54,
                        backgroundColor: isApplied
                            ? Colors.green.shade50
                            : Colors.transparent,
                        side: BorderSide(
                          color: isApplied ? Colors.green : Colors.grey,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 0,
                        ),
                        minimumSize: const Size(0, 32),
                      ),
                      child: Text(
                        isApplied
                            ? "Applied"
                            : !availability.canApply
                            ? availability.closedButtonLabel
                            : isApplyStatusLoading
                            ? "Checking..."
                            : "Apply",
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                  GestureDetector(
                    onTap: onTap,
                    child: const Text(
                      "View details",
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Description
          Text(
            "We are looking for a knowledgeable and patient $title to join our academic team.", // Dynamic description
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black87,
              height: 1.4,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
          GestureDetector(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: const Text(
                "See more",
                style: TextStyle(
                  color: AppColors.primaryBlue,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),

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
              _buildChip(null, "Remote"), // Mock data for now
              _buildChip(null, duration), // Full-Time
              _buildChip(Icons.people_outline, "0 applicants"), // Mock
            ],
          ),

          const SizedBox(height: 16),

          // Footer Date
          Text(
            timePosted.contains("ago") ? timePosted : "Posted on $timePosted",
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
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.black87),
          ),
        ],
      ),
    );
  }
}
