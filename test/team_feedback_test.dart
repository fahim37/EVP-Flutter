import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:get/get.dart';
import 'package:giveandtake/core/services/media_crop_service.dart';
import 'package:giveandtake/core/utils/profile_credentials.dart';
import 'package:giveandtake/features/elevator/presentation/controller/elevator_resume_controller.dart';
import 'package:giveandtake/features/elevator/presentation/widgets/awards_form_section.dart';
import 'package:giveandtake/features/recruiter_account/presentation/widgets/job_description_editor.dart';
import 'package:giveandtake/core/common/widgets/profile_credentials.dart';
import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:giveandtake/features/company/data/model/candidate_resume_response_model.dart'
    as personal;
import 'package:giveandtake/features/public_view/models/get_resume_public_view_response_model.dart'
    as public;
import 'package:giveandtake/features/home_static_screens/data/models/contact_us_request_model.dart';

class _OfflineResume extends ElevatorResumeController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  test(
    'personal and public adapters retain credentials through save/reload, including historical stringified lists',
    () {
      final json = <String, dynamic>{
        'resume': {
          'firstName': 'Anne',
          'lastName': 'বাংলা',
          'skills': ['Dart'],
          'certifications': ['["AWS","CIPD Level 7"]'],
          'languages': '["English","বাংলা"]',
        },
        'awardsAndHonors': [
          <String, dynamic>{},
          {
            'title': 'Merit',
            'programeName': 'Council',
            'programeDate': '2024-01-01',
            'description': 'A' * 800,
          },
        ],
      };
      final before = jsonEncode(json);
      final privateData = personal.CandidateResumeResponseModel.fromJson(json);
      final publicData = public.GetResumePublicViewResponseModel.fromJson(json);
      expect(privateData.resume!.certifications, ['AWS', 'CIPD Level 7']);
      expect(
        publicData.resume!.certifications,
        privateData.resume!.certifications,
      );
      expect(publicData.resume!.languages, privateData.resume!.languages);
      expect(privateData.awardsAndHonors.first.description.length, 800);
      expect(publicData.awardsAndHonors.first.description!.length, 800);
      expect(jsonEncode(json), before);
      expect(
        personal.CandidateResumeResponseModel.fromJson(
          privateData.toJson(),
        ).resume!.languages,
        ['English', 'বাংলা'],
      );
    },
  );

  test(
    'contact request omits phone numbers and retains the existing email key',
    () {
      final request = ContactUsRequestModel(
        firstName: 'Anne',
        lastName: 'Smith',
        address: 'anne@example.test',
        subject: 'Question',
        message: 'Please help with my profile.',
      );
      expect(request.toJson().containsKey('phoneNumber'), isFalse);
      expect(request.toJson()['address'], 'anne@example.test');
    },
  );

  test(
    'all email helpers enforce 254 characters, even when callers specify an older limit',
    () {
      final exact = 'a@${'b' * 63}.${'c' * 63}.${'d' * 63}.${'e' * 56}.com';
      expect(exact.length, 254);
      for (final check in [
        FormValidation.email,
        FormValidation.registrationEmail,
        FormValidation.contactEmail,
      ]) {
        expect(check(exact), isNull);
        expect(check('a$exact'), isNotNull);
      }
    },
  );

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'award form retains programme input and caps its short description on $platform',
      (tester) async {
        Get.testMode = true;
        Get.put(MediaCropService());
        final controller = Get.put<ElevatorResumeController>(_OfflineResume());
        addTearDown(Get.reset);
        await tester.pumpWidget(
          GetMaterialApp(
            theme: ThemeData(platform: platform),
            home: const Scaffold(
              body: SingleChildScrollView(child: AwardsFormSection(index: 0)),
            ),
          ),
        );
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Design Council',
        );
        expect(
          awardProgrammeName(controller.awardsList.single),
          'Design Council',
        );
        await tester.enterText(find.byType(TextFormField).last, 'A' * 501);
        expect(controller.awardsList.single['description'].length, 500);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
    testWidgets(
      'rich job editor blocks over-limit paste and permits selection replacement on $platform',
      (tester) async {
        final controller = quill.QuillController.basic();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: platform),
            localizationsDelegates: const [
              quill.FlutterQuillLocalizations.delegate,
            ],
            home: Scaffold(
              body: SingleChildScrollView(
                child: JobDescriptionEditor(controller: controller),
              ),
            ),
          ),
        );
        controller.replaceText(0, 0, 'A' * 1400, null);
        expect(controller.document.toPlainText().trim().length, 1400);
        controller.replaceText(1400, 0, 'B', null);
        expect(controller.document.toPlainText().trim().length, 1400);
        controller.replaceText(0, 1400, 'B' * 1400, null);
        expect(controller.document.toPlainText().trim(), 'B' * 1400);
        controller.replaceText(0, 1, '', null);
        expect(controller.document.toPlainText().trim().length, 1399);
        await tester.pumpWidget(const SizedBox.shrink());
        expect(
          controller.onReplaceText,
          isNull,
          reason: 'Leaving the editor restores its controller',
        );
        expect(tester.takeException(), isNull);
      },
    );
    for (final width in [320.0, 390.0, 768.0]) {
      testWidgets(
        'saved credentials render without overflow on $platform at $width',
        (tester) async {
          tester.view.physicalSize = Size(width, 900);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
                    child: ProfileCredentials(
                      certifications: ['AWS', 'C' * 150],
                      languages: const ['English', 'বাংলা'],
                      awards: [
                        {},
                        {
                          'title': 'Merit',
                          'programeName': 'Council',
                          'description': 'A' * 800,
                          'programeDate': '2024-01-01',
                        },
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          for (final name in [
            'Awards & Honours',
            'Certifications',
            'Languages',
            'AWS',
            'English',
            'বাংলা',
            'Council',
          ]) {
            expect(find.text(name), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
