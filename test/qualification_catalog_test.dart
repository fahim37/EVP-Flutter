import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/utils/qualification_catalog.dart';

void main() {
  test(
    'qualification defaults retain saved values and correct abbreviations',
    () {
      expect(qualificationLabel('BSc'), 'B.Sc');
      expect(qualificationLabel('B.Sc.'), 'B.Sc');
      expect(qualificationLabel('MSc'), 'M.Sc');
      for (final value in ['ONC', 'OND', 'HNC', 'HND']) {
        expect(
          defaultQualifications.any((item) => item.value == value),
          isTrue,
        );
      }
    },
  );
  test(
    'admin changes apply while inactive and unknown saved values remain selectable',
    () {
      final catalog = parseQualifications({
        'data': [
          {'value': 'BSc', 'label': 'B.Sc', 'active': false},
          {
            'value': 'Custom',
            'label': 'Updated custom qualification',
            'active': true,
          },
        ],
      });
      expect(qualificationOptions(catalog, null).map((item) => item.value), [
        'Custom',
      ]);
      expect(qualificationOptions(catalog, 'BSc').last.label, 'B.Sc');
      expect(
        qualificationOptions(catalog, 'Old qualification').last.value,
        'Old qualification',
      );
      expect(
        qualificationLabel('Custom', catalog),
        'Updated custom qualification',
      );
      expect(catalog.length, 2);
      expect(
        qualificationOptions(parseQualifications({'data': []}), null),
        isEmpty,
      );
    },
  );
  test(
    'malformed and duplicate catalogs are rejected so offline fallback can be retained',
    () {
      for (final body in [
        {},
        {
          'data': [1],
        },
        {
          'data': [
            {'value': 'OND', 'label': 'OND'},
            {'value': 'OND', 'label': 'Duplicate'},
          ],
        },
      ]) {
        expect(() => parseQualifications(body), throwsFormatException);
      }
    },
  );
}
