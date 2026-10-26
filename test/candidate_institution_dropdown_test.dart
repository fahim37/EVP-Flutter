import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/features/elevator/presentation/screens/elevator_resume_screen.dart'
    as create;
import 'package:giveandtake/features/Home/presentation/widgets/edit_profile/searchable_dropdown.dart'
    as edit;

void main() {
  for (final editing in [false, true]) {
    testWidgets(
      '${editing ? "edit" : "create"} manual name saves, reloads, clears and accepts a later suggestion',
      (tester) async {
        String? saved;
        var version = 0;
        late StateSetter rebuild;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  final key = ValueKey(version);
                  void changed(String? name) => saved = name;
                  return editing
                      ? edit.SearchableDropdown(
                          key: key,
                          hint: 'Institution',
                          items: const ['Catalog University'],
                          value: saved,
                          allowCustom: true,
                          maxLength: 150,
                          onChanged: changed,
                        )
                      : create.SearchableDropdown(
                          key: key,
                          hint: 'Institution',
                          items: const ['Catalog University'],
                          value: saved,
                          allowCustom: true,
                          maxLength: 150,
                          onChanged: changed,
                        );
                },
              ),
            ),
          ),
        );
        await tester.enterText(
          find.byType(TextField),
          'British Computer Institute',
        );
        await tester.pump();
        expect(saved, 'British Computer Institute');
        expect(
          find.text('You can save the institution name you type.'),
          findsOneWidget,
        );
        rebuild(() => version++);
        await tester.pumpAndSettle();
        expect(
          tester.widget<TextField>(find.byType(TextField)).controller!.text,
          saved,
        );
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
        expect(saved, isNull);
        await tester.enterText(find.byType(TextField), 'Catalog');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Catalog University'));
        await tester.pumpAndSettle();
        expect(saved, 'Catalog University');
        await tester.enterText(find.byType(TextField), 'a' * 151);
        expect(saved!.length, 150);
      },
    );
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
