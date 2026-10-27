/// Limits for the visible text in both job creation and editing.
class JobDescriptionPolicy {
  JobDescriptionPolicy._();

  static const minWords = 20;
  static const maxCharacters = 1400;

  static String? validate(String plainText) {
    final text = plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return 'Description is required';
    if (text.split(RegExp(r'\s+')).length < minWords) {
      return 'Job description must have at least $minWords words';
    }
    if (text.length > maxCharacters) {
      return 'Job description must not exceed $maxCharacters characters';
    }
    return null;
  }
}
