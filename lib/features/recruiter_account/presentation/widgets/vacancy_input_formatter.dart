import 'package:flutter/services.dart';

/// Number of vacancies allowed on a job post (same range as the web app).
const int kMinVacancies = 1;
const int kMaxVacancies = 100;

/// Digits only, and never more than [kMaxVacancies].
final List<TextInputFormatter> vacancyInputFormatters = [
  FilteringTextInputFormatter.digitsOnly,
  _MaxValueFormatter(kMaxVacancies),
];

class _MaxValueFormatter extends TextInputFormatter {
  const _MaxValueFormatter(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final value = int.tryParse(newValue.text);
    if (value == null || value > max) return oldValue;
    return newValue;
  }
}
