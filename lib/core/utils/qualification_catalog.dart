class QualificationOption {
  final String value;
  final String label;
  final bool active;
  const QualificationOption(this.value, this.label, {this.active = true});
}

const defaultQualifications = <QualificationOption>[
  QualificationOption('BSc', 'B.Sc'),
  QualificationOption('B.Tech', 'B.Tech'),
  QualificationOption('B.A', 'B.A'),
  QualificationOption('B.Ed', 'B.Ed'),
  QualificationOption('B.Eng', 'B.Eng'),
  QualificationOption('LLB', 'LL.B'),
  QualificationOption('LLM', 'LL.M'),
  QualificationOption('M.B.A', 'M.B.A'),
  QualificationOption('MSc', 'M.Sc'),
  QualificationOption('M.Phil', 'M.Phil'),
  QualificationOption('M.Eng', 'M.Eng'),
  QualificationOption('Ph.D', 'Ph.D'),
  QualificationOption('High School', 'High School'),
  QualificationOption('College', 'College'),
  QualificationOption('Sixth Form', 'Sixth Form'),
  QualificationOption('ONC', 'ONC'),
  QualificationOption('OND', 'OND'),
  QualificationOption('HNC', 'HNC'),
  QualificationOption('HND', 'HND'),
];

List<QualificationOption> parseQualifications(dynamic body) {
  if (body is! Map || body['data'] is! List) {
    throw const FormatException('Invalid qualification catalog');
  }
  final values = <String>{};
  return (body['data'] as List).map((item) {
    if (item is! Map ||
        item['value'] is! String ||
        item['label'] is! String ||
        (item['value'] as String).isEmpty ||
        (item['label'] as String).trim().isEmpty ||
        !values.add(item['value'])) {
      throw const FormatException('Invalid qualification');
    }
    return QualificationOption(
      item['value'],
      item['label'],
      active: item['active'] != false,
    );
  }).toList();
}

String qualificationLabel(
  String? value, [
  List<QualificationOption> catalog = defaultQualifications,
]) {
  if (value == null || value.isEmpty) return '';
  String key(String text) =>
      text.replaceAll(RegExp(r'[.\s]'), '').toLowerCase();
  for (final option in catalog) {
    if (option.value == value ||
        key(option.value) == key(value) ||
        key(option.label) == key(value)) {
      return option.label;
    }
  }
  return value;
}

List<QualificationOption> qualificationOptions(
  List<QualificationOption> catalog,
  String? selected,
) {
  final options = catalog.where((item) => item.active).toList();
  if (selected != null &&
      selected.isNotEmpty &&
      !options.any((item) => item.value == selected)) {
    options.add(
      QualificationOption(selected, qualificationLabel(selected, catalog)),
    );
  }
  return options;
}
