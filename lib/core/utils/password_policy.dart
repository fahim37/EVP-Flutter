/// Password rules shared by sign-up, change password and reset password.
/// Matches the web frontend: 10 to 18 characters with an uppercase letter,
/// a lowercase letter, a number and a special character.
class PasswordPolicy {
  PasswordPolicy._();

  static const int minLength = 10;
  static const int maxLength = 18;

  static const String requirementMessage =
      'Password must be between $minLength and $maxLength characters and include an '
      'uppercase letter, a lowercase letter, a number and a special character.';

  static bool isValid(String password) {
    return password.length >= minLength &&
        password.length <= maxLength &&
        RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password) &&
        RegExp(r'\d').hasMatch(password) &&
        RegExp(r'''[!@#$%^&*()_+\-=\[\]{};:'"\\|,.<>/?~]''').hasMatch(password);
  }

  static String? validate(String? password) {
    return password != null && isValid(password) ? null : requirementMessage;
  }
}
