import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/utils/job_description_policy.dart';

void main() {
  String words(int count) => List.filled(count, 'word').join(' ');

  test('requires twenty words in both creation and editing', () {
    expect(
      JobDescriptionPolicy.validate(words(19)),
      contains('at least 20 words'),
    );
    expect(JobDescriptionPolicy.validate(words(20)), isNull);
    expect(
      JobDescriptionPolicy.validate('  \n \u00a0 '),
      'Description is required',
    );
    expect(
      JobDescriptionPolicy.validate(words(20).replaceAll(' ', '\n')),
      isNull,
    );
  });

  test('accepts 1400 visible characters and rejects 1401', () {
    final exact = words(20) + 'x' * (1400 - words(20).length);
    expect(JobDescriptionPolicy.validate(exact), isNull);
    expect(
      JobDescriptionPolicy.validate('${exact}x'),
      contains('1400 characters'),
    );
  });
}
