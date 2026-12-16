import 'package:flutter/material.dart';

/// Tells people that a misspelled search was corrected. Takes no space when
/// [correctedQuery] is empty.
class SearchCorrectionNotice extends StatelessWidget {
  const SearchCorrectionNotice({
    super.key,
    required this.query,
    required this.correctedQuery,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 8),
  });

  final String query;
  final String correctedQuery;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (correctedQuery.isEmpty) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: padding,
        child: Text.rich(
          TextSpan(
            text: 'Showing results for ',
            children: [
              TextSpan(
                text: '“$correctedQuery”',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
              TextSpan(text: '. Nothing matched “${query.trim()}”.'),
            ],
          ),
          style: const TextStyle(
            fontSize: 14,
            height: 1.4,
            color: Color(0xFF64748B),
          ),
        ),
      ),
    );
  }
}
