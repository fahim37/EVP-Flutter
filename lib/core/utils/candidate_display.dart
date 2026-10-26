final candidateSalutation = RegExp(
  r'^\s*(?:mr|mrs|ms|miss|mx|mister|dr|doctor|prof|professor|sir|dame|rev|reverend|madam)\.?\s*$',
  caseSensitive: false,
);

String? candidateHeadline(Object? value) {
  if (value is! String) return null;
  final text = value.trim();
  return text.isNotEmpty && !candidateSalutation.hasMatch(text) ? text : null;
}

String candidateName(String? firstName, String? lastName) => [
  firstName,
  lastName,
].whereType<String>().map((v) => v.trim()).where((v) => v.isNotEmpty).join(' ');
