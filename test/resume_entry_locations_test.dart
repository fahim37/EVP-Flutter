import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/services/media_crop_service.dart';
import 'package:giveandtake/features/elevator/presentation/controller/elevator_resume_controller.dart';
import 'package:giveandtake/features/elevator/presentation/screens/elevator_resume_screen.dart'
    as create;
import 'package:giveandtake/features/elevator/presentation/widgets/education_form_section.dart';
import 'package:giveandtake/features/elevator/presentation/widgets/experience_form_section.dart';
import 'package:giveandtake/features/Home/presentation/controllers/edit_candidate_profile_controller.dart';
import 'package:giveandtake/features/Home/presentation/widgets/edit_profile/edit_education_form_section.dart';
import 'package:giveandtake/features/Home/presentation/widgets/edit_profile/edit_experience_form_section.dart';
import 'package:giveandtake/features/Home/presentation/widgets/edit_profile/searchable_dropdown.dart'
    as edit;

class _Create extends ElevatorResumeController {
  @override
  // Keep the fixture offline; the base lifecycle starts network requests.
  // ignore: must_call_super
  void onInit() {}
}

class _Edit extends EditCandidateProfileController {
  @override
  // Keep the fixture offline; the base lifecycle starts network requests.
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
  tearDown(() => Get.reset());

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final editing in [false, true]) {
      for (final emptyCountry in [null, '']) {
        testWidgets(
          'education city survives empty country and clearing on $platform, editing=$editing, country=$emptyCountry',
          (tester) async {
            tester.view.physicalSize = const Size(390, 1000);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final dynamic controller = editing
                ? Get.put<EditCandidateProfileController>(_Edit())
                : Get.put<ElevatorResumeController>(_Create());
            controller.educationList.clear();
            controller.educationList.add(<String, dynamic>{
              if (emptyCountry != null) 'country': emptyCountry,
              'presentlyAttendHere': false,
            });
            await tester.pumpWidget(
              MaterialApp(
                theme: ThemeData(platform: platform),
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: editing
                        ? const EditEducationFormSection(index: 0)
                        : const EducationFormSection(index: 0),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            Finder dropdown(String hint) => find.byWidgetPredicate(
              (widget) => editing
                  ? widget is edit.SearchableDropdown && widget.hint == hint
                  : widget is create.SearchableDropdown && widget.hint == hint,
            );
            Finder input(String hint) => find.descendant(
              of: dropdown(hint),
              matching: find.byType(TextField),
            );
            void expectEmptyCity() {
              expect(tester.takeException(), isNull);
              expect(find.byType(ErrorWidget), findsNothing);
              final dynamic city = tester.widget(dropdown('Select City'));
              expect(city.items, isEmpty);
              expect(
                tester.widget<TextField>(input('Select City')).controller!.text,
                isEmpty,
              );
              expect(
                find.descendant(
                  of: dropdown('Select City'),
                  matching: find.text('Select City'),
                ),
                findsOneWidget,
              );
            }

            expectEmptyCity();
            controller.countryCityMap.addAll(<String, List<String>>{
              'Nigeria': ['Lagos', 'Abuja'],
              'Canada': ['Toronto'],
            });
            controller.countries.addAll(<String>['Nigeria', 'Canada']);
            await tester.pumpAndSettle();
            expectEmptyCity();

            Future<void> select(String hint, String value) async {
              await tester.ensureVisible(input(hint));
              await tester.tap(input(hint));
              await tester.pumpAndSettle();
              final option = find.descendant(
                of: dropdown(hint),
                matching: find.text(value),
              );
              await tester.ensureVisible(option);
              await tester.tap(option);
              await tester.pumpAndSettle();
            }

            await select('Select Country', 'Nigeria');
            await select('Select City', 'Abuja');
            expect(controller.educationList[0]['city'], 'Abuja');
            final clear = find.descendant(
              of: dropdown('Select Country'),
              matching: find.byIcon(Icons.close),
            );
            await tester.ensureVisible(clear);
            await tester.tap(clear);
            await tester.pumpAndSettle();
            expect(controller.educationList[0]['country'], isNull);
            expect(controller.educationList[0]['city'], isNull);
            expectEmptyCity();

            await select('Select Country', 'Canada');
            await select('Select City', 'Toronto');
            expect(controller.educationList[0]['city'], 'Toronto');
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
          },
        );
      }
      testWidgets(
        'independent education/work cities on $platform, editing=$editing',
        (tester) async {
          final dynamic controller = editing
              ? Get.put<EditCandidateProfileController>(_Edit())
              : Get.put<ElevatorResumeController>(_Create());
          controller.countryCityMap.addAll(<String, List<String>>{
            'United Kingdom': ['London'],
            'Nigeria': ['Lagos', 'Abuja'],
            'Canada': ['Toronto'],
          });
          controller.countries.addAll(<String>[
            'United Kingdom',
            'Nigeria',
            'Canada',
          ]);
          controller.onCountryChanged('Nigeria');
          controller.onCountryChanged(null);
          controller.onCountryChanged('United Kingdom');
          controller.selectedCity.value = 'London';
          controller.experienceList.clear();
          controller.experienceList.addAll(<Map<String, dynamic>>[
            {'country': 'Nigeria', 'city': 'Lagos', 'presentlyWorkHere': false},
            {
              'country': 'Canada',
              'city': 'Toronto',
              'presentlyWorkHere': false,
            },
          ]);
          controller.educationList.clear();
          controller.educationList.addAll(<Map<String, dynamic>>[
            {
              'country': 'Nigeria',
              'city': 'Abuja',
              'presentlyAttendHere': false,
            },
          ]);
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: editing
                        ? const [
                            EditExperienceFormSection(index: 0),
                            EditExperienceFormSection(index: 1),
                            EditEducationFormSection(index: 0),
                          ]
                        : const [
                            ExperienceFormSection(index: 0),
                            ExperienceFormSection(index: 1),
                            EducationFormSection(index: 0),
                          ],
                  ),
                ),
              ),
            ),
          );

          List<dynamic> dropdowns(String hint) => editing
              ? tester
                    .widgetList<edit.SearchableDropdown>(
                      find.byType(edit.SearchableDropdown),
                    )
                    .where((widget) => widget.hint == hint)
                    .toList()
              : tester
                    .widgetList<create.SearchableDropdown>(
                      find.byType(create.SearchableDropdown),
                    )
                    .where((widget) => widget.hint == hint)
                    .toList();
          expect(
            dropdowns('Select City').map((widget) => widget.items).toList(),
            [
              ['Lagos', 'Abuja'],
              ['Toronto'],
              ['Lagos', 'Abuja'],
            ],
          );
          dropdowns('Select Country')[0].onChanged('Canada');
          await tester.pump();
          expect(dropdowns('Select City')[0].items, ['Toronto']);
          expect(controller.experienceList[0]['city'], isNull);
          expect(controller.educationList[0]['city'], 'Abuja');
          expect(controller.selectedCountry.value, 'United Kingdom');
          expect(controller.selectedCity.value, 'London');
          expect(dropdowns('Select City')[2].items, ['Lagos', 'Abuja']);

          controller.countryCityMap['Nigeria'] = <String>[
            'Lagos',
            'Abuja',
            'Ibadan',
          ];
          await tester.pump();
          expect(dropdowns('Select City')[2].items, [
            'Lagos',
            'Abuja',
            'Ibadan',
          ]);
          dropdowns('Select Country')[2].onChanged('Canada');
          await tester.pump();
          expect(dropdowns('Select City')[2].items, ['Toronto']);
          expect(controller.educationList[0]['city'], isNull);
          expect(controller.experienceList[1]['city'], 'Toronto');
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
        },
      );
    }
  }
}
