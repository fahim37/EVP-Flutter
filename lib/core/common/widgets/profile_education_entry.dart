import 'package:flutter/material.dart';

/// Shared education hierarchy for personal and employer/public profile views.
class ProfileEducationEntry extends StatelessWidget {
  const ProfileEducationEntry({
    super.key,
    this.institution,
    this.qualification,
    this.fieldOfStudy,
    required this.dates,
    this.showDivider = true,
  });

  final String? institution;
  final String? qualification;
  final String? fieldOfStudy;
  final String dates;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final details = [qualification, fieldOfStudy]
        .whereType<String>()
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(', ');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        border: showDivider
            ? const Border(bottom: BorderSide(color: Color(0xFFE5E7EB)))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Icon(
              Icons.school_outlined,
              color: Color(0xFF6B7280),
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  institution?.trim().isNotEmpty == true
                      ? institution!.trim()
                      : 'Institution not provided',
                  style: const TextStyle(
                    fontSize: 17,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF111827),
                  ),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    details,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.35,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ],
                if (dates.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    dates,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
