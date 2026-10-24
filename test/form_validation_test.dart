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
  group('Contact subjects', () {
    test(
      'accept six words, reject seven, and preserve required/minimum rules',
      () {
        expect(FormValidation.contactSubject(words(6)), isNull);
        expect(
          FormValidation.contactSubject(
            ' one\ttwo\nthree\u00a0four  five six ',
          ),
          isNull,
        );
        for (final value in [
          words(7),
          words(100),
          words(7).replaceAll(' ', '\n\t\u00a0'),
        ]) {
          expect(
            FormValidation.contactSubject(value),
            FormValidation.contactSubjectLimitMessage,
          );
        }
        for (final value in [null, '', ' \t ', 'ab']) {
          expect(FormValidation.contactSubject(value), isNotNull);
        }
      },
    );

    test(
      'formatter rejects paste/IME overflow and permits replacement/deletion',
      () {
        final formatter = ContactSubjectWordLimitFormatter();
        final limit = TextEditingValue(text: words(6));
        for (final text in [
          words(7),
          words(100),
          words(7).replaceAll(' ', '\t\u00a0'),
        ]) {
          final overflow = TextEditingValue(
            text: text,
            composing: const TextRange(start: 0, end: 4),
          );
          expect(formatter.formatEditUpdate(limit, overflow), limit);
          expect(
            formatter.formatEditUpdate(TextEditingValue.empty, overflow),
            TextEditingValue.empty,
          );
        }
        final replacement = TextEditingValue(text: '${words(5)} changed');
        expect(formatter.formatEditUpdate(limit, replacement), replacement);
        final shorter = TextEditingValue(text: words(5));
        expect(formatter.formatEditUpdate(limit, shorter), shorter);
        final repair = TextEditingValue(text: words(7));
        expect(
          formatter.formatEditUpdate(TextEditingValue(text: words(8)), repair),
          repair,
        );
        expect(
          FormValidation.contactSubject(repair.text),
          FormValidation.contactSubjectLimitMessage,
        );
      },
    );

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets('subject input stays at six words on $platform', (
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
                inputFormatters: [ContactSubjectWordLimitFormatter()],
                validator: FormValidation.contactSubject,
                autovalidateMode: AutovalidateMode.onUserInteraction,
              ),
            ),
          ),
        );
        await tester.enterText(find.byType(TextFormField), words(6));
        expect(FormValidation.wordCount(controller.text), 6);
        await tester.enterText(find.byType(TextFormField), words(7));
        expect(FormValidation.wordCount(controller.text), 6);
        controller.text = words(7);
        await tester.pump();
        expect(
          find.text(FormValidation.contactSubjectLimitMessage),
          findsOneWidget,
        );
      });
    }
  });

  group('Contact messages', () {
    test(
      'allow 50 words, reject 51 and preserve required/minimum validation',
      () {
        expect(FormValidation.contactMessage(words(50)), isNull);
        expect(
          FormValidation.contactMessage(words(51)),
          FormValidation.contactMessageLimitMessage,
        );
        expect(
          FormValidation.contactMessage(
            words(51).replaceAll(' ', '\n\t\u00a0'),
          ),
          FormValidation.contactMessageLimitMessage,
        );
        expect(FormValidation.contactMessage(''), isNotNull);
        expect(FormValidation.contactMessage('short'), isNotNull);
      },
    );

    test(
      'formatter rejects paste/IME overflow and permits replacement/deletion',
      () {
        final formatter = ContactMessageWordLimitFormatter();
        final limit = TextEditingValue(text: words(50));
        final overflow = TextEditingValue(
          text: words(51),
          composing: const TextRange(start: 0, end: 4),
        );
        expect(formatter.formatEditUpdate(limit, overflow), limit);
        expect(
          formatter.formatEditUpdate(TextEditingValue.empty, overflow),
          TextEditingValue.empty,
        );
        final replacement = TextEditingValue(text: '${words(49)} changed');
        expect(formatter.formatEditUpdate(limit, replacement), replacement);
        final shorter = TextEditingValue(text: words(49));
        expect(formatter.formatEditUpdate(limit, shorter), shorter);
        final legacy = TextEditingValue(text: words(60));
        final repair = TextEditingValue(text: words(59));
        expect(formatter.formatEditUpdate(legacy, repair), repair);
        expect(FormValidation.contactMessage(repair.text), isNotNull);
      },
    );

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets(
        'contact message typing/paste stays at 50 words on $platform',
        (tester) async {
          final controller = TextEditingController();
          addTearDown(controller.dispose);
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: TextFormField(
                  controller: controller,
                  inputFormatters: [ContactMessageWordLimitFormatter()],
                  validator: FormValidation.contactMessage,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                ),
              ),
            ),
          );
          await tester.enterText(find.byType(TextFormField), words(50));
          expect(FormValidation.wordCount(controller.text), 50);
          await tester.enterText(find.byType(TextFormField), words(51));
          expect(FormValidation.wordCount(controller.text), 50);
          controller.text = words(51);
          await tester.pump();
          expect(
            find.text(FormValidation.contactMessageLimitMessage),
            findsOneWidget,
          );
        },
      );
    }
  });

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
    test('count words across spaces, tabs, newlines and unicode spaces', () {
      expect(FormValidation.wordCount(' \n one\t two   three\u00a0four '), 4);
      expect(FormValidation.wordCount(' \n\t '), 0);
      expect(FormValidation.about(words(200)), isNull);
      expect(
        FormValidation.about(words(201)),
        FormValidation.aboutLimitMessage,
      );
      expect(FormValidation.about('   '), isNotNull);
      expect(FormValidation.about(''), isNotNull);
      expect(FormValidation.about('one'), isNull);
    });

    test(
      'reject extra typed or pasted words and allow replacement/deletion',
      () {
        final formatter = AboutWordLimitFormatter();
        final atLimit = TextEditingValue(text: words(200));
        expect(
          formatter.formatEditUpdate(
            atLimit,
            TextEditingValue(text: words(201)),
          ),
          atLimit,
        );
        expect(
          formatter.formatEditUpdate(
            TextEditingValue.empty,
            TextEditingValue(text: words(300)),
          ),
          TextEditingValue.empty,
        );
        final replacement = TextEditingValue(text: '${words(199)} changed');
        expect(formatter.formatEditUpdate(atLimit, replacement), replacement);
        final shorter = TextEditingValue(text: words(199));
        expect(formatter.formatEditUpdate(atLimit, shorter), shorter);
      },
    );

    test(
      'enforce the limit during IME composition and permit repairing legacy bios',
      () {
        final formatter = AboutWordLimitFormatter();
        final old = TextEditingValue(text: words(200));
        final composing = TextEditingValue(
          text: words(201),
          composing: const TextRange(start: 0, end: 4),
        );
        expect(formatter.formatEditUpdate(old, composing), old);
        expect(FormValidation.about(composing.text), isNotNull);
        final legacy = TextEditingValue(text: words(250));
        final repairing = TextEditingValue(text: words(240));
        expect(formatter.formatEditUpdate(legacy, repairing), repairing);
        expect(FormValidation.about(repairing.text), isNotNull);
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
      expect(candidate(about: words(201)), FormValidation.aboutLimitMessage);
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

  test('company postcodes stay text and create/edit lengths differ', () {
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
    expect(validate(creating: false, postcode: 'a' * 21), isNull);
    expect(validate(about: words(201)), FormValidation.aboutLimitMessage);
    expect(validate(about: ''), isNotNull);
  });

  test(
    'recruiter About requires one to 200 words while other fields are checked',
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
          bio: words(201),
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
    testWidgets('About typing/paste stays at 200 words on $platform', (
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
              inputFormatters: [AboutWordLimitFormatter()],
              validator: (value) => FormValidation.about(value),
              autovalidateMode: AutovalidateMode.onUserInteraction,
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), words(200));
      expect(FormValidation.wordCount(controller.text), 200);
      await tester.enterText(find.byType(TextFormField), words(201));
      expect(FormValidation.wordCount(controller.text), 200);
      controller.text = words(201); // Prefilled values still need validation.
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
    await tester.enterText(find.byType(TextFormField), 'a' * 101);
    expect(controller.text.length, 100);
  });
}
