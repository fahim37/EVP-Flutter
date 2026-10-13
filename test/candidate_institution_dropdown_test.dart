import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/features/elevator/presentation/screens/elevator_resume_screen.dart'
    as create;
import 'package:giveandtake/features/Home/presentation/widgets/edit_profile/searchable_dropdown.dart'
    as edit;

void main() {
  for (final editing in [false, true]) {
    testWidgets(
      '${editing ? 'edit' : 'create'} institution opens without clearing saved text and updates as options load',
      (tester) async {
        var items = <String>[];
        String? selected = 'Saved school outside catalog';
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(splashFactory: InkRipple.splashFactory),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  void onChanged(String? value) =>
                      setState(() => selected = value);
                  return editing
                      ? edit.SearchableDropdown(
                          hint: 'Institution',
                          items: items,
                          value: selected,
                          onChanged: onChanged,
                        )
                      : create.SearchableDropdown(
                          hint: 'Institution',
                          items: items,
                          value: selected,
                          onChanged: onChanged,
                        );
                },
              ),
            ),
          ),
        );
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        rebuild(() => items = ['Alpha College', 'Beta University']);
        await tester.pumpAndSettle();
        expect(find.text('Alpha College'), findsOneWidget);
        expect(find.text('Beta University'), findsOneWidget);
        expect(selected, 'Saved school outside catalog');
        await tester.enterText(find.byType(TextField), 'Beta');
        await tester.pumpAndSettle();
        expect(find.text('Alpha College'), findsNothing);
        await tester.tap(find.text('Beta University'));
        await tester.pumpAndSettle();
        expect(selected, 'Beta University');
        await tester.tap(find.byType(TextField));
        await tester.pumpAndSettle();
        expect(find.text('Alpha College'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
        expect(selected, isNull);
        expect(find.text('Alpha College'), findsOneWidget);
      },
    );
  }
}
