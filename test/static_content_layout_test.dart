import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/features/home_static_screens/data/models/about_model.dart';
import 'package:giveandtake/features/home_static_screens/presentation/controller/about_controller.dart';
import 'package:giveandtake/features/home_static_screens/presentation/controller/terms_controller.dart';
import 'package:giveandtake/features/home_static_screens/presentation/screen/aboutus_screen.dart';
import 'package:giveandtake/features/home_static_screens/presentation/screen/Terms_screen.dart';

class _About extends AboutController {
  @override
  // The fixture supplies content without fetching the production API.
  // ignore: must_call_super
  void onInit() {}
}

class _Terms extends TermsController {
  @override
  // The fixture supplies content without fetching the production API.
  // ignore: must_call_super
  void onInit() {}
}

void main() {
  setUp(() => Get.testMode = true);
  tearDown(() => Get.reset());
  const original =
      '<h2>Original heading</h2><p>First paragraph.</p><p style="line-height:1">Second <strong>paragraph</strong>.</p>';
  final content = AboutModel(
    id: 'content',
    type: 'terms',
    title: 'Original title',
    description: original,
    v: 0,
  );
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('Terms spacing preserves original HTML on $platform', (
      tester,
    ) async {
      Get.put<TermsController>(_Terms()).termsContent.value = content;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: platform),
          home: const TermsandConditions(),
        ),
      );
      final rendered = tester.widget<Html>(find.byType(Html));
      expect(rendered.data, original);
      expect(rendered.style['p']!.lineHeight!.size, 1.75);
      expect(rendered.style['p']!.margin!.bottom!.value, 12);
      expect(find.text('First paragraph.', findRichText: true), findsOneWidget);
      expect(content.description, original);
    });
    testWidgets(
      'About heading matches content heading colour and typography on $platform',
      (tester) async {
        Get.put<AboutController>(_About()).aboutContent.value = content;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(platform: platform),
            home: const AboutUs(),
          ),
        );
        final rendered = tester.widget<Html>(find.byType(Html));
        expect(rendered.data, original);
        expect(rendered.style['h2']!.color, const Color(0xFF2B7FD0));
        expect(rendered.style['h2']!.fontSize!.value, 16);
        expect(rendered.style['h2']!.fontWeight, FontWeight.bold);
      },
    );
  }
}
