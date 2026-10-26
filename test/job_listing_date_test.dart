import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/features/job_listing/data/models/job_model.dart';
import 'package:giveandtake/core/utils/job_card_display.dart';

void main() {
  final original = DateTime.utc(2026, 8, 26, 20, 46, 52);
  final renewed = DateTime.utc(2026, 10, 9, 17, 58, 6);
  Map<String, dynamic> job() => {
    '_id': '6a8f50bc51c4524629bd7d4b',
    'title': 'Technology & Information Security Analyst',
    'publishDate': original.toIso8601String(),
    'createdAt': original.toIso8601String(),
    'updatedAt': renewed.toIso8601String(),
  };

  test(
    'renewed listings use the website update date and preserve publication',
    () {
      final model = JobModel.fromJson(job());
      final display = model.toDisplayMap();
      expect(display['datePosted'], renewed);
      expect(model.publishDate, original);
      expect(model.createdAt, original);
      expect(display['raw']['updatedAt'], renewed.toIso8601String());
      expect(display['raw']['publishDate'], original.toIso8601String());
    },
  );

  test('absolute dates in both list representations use the latest update', () {
    final latest = DateTime.now().subtract(const Duration(days: 4, hours: 1));
    final model = JobModel.fromJson({
      ...job(),
      'updatedAt': latest.toIso8601String(),
    });
    expect(model.timePostedFormatted, jobCardDate(latest));
    expect(model.toDisplayMap()['timePosted'], jobCardDate(latest));
  });

  test(
    'missing or invalid update dates fall back to publication, then creation',
    () {
      for (final update in [null, '', 'invalid']) {
        final model = JobModel.fromJson({...job(), 'updatedAt': update});
        expect(model.toDisplayMap()['datePosted'], original);
      }
      final model = JobModel.fromJson({
        ...job(),
        'updatedAt': null,
        'publishDate': null,
      });
      expect(model.toDisplayMap()['datePosted'], original);
    },
  );
}
