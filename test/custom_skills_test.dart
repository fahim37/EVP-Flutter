import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/services/media_crop_service.dart';
import 'package:giveandtake/core/utils/skill_input.dart';
import 'package:giveandtake/features/elevator/presentation/controller/elevator_resume_controller.dart';
import 'package:giveandtake/features/elevator/presentation/widgets/skills_section.dart';
import 'package:giveandtake/features/Home/presentation/controllers/edit_candidate_profile_controller.dart';
import 'package:giveandtake/features/company/data/model/candidate_resume_response_model.dart'
    as personal;
import 'package:giveandtake/features/public_view/models/get_resume_public_view_response_model.dart'
    as public;

class _Create extends ElevatorResumeController {
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _Edit extends EditCandidateProfileController {
  @override
  // ignore: must_call_super
  void onInit() {
    aboutMeQuillController = QuillController.basic();
  }
}

void main() {
  setUp(() {
    Get.testMode = true;
    Get.put(MediaCropService());
  });
  tearDown(Get.reset);

  test(
    'skill identity preserves punctuation/Unicode and validates existing limits',
    () {
      expect(skillIdentity('  Risk \t Management  '), 'risk management');
      expect(hasSkill(['Risk  Management'], ' risk management '), isTrue);
      expect({
        skillIdentity('C'),
        skillIdentity('C++'),
        skillIdentity('C#'),
      }, hasLength(3));
      expect(normalizeSkill(' বাংলা  দক্ষতা '), 'বাংলা দক্ষতা');
      expect(skillInputError([], 'A' * 100), isNull);
      expect(skillInputError([], 'A' * 101), isNotNull);
      expect(
        skillInputError(List.generate(30, (i) => 'Skill $i'), 'new'),
        isNotNull,
      );
      expect(
        skillInputError(List.generate(30, (i) => 'Skill $i'), ' SKILL  0 '),
        isNull,
      );
    },
  );

  test(
    'draft lifecycle never retains a disposed picker or detaches a newer owner',
    () {
      final draft = SkillDraft(), old = Object(), current = Object();
      draft.attach(old, () => false);
      expect(draft.commit(), isFalse);
      draft.attach(current, () => true);
      draft.detach(old);
      expect(draft.commit(), isTrue);
      draft.detach(current);
      expect(draft.commit(), isTrue);
    },
  );

  test(
    'custom names retain the same string-array payload on personal/public reload',
    () {
      final skills = ['Risk Management', 'C++', 'C#', 'বাংলা দক্ষতা'];
      final json = <String, dynamic>{
        'resume': {'skills': skills},
      };
      final before = jsonEncode(json);
      expect(
        personal.CandidateResumeResponseModel.fromJson(json).resume!.skills,
        skills,
      );
      expect(
        public.GetResumePublicViewResponseModel.fromJson(json).resume!.skills,
        skills,
      );
      expect(jsonEncode(json), before);
    },
  );

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final source in ['loading', 'failed', 'empty']) {
      testWidgets(
        'custom skills can be committed while catalog is $source on $platform',
        (tester) async {
          final pending = Completer<List<String>>(), selected = <String>[];
          final draft = SkillDraft();
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (context, setState) => CandidateSkillsPicker(
                    draft: draft,
                    loadSkills: () => source == 'loading'
                        ? pending.future
                        : source == 'failed'
                        ? Future.error(Exception('offline'))
                        : Future.value([]),
                    selectedSkills: selected.toList(),
                    onAdd: (name) => setState(() => selected.add(name)),
                    onRemove: (name) => setState(() => selected.remove(name)),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.enterText(find.byType(TextField), '  Risk  Management');
          await tester.pump();
          await tester.tap(find.text('Add “Risk Management”'));
          await tester.pump();
          expect(selected, ['Risk Management']);
          await tester.enterText(find.byType(TextField), 'risk   management');
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pump();
          expect(selected, ['Risk Management']);
          await tester.enterText(find.byType(TextField), 'C++');
          expect(draft.commit(), isTrue);
          await tester.pump();
          expect(selected, ['Risk Management', 'C++']);
          await tester.enterText(find.byType(TextField), 'C#');
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pump();
          expect(selected.last, 'C#');
          final chip = find.widgetWithText(Chip, 'C++');
          await tester.tap(
            find.descendant(of: chip, matching: find.byIcon(Icons.close)),
          );
          await tester.pump();
          expect(selected, ['Risk Management', 'C#']);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          pending.complete(['later']);
          await tester.pump();
          expect(draft.commit(), isTrue);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'picker keeps invalid pending input focused, accepts boundary input and deduplicates suggestions on $platform',
      (tester) async {
        final draft = SkillDraft(), selected = <String>[];
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => CandidateSkillsPicker(
                  draft: draft,
                  loadSkills: () async => [
                    'Risk Management',
                    'risk  management',
                    'C++',
                    'C#',
                  ],
                  selectedSkills: selected.toList(),
                  onAdd: (name) => setState(() => selected.add(name)),
                  onRemove: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'risk');
        await tester.pump();
        expect(find.byType(ListTile), findsOneWidget);
        await tester.tap(find.byType(ListTile));
        await tester.pump();
        expect(selected.single.toLowerCase(), 'risk management');
        final control = tester.widget<TextField>(find.byType(TextField));
        control.controller!.text = 'A' * 101;
        expect(draft.commit(), isFalse);
        await tester.pump();
        expect(control.controller!.text.length, 101);
        expect(control.focusNode!.hasFocus, isTrue);
        expect(
          find.text('Each skill can be at most 100 characters.'),
          findsOneWidget,
        );
        control.controller!.text = 'A' * 100;
        expect(draft.commit(), isTrue);
        await tester.pump();
        expect(selected.last.length, 100);
        await tester.pumpWidget(const SizedBox.shrink());
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'picker blocks a 31st skill without losing pending input on $platform',
      (tester) async {
        final draft = SkillDraft();
        final selected = List.generate(30, (i) => 'Skill $i');
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(
              body: SingleChildScrollView(
                child: CandidateSkillsPicker(
                  draft: draft,
                  selectedSkills: selected,
                  loadSkills: () async => [],
                  onAdd: selected.add,
                  onRemove: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'New skill');
        expect(draft.commit(), isFalse);
        await tester.pump();
        final input = tester.widget<TextField>(find.byType(TextField));
        expect(input.controller!.text, 'New skill');
        expect(input.focusNode!.hasFocus, isTrue);
        expect(selected.length, 30);
        expect(find.text('You can add at most 30 skills.'), findsOneWidget);
        input.controller!.text = 'SKILL  0';
        expect(draft.commit(), isTrue);
        await tester.pump();
        expect(selected.length, 30);
        expect(input.controller!.text, '');
        await tester.enterText(find.byType(TextField), 'A' * 101);
        expect(input.controller!.text.length, lessThanOrEqualTo(100));
        expect(tester.takeException(), isNull);
      },
    );

    for (final editing in [false, true]) {
      testWidgets(
        '${editing ? 'edit' : 'create'} actual save commits pending skill before validation on $platform',
        (tester) async {
          final dynamic controller = editing
              ? Get.put<EditCandidateProfileController>(_Edit())
              : Get.put<ElevatorResumeController>(_Create());
          await tester.pumpWidget(
            GetMaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: Column(
                  children: [
                    Obx(
                      () => CandidateSkillsPicker(
                        draft: controller.skillDraft as SkillDraft,
                        loadSkills: () async => [],
                        selectedSkills:
                            (controller.skillsList as RxList<String>).toList(),
                        onAdd: (name) => controller.addSkill(name),
                        onRemove: (_) {},
                      ),
                    ),
                    TextButton(
                      onPressed: () => editing
                          ? controller.updateProfile()
                          : controller.saveResume(),
                      child: const Text('Save fixture'),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byType(TextField),
            'New specialist skill',
          );
          await tester.tap(find.text('Save fixture'));
          await tester.pump();
          expect(controller.skillsList, ['New specialist skill']);
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            '',
          );
          // The intentionally missing name stops the actual controller before any request.
          expect(controller.firstNameController.text, isEmpty);
          await tester.pump(const Duration(seconds: 4));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }

    for (final width in [320.0, 390.0, 768.0]) {
      testWidgets(
        'long custom skill wraps at $width with larger text on $platform',
        (tester) async {
          tester.view.physicalSize = Size(width, 1100);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final selected = ['A' * 100];
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: MediaQuery(
                    data: MediaQueryData(textScaler: TextScaler.linear(1.5)),
                    child: CandidateSkillsPicker(
                      selectedSkills: selected,
                      loadSkills: () async => [],
                      onAdd: (_) {},
                      onRemove: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'B' * 100);
          await tester.pump();
          expect(find.text('Add “${'B' * 100}”'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
