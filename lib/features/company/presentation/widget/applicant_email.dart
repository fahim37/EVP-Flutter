import 'package:flutter/material.dart';

import '../../../../core/utils/launch_email.dart';

/// An applicant's email address. Tapping it starts an email to them.
class ApplicantEmail extends StatelessWidget {
  const ApplicantEmail(this.email, {super.key});

  final String email;

  @override
  Widget build(BuildContext context) {
    if (email.isEmpty) return const SizedBox.shrink();
    return InkWell(
      onTap: () => launchEmail(email),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(Icons.mail_outline, size: 16, color: Colors.grey[600]),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                email,
                style: const TextStyle(fontSize: 14, color: Color(0xFF2B7FD0)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
