import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/utils/profile_history.dart';
import 'package:giveandtake/features/company/data/model/candidate_resume_response_model.dart'
    as candidate;
import 'package:giveandtake/features/public_view/models/get_resume_public_view_response_model.dart'
    as public;

void main() {
  final fixtures =
      jsonDecode(File('test/fixtures/profile-history.json').readAsStringSync())
          as Map<String, dynamic>;
  for (final kind in HistoryKind.values) {
    test(
      '${kind.name}: current entries, fallback dates, ties and missing dates match web/API',
      () {
        final fixture = fixtures[kind.name] as Map<String, dynamic>;
        final items = fixture['items'] as List;
        final before = jsonEncode(items);
        final result = sortHistoryEntries(items, kind);
        expect(result.map((row) => row['id']).toList(), fixture['expected']);
        expect(jsonEncode(items), before);
        for (final row in result) {
          expect(items.any((original) => identical(original, row)), isTrue);
        }
      },
    );
  }

  test(
    'date parsing accepts saved and form formats and rejects impossible dates',
    () {
      for (final value in [
        '',
        null,
        '13/2025',
        '2025-02-29',
        '2026-02-30',
        'bad',
      ]) {
        expect(parseHistoryDate(value), isNull, reason: '$value');
      }
      expect(parseHistoryDate('02/2024'), DateTime.utc(2024, 2));
      expect(parseHistoryDate(2024), DateTime.utc(2024));
      expect(
        parseHistoryDate('2026-10-01T01:00:00+01:00'),
        DateTime.utc(2026, 10),
      );
    },
  );

  test(
    'candidate and public response models expose the same order and retain IDs',
    () {
      List<Map<String, dynamic>> rows(String kind) =>
          (fixtures[kind]['items'] as List)
              .map(
                (row) => <String, dynamic>{
                  ...row as Map<String, dynamic>,
                  '_id': row['id'],
                },
              )
              .toList();
      final data = {
        'experiences': rows('experience'),
        'education': rows('education'),
        'awardsAndHonors': rows('award'),
      };
      final before = jsonEncode(data);
      final private = candidate.CandidateResumeResponseModel.fromJson(data);
      final visible = public.GetResumePublicViewResponseModel.fromJson(data);
      expect(
        private.experiences.map((row) => row.id).toList(),
        fixtures['experience']['expected'],
      );
      expect(
        visible.experiences.map((row) => row.id).toList(),
        fixtures['experience']['expected'],
      );
      expect(
        private.education.map((row) => row.id).toList(),
        fixtures['education']['expected'],
      );
      expect(
        visible.education.map((row) => row.id).toList(),
        fixtures['education']['expected'],
      );
      expect(
        private.awardsAndHonors.map((row) => row.id).toList(),
        fixtures['award']['expected'],
      );
      expect(
        visible.awardsAndHonors.map((row) => row.id).toList(),
        fixtures['award']['expected'],
      );
      expect(private.experiences.first.startDate, DateTime.utc(2025));
      expect(private.experiences[2].endDate, isNull);
      expect(visible.experiences[2].endDate, isNull);
      expect(jsonEncode(data), before);
    },
  );
}
