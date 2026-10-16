import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/common/widgets/about_word_counter.dart';
import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:giveandtake/features/recruiter_account/presentation/controller/description_controller.dart';
import 'package:giveandtake/features/recruiter_account/presentation/widgets/bio.dart';

String words(int count) => List.filled(count, 'word').join(' ');
String counter(int count) =>
    'Minimum 1 word. Maximum 200 words. Current: $count/200';

void main() {
  testWidgets(
    'counter shows empty, prefilled and programmatically updated text',
    (tester) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AboutWordCounter(controller: controller)),
        ),
      );
      expect(find.text(counter(0)), findsOneWidget);

      controller.text = '  one\n two\tthree\u00a0four ';
      await tester.pump();
      expect(find.text(counter(4)), findsOneWidget);

      controller.text = words(201);
      await tester.pump();
      final overLimitCounter = tester.widget<Text>(find.text(counter(201)));
      expect(overLimitCounter.style?.color, Colors.red);

      controller.clear();
      await tester.pump();
      expect(find.text(counter(0)), findsOneWidget);
    },
  );

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final label in ['About Me', 'About Us']) {
      testWidgets('$label has 1–200 words and a live counter on $platform', (
        tester,
      ) async {
        final controller = TextEditingController(text: 'Saved description');
        final descriptionController = DescriptionController();
        // Another form may have used the shared GetX description controller.
        descriptionController.wordCount.value = 150;
        final formKey = GlobalKey<FormState>();
        addTearDown(controller.dispose);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: platform),
            home: Scaffold(
              body: Form(
                key: formKey,
                child: Bio(
                  label: label,
                  descriptionTController: controller,
                  descriptionController: descriptionController,
                ),
              ),
            ),
          ),
        );

        expect(find.text(label, findRichText: true), findsOneWidget);
        expect(find.text(counter(2)), findsOneWidget);
        expect(formKey.currentState!.validate(), isTrue);

        await tester.enterText(find.byType(TextFormField), '');
        await tester.pump();
        expect(find.text(counter(0)), findsOneWidget);
        expect(formKey.currentState!.validate(), isFalse);
        await tester.pump();
        expect(find.text('About section is required'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField), ' \n\t ');
        await tester.pump();
        expect(find.text(counter(0)), findsOneWidget);
        expect(formKey.currentState!.validate(), isFalse);

        await tester.enterText(find.byType(TextFormField), 'One');
        await tester.pump();
        expect(find.text(counter(1)), findsOneWidget);
        expect(formKey.currentState!.validate(), isTrue);

        await tester.enterText(find.byType(TextFormField), words(200));
        await tester.pump();
        expect(find.text(counter(200)), findsOneWidget);
        expect(formKey.currentState!.validate(), isTrue);

        await tester.enterText(find.byType(TextFormField), words(201));
        await tester.pump();
        expect(FormValidation.wordCount(controller.text), 200);
        expect(find.text(counter(200)), findsOneWidget);

        // Existing data is counted accurately and cannot bypass save validation.
        controller.text = words(201);
        await tester.pump();
        expect(find.text(counter(201)), findsOneWidget);
        expect(formKey.currentState!.validate(), isFalse);
        await tester.pump();
        expect(find.text(FormValidation.aboutLimitMessage), findsOneWidget);

        controller.text = 'Updated description';
        await tester.pump();
        expect(find.text(counter(2)), findsOneWidget);
        expect(formKey.currentState!.validate(), isTrue);
      });
    }
  }
}
