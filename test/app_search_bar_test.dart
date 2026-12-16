import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/common/widgets/app_search_bar.dart';

void main() {
  Future<void> mount(WidgetTester tester, Widget bar, {double width = 320}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(width: width, child: bar),
            ),
          ),
        ),
      );

  testWidgets('typing reports changes and the clear button empties the field', (
    tester,
  ) async {
    final changes = <String>[];
    await mount(
      tester,
      AppSearchBar(hintText: 'Job title', onChanged: changes.add),
    );
    expect(find.byTooltip('Clear search'), findsNothing);

    await tester.enterText(find.byType(TextField), 'nurse');
    await tester.pump();
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    expect(changes, ['nurse', '']);
    expect(find.text('nurse'), findsNothing);
    expect(find.byTooltip('Clear search'), findsNothing);
  });

  testWidgets('the search button and the keyboard action both search once', (
    tester,
  ) async {
    var searches = 0;
    await mount(
      tester,
      AppSearchBar(hintText: 'Job title', onSearch: () => searches++),
    );
    await tester.tap(find.byTooltip('Search'));
    expect(searches, 1);

    await tester.enterText(find.byType(TextField), 'nurse');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(searches, 2);
  });

  testWidgets('a controller owned by the screen survives the bar', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'London');
    await mount(
      tester,
      AppSearchBar(hintText: 'Job title', controller: controller),
    );
    expect(find.text('London'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controller.text = 'still usable';
    controller.dispose();
  });

  testWidgets('initial text is shown and input is limited', (tester) async {
    await mount(
      tester,
      const AppSearchBar(
        hintText: 'Job title',
        initialText: 'it',
        maxLength: 5,
      ),
    );
    expect(find.text('it'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '123456789');
    expect(find.text('12345'), findsOneWidget);
  });

  testWidgets('with onTap the whole bar is a button, not a field', (
    tester,
  ) async {
    var taps = 0;
    await mount(
      tester,
      AppSearchBar(hintText: 'Job title', onTap: () => taps++),
    );
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Job title'));
    await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
    expect(taps, 2);
  });

  testWidgets('fits a narrow drawer with large text', (tester) async {
    await mount(
      tester,
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: AppSearchBar(
          hintText: 'People or companies',
          initialText: 'A long search that does not fit',
          height: 50,
          onSearch: () {},
        ),
      ),
      width: 220,
    );
    expect(tester.takeException(), isNull);
  });
}
