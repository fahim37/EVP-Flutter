/// Shared ordering for saved profile histories on Android and iOS.
enum HistoryKind { experience, education, award }

DateTime? parseHistoryDate(dynamic value) {
  if (value is DateTime) return value.toUtc();
  if (value is! String && value is! num) return null;
  final text = value.toString().trim();
  final monthYear = RegExp(r'^(\d{1,2})/(\d{4})$').firstMatch(text);
  final iso = RegExp(
    r'^(\d{4})(?:-(\d{2})(?:-(\d{2})(?:T.*)?)?)?$',
  ).firstMatch(text);
  if (monthYear == null && iso == null) return null;
  final year = int.parse(monthYear?.group(2) ?? iso!.group(1)!);
  final month = int.parse(monthYear?.group(1) ?? iso?.group(2) ?? '1');
  final day = int.parse(iso?.group(3) ?? '1');
  if (year < 1000 || month < 1 || month > 12 || day < 1 || day > 31) {
    return null;
  }
  final date = DateTime.utc(year, month, day);
  if (date.year != year || date.month != month || date.day != day) return null;
  return text.contains('T') ? DateTime.tryParse(text)?.toUtc() : date;
}

bool _ongoing(dynamic value) =>
    value is String &&
    RegExp(
      r'^(present|current|currently|ongoing|now)$',
      caseSensitive: false,
    ).hasMatch(value.trim());
bool _missing(dynamic value) =>
    value == null || (value is String && value.trim().isEmpty);

List<num> _historyKey(dynamic value, HistoryKind kind) {
  final row = value is Map ? value : const {};
  num? timestamp(dynamic date) =>
      parseHistoryDate(date)?.millisecondsSinceEpoch;
  if (kind == HistoryKind.award) {
    final dates = [
      row['programeDate'],
      row['programDate'],
      row['awardDate'],
      row['date'],
      row['year'],
    ];
    return [
      dates.map(timestamp).whereType<num>().firstOrNull ??
          double.negativeInfinity,
      double.negativeInfinity,
    ];
  }
  final start = timestamp(row['startDate']);
  final endValue = kind == HistoryKind.experience
      ? row['endDate']
      : row['graduationDate'];
  final end = timestamp(endValue);
  final flags = kind == HistoryKind.experience
      ? [row['currentlyWorking'], row['presentlyWorkHere'], row['isCurrent']]
      : [
          row['currentlyStudying'],
          row['presentlyAttendHere'],
          row['isCurrent'],
        ];
  final explicit = flags.whereType<bool>().firstOrNull;
  final current =
      explicit == true ||
      (explicit != false &&
          (_ongoing(endValue) || (start != null && _missing(endValue))));
  return [
    current ? double.infinity : end ?? start ?? double.negativeInfinity,
    start ?? double.negativeInfinity,
  ];
}

List<dynamic> sortHistoryEntries(List<dynamic> items, HistoryKind kind) {
  final entries = items
      .asMap()
      .entries
      .map(
        (entry) => (
          item: entry.value,
          index: entry.key,
          key: _historyKey(entry.value, kind),
        ),
      )
      .toList();
  entries.sort((a, b) {
    for (var index = 0; index < a.key.length; index++) {
      if (a.key[index] != b.key[index]) {
        return b.key[index].compareTo(a.key[index]);
      }
    }
    return a.index.compareTo(b.index);
  });
  return entries.map((entry) => entry.item).toList();
}

bool isCurrentHistoryEntry(Map<String, dynamic> row, HistoryKind kind) =>
    _historyKey(row, kind).first == double.infinity;

/// Copy the response; retain record IDs and leave the caller's lists untouched.
Map<String, dynamic> orderedProfileData(Map<String, dynamic> json) {
  const kinds = {
    'experiences': HistoryKind.experience,
    'experience': HistoryKind.experience,
    'education': HistoryKind.education,
    'educationList': HistoryKind.education,
    'awardsAndHonors': HistoryKind.award,
    'awardsAndHonor': HistoryKind.award,
    'honors': HistoryKind.award,
  };
  return {
    ...json,
    for (final entry in kinds.entries)
      if (json[entry.key] is List)
        entry.key: sortHistoryEntries(json[entry.key] as List, entry.value),
  };
}
