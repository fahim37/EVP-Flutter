import 'package:html/parser.dart' as html;
import 'package:html/dom.dart' as dom;
import 'package:intl/intl.dart';

int? applicantCount(Iterable<Object?> values) {
  for (final value in values) {
    if (value is! num && value is! String) continue;
    if (value is String && !RegExp(r'^\d+$').hasMatch(value.trim())) continue;
    final count = value is num ? value : num.tryParse((value as String).trim());
    if (count != null &&
        count.isFinite &&
        count >= 0 &&
        count <= 9007199254740991 &&
        count == count.truncateToDouble()) {
      return count.toInt();
    }
  }
  return null;
}

String? applicantLabel(int? count) =>
    count == null ? null : '$count ${count == 1 ? 'applicant' : 'applicants'}';

String locationTypeLabel(Object? value) =>
    const {'onsite': 'Onsite', 'remote': 'Remote', 'hybrid': 'Hybrid'}[value
        ?.toString()
        .trim()
        .toLowerCase()] ??
    'Not specified';

String employmentTypeLabel(Object? value) =>
    const {
      'full-time': 'Full-Time',
      'part-time': 'Part-Time',
      'internship': 'Internship',
      'contract': 'Contract',
      'temporary': 'Temporary',
      'freelance': 'Freelance',
      'volunteer': 'Volunteer',
    }[value?.toString().trim().toLowerCase()] ??
    'Not specified';

DateTime? jobCardDateValue(Iterable<Object?> values) {
  for (final value in values) {
    if (value is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}(?:T.*)?$').hasMatch(value.trim())) {
      continue;
    }
    final text = value.trim();
    final parts = text.substring(0, 10).split('-').map(int.parse).toList();
    final calendar = DateTime.utc(parts[0], parts[1], parts[2]);
    if (calendar.year != parts[0] ||
        calendar.month != parts[1] ||
        calendar.day != parts[2]) {
      continue;
    }
    final date = DateTime.tryParse(text);
    if (date != null) return date;
  }
  return null;
}

String jobCardDate(DateTime? value) => value == null
    ? 'Date not provided'
    : DateFormat('d MMMM yyyy', 'en_US').format(value.toLocal());

String jobDescriptionText(String? value) {
  final document = html.parse(value ?? '');
  for (final node in document.querySelectorAll(
    'script, style, iframe, object, template',
  )) {
    node.remove();
  }
  for (final node in document.querySelectorAll('br')) {
    node.replaceWith(dom.Text('\n'));
  }
  for (final node in document.querySelectorAll(
    'p, div, li, h1, h2, h3, h4, h5, h6, blockquote',
  )) {
    node.nodes.add(dom.Text('\n'));
  }
  return (document.body?.text ?? '')
      .replaceAll(RegExp(r'[^\S\n]+'), ' ')
      .replaceAll(RegExp(r' *\n *'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
