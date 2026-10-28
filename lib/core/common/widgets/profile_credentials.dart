import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../utils/profile_credentials.dart';
import '../../utils/profile_history.dart';

/// Used by personal and public profiles on both mobile platforms.
class ProfileCredentials extends StatelessWidget {
  const ProfileCredentials({
    super.key,
    this.certifications = const [],
    this.languages = const [],
    this.awards = const [],
    this.skills,
  });

  /// The existing skills section is placed between certifications and languages.
  final Widget? skills;
  final List<String> certifications;
  final List<String> languages;
  final List<Map<String, dynamic>> awards;

  @override
  Widget build(BuildContext context) {
    final savedAwards = sortHistoryEntries(
      awards
          .where(
            (award) => [
              'title',
              'programeName',
              'programName',
              'description',
            ].any((key) => (award[key] ?? '').toString().trim().isNotEmpty),
          )
          .toList(),
      HistoryKind.award,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final section in {
          'Certifications': credentialNames(certifications),
          'Languages': credentialNames(languages),
        }.entries) ...[
          if (section.key == 'Languages' && skills != null) skills!,
          if (section.value.isNotEmpty)
            _section(
              section.key,
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: section.value
                    .map(
                      (text) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          text,
                          style: const TextStyle(color: Color(0xFF1E3A8A)),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
        if (savedAwards.isNotEmpty)
          _section(
            'Awards & Honours',
            Column(
              children: savedAwards.map((award) {
                final date = parseHistoryDate(award['programeDate']);
                final program =
                    award['programeName'] ?? award['programName'] ?? '';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.emoji_events_outlined,
                        color: Color(0xFF2B7FD0),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((award['title'] ?? '').toString().isNotEmpty)
                              Text(
                                award['title'].toString(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (program.toString().isNotEmpty)
                              Text(program.toString()),
                            if (date != null)
                              Text(
                                DateFormat('MMM yyyy').format(date),
                                style: const TextStyle(color: Colors.grey),
                              ),
                            if ((award['description'] ?? '')
                                .toString()
                                .isNotEmpty)
                              Text(award['description'].toString()),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  Widget _section(String title, Widget child) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        child,
        const Divider(height: 24),
      ],
    ),
  );
}
