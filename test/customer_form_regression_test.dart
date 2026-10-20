import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/auth/domain/repo/auth_repo.dart';
import 'package:giveandtake/features/auth/presentation/controller/auth_controller.dart';
import 'package:giveandtake/features/auth/presentation/screens/signup_screen.dart';
import 'package:giveandtake/features/create_job/domain/category_repo.dart';
import 'package:giveandtake/features/create_job/presentation/controller/create_job_controller.dart';
import 'package:giveandtake/features/home_static_screens/data/models/contactus_model.dart';
import 'package:giveandtake/features/home_static_screens/domain/repo/contact_us_rep.dart';
import 'package:giveandtake/features/home_static_screens/presentation/controller/contact_us_controller.dart';
import 'package:giveandtake/features/home_static_screens/presentation/screen/contact_us_screen.dart';

class _ContactRepo implements ContactUsRepo {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingContact extends ContactUsController {
  _RecordingContact() : super(_ContactRepo());
  final subjects = <String>[];

  @override
  Future<void> createContact({
    required String firstName,
    required String lastName,
    required String address,
    required String phoneNumber,
    required String subject,
    required String message,
  }) async {
    subjects.add(subject);
  }
}

class _AuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _CategoryRepo implements CategoryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LoadedCountries extends CreateJobPostingController {
  _LoadedCountries() : super(_CategoryRepo());

  @override
  // The test supplies local state and must not fetch the production API.
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() => Get.reset());

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'contact screen limits input and blocks submit bypass on $platform',
      (tester) async {
        final recording =
            Get.put<ContactUsController>(_RecordingContact())
                as _RecordingContact;
        final screen = ContactUsScreen(
          member: EditProfileModel(
            firstName: 'Alex',
            lastName: 'Smith',
            email: 'alex@example.com',
          ),
        );
        addTearDown(() {
          screen.firstNameController.dispose();
          screen.lastNameController.dispose();
          screen.emailController.dispose();
          screen.phoneNumberController.dispose();
          screen.subjectController.dispose();
          screen.messageController.dispose();
        });
        await tester.pumpWidget(
          GetMaterialApp(
            theme: ThemeData(platform: platform),
            home: screen,
          ),
        );
        final fields = tester
            .widgetList<TextField>(find.byType(TextField))
            .toList();
        expect(fields.map((field) => field.decoration?.hintText), [
          'First Name',
          'Last Name',
          'Email',
          'Phone Number',
          'Subject',
          'Your Message',
        ]);
        for (final entry in {0: 20, 1: 40}.entries) {
          final field = find.byType(TextFormField).at(entry.key);
          await tester.ensureVisible(field);
          await tester.enterText(field, 'A' * (entry.value + 50));
          expect(fields[entry.key].controller!.text.length, entry.value);
        }
        screen.firstNameController.text = 'Alex';
        screen.lastNameController.text = 'Smith';
        final subject = find.byType(TextFormField).at(4);
        final sixWords = List.filled(6, 'word').join(' ');
        await tester.ensureVisible(subject);
        await tester.enterText(subject, sixWords);
        await tester.pump();
        expect(find.text('6/6 words'), findsOneWidget);
        await tester.enterText(subject, '$sixWords seventh');
        expect(screen.subjectController.text, sixWords);
        screen.messageController.text = 'A valid contact message.';
        final send = find.text('Send Message');
        await tester.ensureVisible(send);
        await tester.tap(send);
        await tester.pump();
        expect(recording.subjects, [sixWords]);
        screen.subjectController.text = '$sixWords seventh';
        await tester.pump();
        await tester.ensureVisible(send);
        await tester.tap(send);
        await tester.pump();
        expect(recording.subjects, [sixWords]);
        expect(recording.errorMessage.value, 'Subject cannot exceed 6 words.');
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'signup placeholders follow role changes without losing input on $platform',
      (tester) async {
        Get.put(AuthController(_AuthRepo(), AuthStorageService()));
        Get.put<CategoryRepository>(_CategoryRepo());
        Get.put<CreateJobPostingController>(_LoadedCountries());
        tester.view.physicalSize = const Size(900, 1700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          GetMaterialApp(
            theme: ThemeData(platform: platform),
            home: const SignupScreen(),
          ),
        );
        await tester.pumpAndSettle();
        List<TextField> fields() =>
            tester.widgetList<TextField>(find.byType(TextField)).toList();
        expect(fields().take(3).map((field) => field.decoration?.hintText), [
          'First Name',
          'Surname',
          'Personal Email',
        ]);
        await tester.enterText(find.byType(TextFormField).first, 'Alex');
        for (final role in ['Company', 'Recruiter', 'Candidate']) {
          final button = find.text('Sign up as a $role');
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(fields().first.controller!.text, 'Alex');
          expect(fields().first.maxLength, role == 'Company' ? 160 : 20);
          expect(fields()[1].maxLength, role == 'Company' ? 160 : 40);
          expect(fields().take(3).map((field) => field.decoration?.hintText), [
            role == 'Company' ? 'Company Name' : 'First Name',
            role == 'Company' ? 'Company Suffix' : 'Surname',
            role == 'Candidate' ? 'Personal Email' : '$role Email',
          ]);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
