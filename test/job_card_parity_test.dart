import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/utils/candidate_display.dart';
import 'package:giveandtake/core/utils/job_card_display.dart';
import 'package:giveandtake/features/job_listing/data/models/job_model.dart';
import 'package:giveandtake/features/job_listing/presentation/widgets/job_card.dart';
import 'package:giveandtake/features/job_listing/presentation/widgets/job_description_preview.dart';

void main() {
  final fixtures =
      jsonDecode(File('test/fixtures/display-contract.json').readAsStringSync())
          as Map<String, dynamic>;
  test(
    'shared candidate fixtures preserve typed names and career headlines',
    () {
      for (final row in fixtures['headlines']) {
        expect(candidateHeadline(row['value']), row['expected']);
      }
      for (final row in fixtures['names']) {
        expect(
          candidateName(row['firstName'], row['lastName']),
          row['expected'],
        );
      }
    },
  );
  test('shared count and job-label fixtures match website behavior', () {
    for (final row in fixtures['counts']) {
      expect(
        applicantCount(row['values']),
        row['expected'],
        reason: '${row['values']}',
      );
    }
    for (final row in fixtures['locations']) {
      expect(locationTypeLabel(row['value']), row['expected']);
    }
    for (final row in fixtures['employment']) {
      expect(employmentTypeLabel(row['value']), row['expected']);
    }
    expect(applicantLabel(0), '0 applicants');
    expect(applicantLabel(1), '1 applicant');
    expect(applicantLabel(null), isNull);
  });
  test(
    'invalid calendar dates are rejected and valid fallback timestamps are preserved',
    () {
      for (final row in fixtures['dates']) {
        final date = jobCardDateValue(row['values']);
        expect(date == null, row['utc'] == 'Date not provided');
        if (date != null) {
          expect(
            date.toUtc().year,
            int.parse((row['utc'] as String).split(' ').last),
          );
        }
      }
    },
  );
  test(
    'models carry counts, description, work location and dates through every representation',
    () {
      final raw = {
        '_id': 'one',
        'title': 'Product Excellence Manager',
        'description': '<p>Real description</p>',
        'counter': '1',
        'location_Type': 'onsite',
        'employement_Type': 'full-time',
        'updatedAt': '2026-10-25T12:00:00Z',
      };
      final model = JobModel.fromJson(raw);
      expect(model.counter, 1);
      expect(model.toDisplayMap()['applicantCount'], 1);
      expect(model.toDisplayMap()['description'], raw['description']);
      expect(model.toDisplayMap()['locationType'], 'onsite');
      expect(model.toJson()['location_Type'], 'onsite');
      expect(JobModel.fromJson(model.toJson()).counter, 1);
      final missing = JobModel.fromJson({
        'createdAt': 'invalid',
        'updatedAt': 'invalid',
      });
      expect(missing.cardDate, isNull);
      expect(missing.timePostedFormatted, 'Date not provided');
      expect(JobModel.fromJson(missing.toJson()).cardDate, isNull);
    },
  );
  test(
    'description parsing decodes entities, preserves blocks and excludes executable/hidden content',
    () {
      expect(
        jobDescriptionText(
          '<p>First &amp; second</p><p>Third<br>Fourth</p><script>bad()</script><style>.bad{}</style>',
        ),
        'First & second\nThird\nFourth',
      );
      expect(jobDescriptionText(null), '');
    },
  );
  for (final width in [320.0, 352.0, 412.0]) {
    for (final canApply in [true, false]) {
      testWidgets('card buttons fill the row at $width, apply=$canApply', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: JobCard(
                  title: 'Voluntary Professional',
                  company: 'The Ladder Back Down',
                  location: 'London',
                  duration: 'volunteer',
                  salary: r'$0 - $0',
                  timePosted: '',
                  canApply: canApply,
                  availabilityData: const {
                    'status': 'active',
                    'adminApprove': true,
                    'jobApprove': 'approved',
                  },
                  onTap: () {},
                  onEasyApply: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final details = tester.getRect(
          find.widgetWithText(OutlinedButton, 'View details'),
        );
        // 16 margin + 1 border + 16 padding on each side of the card.
        expect(details.left, 33);
        expect(details.height, greaterThanOrEqualTo(44));
        if (canApply) {
          final apply = tester.getRect(
            find.widgetWithText(ElevatedButton, 'Apply'),
          );
          expect(apply.right, width - 33);
          expect(apply.size, details.size);
          expect(apply.top, details.top);
        } else {
          expect(find.text('Apply'), findsNothing);
          expect(details.right, width - 33);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final width in [320.0, 390.0, 768.0]) {
      testWidgets(
        'real job card matches saved metadata at $width on $platform with large text',
        (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 1600));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          var details = 0, applications = 0, companies = 0;
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: MediaQuery(
                  data: MediaQueryData(
                    size: Size(width, 1600),
                    textScaler: const TextScaler.linear(1.5),
                  ),
                  child: SingleChildScrollView(
                    child: JobCard(
                      jobId: 'job-1',
                      title:
                          'Product Excellence Manager With A Very Long Job Title',
                      company: 'An employer with a long company name',
                      location:
                          'A very long location name in Dhaka, Bangladesh',
                      duration: 'full-time',
                      salary: 'Negotiable',
                      timePosted: '',
                      applicantCount: 1,
                      description: '<p>The actual saved description.</p>',
                      locationType: 'onsite',
                      datePosted: DateTime.utc(2026, 10, 25, 12),
                      availabilityData: const {
                        'status': 'active',
                        'adminApprove': true,
                        'jobApprove': 'approved',
                      },
                      onTap: () => details++,
                      onEasyApply: () => applications++,
                      onCompanyTap: () => companies++,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('1 applicant'), findsOneWidget);
          expect(find.text('Onsite'), findsOneWidget);
          expect(find.text('Remote'), findsNothing);
          expect(find.text('Full-Time'), findsOneWidget);
          expect(find.text('25 October 2026'), findsOneWidget);
          expect(find.text('The actual saved description.'), findsOneWidget);
          expect(find.text('See more'), findsNothing);
          await tester.tap(find.text('View details'));
          await tester.pump();
          await tester.tap(find.text('Apply'));
          await tester.pump();
          await tester.tap(find.text('An employer with a long company name'));
          await tester.pump();
          expect([details, applications, companies], [1, 1, 1]);
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets(
      'description expands and collapses only when four lines overflow on $platform',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(
              body: SingleChildScrollView(
                child: JobDescriptionPreview(
                  description:
                      '<p>${List.filled(120, 'Actual saved text').join(' ')}</p>',
                ),
              ),
            ),
          ),
        );
        expect(find.text('See more'), findsOneWidget);
        await tester.tap(find.text('See more'));
        await tester.pump();
        expect(find.text('See less'), findsOneWidget);
        await tester.ensureVisible(find.text('See less'));
        await tester.tap(find.text('See less'));
        await tester.pump();
        expect(find.text('See more'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
