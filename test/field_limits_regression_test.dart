import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/services/media_crop_service.dart';
import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:giveandtake/features/company/presentation/widget/custom_text_field.dart';
import 'package:giveandtake/features/elevator/presentation/controller/elevator_resume_controller.dart';
import 'package:giveandtake/features/elevator/presentation/widgets/skills_section.dart';

class _OfflineResume extends ElevatorResumeController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.put(MediaCropService());
  });
  tearDown(() => Get.reset());

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final entry in {
      'First Name': 20,
      'Surname': 40,
      'Company Name': 160,
      'Job Title': 100,
    }.entries) {
      testWidgets(
        '${entry.key} stops typing and paste at ${entry.value} on $platform',
        (tester) async {
          final controller = TextEditingController();
          addTearDown(controller.dispose);
          final form = GlobalKey<FormState>();
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: Form(
                  key: form,
                  child: CustomTextField(
                    label: entry.key,
                    hintText: entry.key,
                    controller: controller,
                  ),
                ),
              ),
            ),
          );
          expect(
            find.text(FormValidation.fieldLabel(entry.key)),
            findsNWidgets(2),
          );
          await tester.enterText(find.byType(TextFormField), 'A' * entry.value);
          expect(controller.text.length, entry.value);
          await tester.enterText(
            find.byType(TextFormField),
            '${controller.text}B',
          );
          expect(controller.text.length, entry.value);
          await tester.enterText(
            find.byType(TextFormField),
            'B' * (entry.value + 500),
          );
          expect(controller.text.length, entry.value);
          controller.text = 'A' * (entry.value + 1);
          expect(form.currentState!.validate(), isFalse);
          await tester.pump();
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'skills reject unlisted input, accept catalogue selection and preserve saved skills on $platform',
      (tester) async {
        final controller = Get.put<ElevatorResumeController>(_OfflineResume());
        controller.skillsList.assignAll(['Saved legacy skill']);
        await tester.pumpWidget(
          GetMaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(
              body: SkillsSection(
                loadSkills: () async => [
                  'React',
                  'Compliance advisory',
                  'A' * 78,
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final search = find.byType(TextField);
        await tester.enterText(search, 'Unknown skill');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(controller.skillsList, ['Saved legacy skill']);
        expect(
          find.text('Please select a skill from the list.'),
          findsOneWidget,
        );
        await tester.enterText(search, 'react');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(controller.skillsList, ['Saved legacy skill', 'React']);
        await tester.enterText(search, 'A' * 78);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pump();
        expect(controller.skillsList.last.length, 78);
        expect(find.text('undefined'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
