import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:giveandtake/features/company/presentation/screen/applicant_lists_screen.dart';

/// Opens the applicants whose profiles best match the job.
class TopMatchesButton extends StatelessWidget {
  final String jobId;
  final int applicantCount;

  const TopMatchesButton({
    super.key,
    required this.jobId,
    required this.applicantCount,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: applicantCount > 0
          ? () => Get.to(
              () => CompanyApplicantsListScreen(
                jobId: jobId,
                showTopMatches: true,
              ),
            )
          : null,
      icon: const Icon(Icons.auto_awesome, size: 18),
      label: const Text('Top 50 matches'),
      style: OutlinedButton.styleFrom(foregroundColor: Colors.blue.shade700),
    );
  }
}
