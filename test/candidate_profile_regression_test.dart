import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/common/widgets/profile_search_dropdown.dart';
import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:giveandtake/features/elevator/presentation/widgets/skills_section.dart';

String? validate({
  bool creating = false,
  List<String> skills = const ['Dart'],
  List<Map<String, dynamic>> education = const [],
}) => FormValidation.candidate(
  creating: creating,
  firstName: 'Alex',
  lastName: 'Candidate',
  emailAddress: 'alex@example.com',
  country: 'Bangladesh',
  city: 'Dhaka',
  aboutUs: 'About me',
  socialUrls: [],
  skills: skills,
  languages: [],
  certifications: [],
  experiences: [],
  education: education,
  awards: [],
);

void main() {
  test(
    'candidate URL rules agree for all platforms, limits and deceptive domains',
    () {
      for (final entry in {
        'LinkedIn': 'linkedin.com',
        'Twitter': 'x.com',
        'Facebook': 'facebook.com',
        'TikTok': 'tiktok.com',
        'Instagram': 'instagram.com',
        'Upwork': 'upwork.com',
        'Fiverr': 'fiverr.com',
        'Portfolio': 'example.com',
      }.entries) {
        final prefix = 'https://${entry.value}/';
        final url = prefix + 'a' * (160 - prefix.length);
        expect(FormValidation.candidateSocialUrl(url, entry.key), isNull);
        expect(
          FormValidation.candidateSocialUrl('${url}a', entry.key),
          isNotNull,
        );
        expect(FormValidation.candidateSocialUrl('', entry.key), isNull);
      }
      expect(
        FormValidation.candidateSocialUrl(
          'https://uk.linkedin.com/in/person',
          'LinkedIn',
        ),
        isNull,
      );
      expect(
        FormValidation.candidateSocialUrl(
          'https://twitter.com/person',
          'Twitter',
        ),
        isNull,
      );
      for (final url in [
        'https://linkedin.com.evil.test',
        'https://evil.test/linkedin.com',
        'https://user:pass@linkedin.com',
        'ftp://linkedin.com',
        'javascript:alert(1)',
        'linkedin.com/person',
      ]) {
        expect(
          FormValidation.candidateSocialUrl(url, 'LinkedIn'),
          isNotNull,
          reason: url,
        );
      }
      expect(
        FormValidation.candidateSocialUrl(
          'https://linkedin.com/person',
          'TikTok',
        ),
        isNotNull,
      );
    },
  );

  test(
    'both profile modes require a skill and institution for retained education',
    () {
      for (final creating in [false, true]) {
        expect(
          validate(creating: creating, skills: []),
          'At least one skill is required',
        );
        expect(validate(creating: creating, skills: [' ']), isNotNull);
        expect(
          validate(
            creating: creating,
            education: [
              {'degree': 'Bachelors'},
            ],
          ),
          'Institution name is required',
        );
        expect(
          validate(
            creating: creating,
            education: [
              {},
              {'institution': 'Independent school'},
            ],
          ),
          isNull,
        );
      }
    },
  );

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('typed institution survives blur and rebuild on $platform', (
      tester,
    ) async {
      String? institution;
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: platform),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return Column(
                  children: [
                    SearchableDropdown(
                      hint: 'Institution Name',
                      items: const ['Catalogue School'],
                      value: institution,
                      allowCustom: true,
                      maxLength: 150,
                      onChanged: (value) => setState(() => institution = value),
                    ),
                    TextButton(
                      onPressed: () => FocusScope.of(context).unfocus(),
                      child: const Text('Elsewhere'),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'My Independent School');
      await tester.tap(find.text('Elsewhere'));
      await tester.pumpAndSettle();
      rebuild(() {});
      await tester.pump();
      expect(institution, 'My Independent School');
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        institution,
      );
      await tester.enterText(find.byType(TextField), 'a' * 151);
      expect(institution!.length, 150);
    });

    testWidgets(
      'city search tap and keyboard selection persist across rebuilds on $platform',
      (tester) async {
        String? city = 'Lagos';
        late StateSetter rebuild;
        var cities = ['Lagos', 'Abuja'];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return SearchableDropdown(
                    hint: 'City',
                    items: cities,
                    value: city,
                    onChanged: (value) => setState(() => city = value),
                  );
                },
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), 'Ab');
        await tester.pump();
        await tester.tap(find.text('Abuja'));
        await tester.pumpAndSettle();
        expect(city, 'Abuja');
        rebuild(() => cities = ['Lagos', 'Abuja', 'Ibadan']);
        await tester.pump();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'Abuja',
        );
        await tester.enterText(find.byType(TextField), 'lagos');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(city, 'Lagos');
        rebuild(() => city = 'Abuja');
        await tester.pump();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          'Abuja',
        );
        await tester.enterText(find.byType(TextField), 'Unknown');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(city, 'Abuja');
        expect(find.text('Please select city from the list.'), findsOneWidget);
      },
    );

    testWidgets(
      'skills typed before catalogue load can be tapped, submitted and removed on $platform',
      (tester) async {
        final pending = Completer<List<String>>();
        final selected = ['Saved legacy skill'];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => CandidateSkillsPicker(
                  loadSkills: () => pending.future,
                  selectedSkills: selected.toList(),
                  onAdd: (skill) => setState(() {
                    if (!selected.contains(skill)) selected.add(skill);
                  }),
                  onRemove: (skill) => setState(() => selected.remove(skill)),
                ),
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextField), 'Re');
        await tester.pump();
        pending.complete(['React', 'Dart']);
        await tester.pumpAndSettle();
        await tester.tap(find.text('React'));
        await tester.pumpAndSettle();
        expect(selected, ['Saved legacy skill', 'React']);
        await tester.enterText(find.byType(TextField), 'dart');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(selected.last, 'Dart');
        await tester.enterText(find.byType(TextField), 'Unknown skill');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(selected.length, 3);
        expect(
          find.text('Please select a skill from the list.'),
          findsOneWidget,
        );
        final chip = find.widgetWithText(Chip, 'Dart');
        await tester.tap(
          find.descendant(of: chip, matching: find.byIcon(Icons.close)),
        );
        await tester.pump();
        expect(selected, ['Saved legacy skill', 'React']);
      },
    );

    testWidgets('skill catalogue failures offer a working retry on $platform', (
      tester,
    ) async {
      var attempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: platform),
          home: Scaffold(
            body: CandidateSkillsPicker(
              loadSkills: () async {
                if (attempts++ == 0) throw Exception('Offline');
                return ['React'];
              },
              selectedSkills: const [],
              onAdd: (_) {},
              onRemove: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Skills could not be loaded. Please try again.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry loading skills'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Re');
      await tester.pump();
      expect(find.text('React'), findsOneWidget);
      expect(attempts, 2);
    });
  }
}
