import 'dart:convert';

String awardProgrammeName(Map<String, dynamic> award) =>
    (award['programeName'] ?? award['programName'] ?? award['issuer'] ?? '')
        .toString();

List<String> credentialNames(dynamic value) {
  if (value is String) {
    try {
      return credentialNames(jsonDecode(value));
    } on FormatException {
      return value.trim().isEmpty ? [] : [value.trim()];
    }
  }
  if (value is! List) return [];
  return value
      .whereType<String>()
      .expand(
        (item) => item.trim().startsWith('[')
            ? credentialNames(item)
            : item.trim().isEmpty
            ? <String>[]
            : [item.trim()],
      )
      .toList();
}
