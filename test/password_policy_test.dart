import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/utils/password_policy.dart';

void main() {
  test('rejects nine characters and accepts ten and eleven', () {
    expect(PasswordPolicy.minLength, 10);
    expect(PasswordPolicy.isValid('Abcdefg1!'), isFalse);
    expect(PasswordPolicy.isValid('Abcdefgh1!'), isTrue);
    expect(PasswordPolicy.isValid('Abcdefghi1!'), isTrue);
  });

  test('accepts eighteen characters and rejects nineteen', () {
    expect(PasswordPolicy.maxLength, 18);
    expect(PasswordPolicy.isValid('Abcdefghijklmnop1!'), isTrue);
    expect(PasswordPolicy.isValid('Abcdefghijklmnopq1!'), isFalse);
    expect(PasswordPolicy.validate('Abcdefghijklmnopq1!'),
        PasswordPolicy.requirementMessage);
  });

  test('preserves all character requirements', () {
    for (final password in ['abcdefgh1!', 'ABCDEFGH1!', 'Abcdefghi!', 'Abcdefghi1']) {
      expect(PasswordPolicy.isValid(password), isFalse);
    }
    for (final special in '''!@#\$%^&*()_+-=[]{};:'"\\|,.<>/?~'''.split('')) {
      expect(PasswordPolicy.isValid('Abcdefgh1$special'), isTrue);
    }
  });

  test('signup validator uses the shared policy and message', () {
    expect(PasswordPolicy.validate(null), PasswordPolicy.requirementMessage);
    expect(PasswordPolicy.validate('Abcdefg1!'), PasswordPolicy.requirementMessage);
    expect(PasswordPolicy.validate('Abcdefgh1!'), isNull);
  });
}
