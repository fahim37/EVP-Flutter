import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:giveandtake/features/auth/presentation/widgets/otp_code_field.dart';
import 'package:giveandtake/features/company/presentation/widget/custom_text_field.dart';
import 'package:giveandtake/features/recruiter_account/presentation/widgets/vacancy_input_formatter.dart';

String words(int count) => List.filled(count, 'word').join(' ');

String? candidate({
  bool creating = true,
  String firstName = 'Alex',
  String email = 'alex@example.com',
  String about = 'About me',
  List<String> skills = const ['Dart'],
  List<String> urls = const [],
  List<Map<String, dynamic>> experiences = const [],
  List<Map<String, dynamic>> education = const [],
}) => FormValidation.candidate(
  creating: creating,
  firstName: firstName,
  lastName: 'Smith',
  emailAddress: email,
  country: 'United Kingdom',
  city: 'London',
  aboutUs: about,
  socialUrls: urls,
  skills: skills,
  languages: const [],
  certifications: const [],
  experiences: experiences,
  education: education,
  awards: const [],
);

void main() {
  for (final item in <String, int>{'Subject': 50, 'Message': 500}.entries) {
    final validate = item.key == 'Subject'
        ? FormValidation.contactSubject
        : FormValidation.contactMessage;
    final formatter = CharacterLimitFormatter(item.value);
    test(
      '${item.key} character boundaries include single words and whitespace',
      () {
        expect(validate('A' * item.value), isNull);
        for (final value in ['A' * (item.value + 1), 'word ' * item.value]) {
          expect(validate(value), isNotNull);
        }
        for (final value in [null, '', 'ab']) {
          expect(validate(value), isNotNull);
        }
        final limit = TextEditingValue(text: 'A' * item.value);
        final overflow = TextEditingValue(
          text: 'A' * (item.value + 1),
          composing: const TextRange(start: 0, end: 4),
        );
        expect(formatter.formatEditUpdate(limit, overflow), limit);
        expect(
          formatter.formatEditUpdate(TextEditingValue.empty, overflow),
          TextEditingValue.empty,
        );
        final repair = TextEditingValue(text: 'A' * (item.value + 5));
        expect(
          formatter.formatEditUpdate(
            TextEditingValue(text: 'A' * (item.value + 10)),
            repair,
          ),
          repair,
        );
        final replacement = TextEditingValue(text: 'B' * item.value);
        expect(formatter.formatEditUpdate(limit, replacement), replacement);
      },
    );
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets(
        '${item.key} typing, paste and programmatic validation on $platform',
        (tester) async {
          final controller = TextEditingController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: TextFormField(
                  controller: controller,
                  inputFormatters: [formatter],
                  validator: validate,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                ),
              ),
            ),
          );
          await tester.enterText(find.byType(TextFormField), 'A' * item.value);
          expect(controller.text.length, item.value);
          await tester.enterText(
            find.byType(TextFormField),
            'A' * (item.value + 1),
          );
          expect(controller.text.length, item.value);
          controller.text = 'A' * (item.value + 1);
          await tester.pump();
          expect(validate(controller.text), isNotNull);
        },
      );
    }
  }

  group('URL fields', () {
    test('accept empty optional fields and absolute URLs used by web zod', () {
      for (final value in [
        '',
        'https://example.com/profile?name=Alex#about',
        'http://localhost:3000',
        'https://sub.example.com/a%20b',
        'ftp://example.com/file',
        'mailto:alex@example.com',
      ]) {
        expect(FormValidation.url(value), isNull, reason: value);
      }
    });

    test('reject prose, bare domains, missing hosts and malformed ports', () {
      for (final value in [
        'hello world',
        '   ',
        'example.com',
        'www.example.com',
        '/profile',
        'https://',
        'https://example.com:abc',
        'https://example.com:70000',
        'https://example.com invalid',
      ]) {
        expect(FormValidation.url(value), isNotNull, reason: value);
      }
    });

    test('generic URL helpers accept their caller-specified limits', () {
      const base = 'https://example.com/';
      for (final max in [200, 2048]) {
        final value = base + 'a' * (max - base.length);
        expect(FormValidation.url(value, maxLength: max), isNull);
        expect(FormValidation.url('${value}a', maxLength: max), isNotNull);
      }
    });
  });

  group('About fields', () {
    test('uses a 1400-character limit, including a single long word', () {
      expect(FormValidation.about('A' * 1400), isNull);
      expect(FormValidation.about('A' * 1401), isNotNull);
      expect(FormValidation.about('word ' * 281), isNotNull);
      expect(FormValidation.about('   '), isNotNull);
      expect(FormValidation.about('one'), isNull);
    });
    test(
      'IME, paste, replacement, deletion and legacy repair preserve text',
      () {
        final formatter = AboutCharacterLimitFormatter();
        final limit = TextEditingValue(text: 'A' * 1400);
        expect(
          formatter.formatEditUpdate(
            limit,
            TextEditingValue(
              text: 'A' * 1401,
              composing: const TextRange(start: 0, end: 4),
            ),
          ),
          limit,
        );
        final replacement = TextEditingValue(text: 'B' * 1400);
        expect(formatter.formatEditUpdate(limit, replacement), replacement);
        final legacy = TextEditingValue(text: 'A' * 1600);
        final repair = TextEditingValue(text: 'A' * 1500);
        expect(formatter.formatEditUpdate(legacy, repair), repair);
        expect(FormValidation.about(repair.text), isNotNull);
      },
    );
  });

  test('registration names use role-specific web character sets', () {
    expect(FormValidation.registrationName("Anne-Marie O'Brien"), isNull);
    expect(FormValidation.registrationName('Alex1'), isNotNull);
    expect(
      FormValidation.registrationName('Acme 42 & Co.', company: true),
      isNull,
    );
    expect(
      FormValidation.registrationName('', company: true, surname: true),
      isNull,
    );
    expect(FormValidation.registrationName('', surname: true), isNotNull);
    expect(FormValidation.registrationName('Acme@', company: true), isNotNull);
    final formatter = FormValidation.registrationNameFormatter(company: false);
    expect(
      formatter
          .formatEditUpdate(
            TextEditingValue.empty,
            const TextEditingValue(text: 'Alex12!'),
          )
          .text,
      'Alex',
    );
  });

  test(
    'candidate required fields and list/character limits match create schema',
    () {
      expect(
        candidate(),
        isNull,
      ); // Education and work experience are optional.
      expect(candidate(skills: []), 'At least one skill is required');
      expect(candidate(firstName: 'a' * 20), isNull);
      expect(candidate(firstName: 'a' * 21), isNotNull);
      expect(candidate(email: 'invalid'), 'Invalid email address');
      expect(
        candidate(skills: List.generate(31, (i) => 'Skill $i')),
        isNotNull,
      );
      expect(candidate(about: 'A' * 1401), FormValidation.aboutLimitMessage);
      expect(
        candidate(creating: false, about: ''),
        'About section is required',
      );
      expect(candidate(urls: ['invalid']), 'Please enter a valid URL');
      expect(
        candidate(
          creating: false,
          firstName: 'a' * 21,
          about: 'One',
          skills: [],
        ),
        isNotNull,
      );
      expect(
        candidate(creating: false, education: List.generate(21, (_) => {})),
        isNotNull,
      );
    },
  );

  test('dependent experience and education dates follow frontend rules', () {
    final exp = <String, dynamic>{
      'companyName': 'Acme',
      'jobTitle': 'Developer',
      'startDate': '02/2025',
      'endDate': '',
    };
    expect(
      candidate(experiences: [exp]),
      'End date is required unless Current Position is checked',
    );
    expect(
      candidate(
        experiences: [
          {...exp, 'presentlyWorkHere': true},
        ],
      ),
      isNull,
    );
    expect(
      candidate(
        creating: false,
        experiences: [
          {...exp, 'endDate': '01/2025'},
        ],
      ),
      'End date cannot be earlier than start date',
    );
    final edu = <String, dynamic>{
      'institution': 'University',
      'startDate': '01/2020',
    };
    expect(
      candidate(education: [edu]),
      'Graduation date is required unless currently studying',
    );
    expect(
      candidate(
        education: [
          {...edu, 'presentlyAttendHere': true},
        ],
      ),
      isNull,
    );
    expect(
      candidate(
        education: [
          {'institution': 'a' * 151},
        ],
      ),
      isNotNull,
    );
  });

  test(
    'company postcodes stay text and both create/edit lengths are bounded',
    () {
      String? validate({
        bool creating = true,
        String postcode = 'SW1A 1AA',
        String about = 'About us',
      }) => FormValidation.company(
        creating: creating,
        name: 'Acme',
        emailAddress: 'company@example.com',
        country: 'UK',
        city: 'London',
        zipcode: postcode,
        industry: 'Technology',
        aboutUs: about,
        socialUrls: const [],
      );
      expect(validate(), isNull);
      expect(validate(postcode: '00123'), isNull);
      expect(validate(postcode: ''), isNull);
      expect(validate(postcode: 'a' * 21), isNotNull);
      expect(validate(creating: false, postcode: 'a' * 21), isNotNull);
      expect(validate(about: 'A' * 1401), FormValidation.aboutLimitMessage);
      expect(validate(about: ''), isNotNull);
    },
  );

  test(
    'recruiter About requires one to 1400 characters while other fields are checked',
    () {
      expect(
        FormValidation.recruiter(
          firstName: 'Alex',
          title: 'Recruiter',
          country: 'UK',
          bio: '',
          socialUrls: [],
        ),
        'About section is required',
      );
      expect(
        FormValidation.recruiter(
          firstName: 'Alex',
          title: '',
          country: 'UK',
          bio: '',
          socialUrls: [],
        ),
        'Current position is required',
      );
      expect(
        FormValidation.recruiter(
          firstName: 'Alex',
          title: 'Recruiter',
          country: 'UK',
          bio: 'A' * 1401,
          socialUrls: [],
        ),
        FormValidation.aboutLimitMessage,
      );
    },
  );

  test('vacancy typing is digits only and caps at frontend maximum 100', () {
    TextEditingValue apply(String text) => vacancyInputFormatters.fold(
      TextEditingValue(text: text),
      (value, formatter) =>
          formatter.formatEditUpdate(TextEditingValue.empty, value),
    );
    expect(kMaxVacancies, 100);
    expect(apply('51').text, '51');
    expect(apply('100').text, '100');
    expect(apply('101').text, '');
    expect(apply('abc12').text, '12');
  });

  test(
    'compensation accepts numeric amounts and rejects prose/multiple dots',
    () {
      for (final value in ['', '50000', '1200.50', '.50', '1200.']) {
        expect(FormValidation.amount(value), isNull, reason: value);
      }
      for (final value in ['Negotiable', 'USD 500', '12.3.4', '.']) {
        expect(FormValidation.amount(value), isNotNull, reason: value);
      }
      TextEditingValue apply(String text) =>
          FormValidation.amountFormatters().fold(
            TextEditingValue(text: text),
            (value, formatter) =>
                formatter.formatEditUpdate(TextEditingValue.empty, value),
          );
      expect(apply('USD 1,200.50').text, '1200.50');
      expect(apply('12.3.4').text, '');
    },
  );

  test('job submission checks current values and all question lengths', () {
    String? validate({
      int vacancy = 100,
      String title = 'Developer',
      String question = '',
    }) => FormValidation.job(
      title: title,
      category: 'category-id',
      role: 'Developer',
      compensation: '50000',
      website: 'https://example.com',
      vacancy: vacancy,
      questions: [question],
    );
    expect(validate(), isNull);
    expect(validate(vacancy: 0), 'Vacancy must be at least 1');
    expect(validate(vacancy: 51), isNull);
    expect(validate(vacancy: 101), 'Vacancy cannot exceed 100');
    expect(validate(title: 'a' * 101), isNotNull);
    expect(validate(question: 'a' * 500), isNull);
    expect(validate(question: 'a' * 501), isNotNull);
    expect(
      FormValidation.job(
        creating: false,
        title: 'a' * 101,
        category: '',
        role: '',
        compensation: '',
        website: '',
        questions: ['a' * 501],
      ),
      isNotNull,
    ); // Job titles use the same limit when editing.
  });

  testWidgets('OTP input accepts only six digits, including pasted text', (
    tester,
  ) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PinCode(otpController: controller)),
      ),
    );
    await tester.enterText(find.byType(EditableText), '12ab345678');
    expect(controller.text, '123456');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('About typing/paste stays at 1400 characters on $platform', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: platform),
          home: Scaffold(
            body: TextFormField(
              controller: controller,
              inputFormatters: [AboutCharacterLimitFormatter()],
              validator: (value) => FormValidation.about(value),
              autovalidateMode: AutovalidateMode.onUserInteraction,
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'A' * 1400);
      expect(controller.text.length, 1400);
      await tester.enterText(find.byType(TextFormField), 'A' * 1401);
      expect(controller.text.length, 1400);
      controller.text = 'A' * 1401; // Prefilled values still need validation.
      await tester.pump();
      expect(find.text(FormValidation.aboutLimitMessage), findsOneWidget);
    });
  }

  testWidgets('company email errors render inline and length limits apply', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomTextField(
            label: 'Email',
            hintText: 'Enter email',
            controller: controller,
            isRequired: true,
            maxLength: 100,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextFormField), 'invalid');
    await tester.pump();
    expect(find.text('Invalid email address'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'a' * 255);
    expect(controller.text.length, 254);
  });
}
