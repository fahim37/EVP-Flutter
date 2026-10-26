import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/common/widgets/profile_education_entry.dart';

void main() {
  for (final width in [320.0, 768.0]) {
    testWidgets(
      'education puts institution above qualification and dates at $width',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: ProfileEducationEntry(
                  institution: 'British Computer Institute',
                  qualification: 'High School Diploma',
                  fieldOfStudy: 'PC Maintenance, Builds & Networking',
                  dates: 'Jan 1998 - Dec 1998',
                ),
              ),
            ),
          ),
        );
        final name = find.text('British Computer Institute');
        final details = find.text(
          'High School Diploma, PC Maintenance, Builds & Networking',
        );
        final dates = find.text('Jan 1998 - Dec 1998');
        expect(
          tester.getTopLeft(name).dy,
          lessThan(tester.getTopLeft(details).dy),
        );
        expect(
          tester.getBottomLeft(details).dy,
          lessThan(tester.getTopLeft(dates).dy),
        );
        expect(
          tester.getTopLeft(name).dx,
          greaterThan(tester.getTopLeft(find.byIcon(Icons.school_outlined)).dx),
        );
        expect(tester.widget<Text>(name).style?.fontWeight, FontWeight.w600);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'long names wrap, incomplete legacy education remains visible, and empty details are omitted',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final name = 'VeryLongInstitutionNameWithoutSpaces' * 4;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ProfileEducationEntry(
                  institution: name,
                  dates: 'Sep 2024 - Present',
                ),
                const ProfileEducationEntry(dates: 'N/A', showDivider: false),
              ],
            ),
          ),
        ),
      );
      expect(find.text(name), findsOneWidget);
      expect(find.text('Institution not provided'), findsOneWidget);
      expect(find.text('Sep 2024 - Present'), findsOneWidget);
      expect(find.text(','), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
