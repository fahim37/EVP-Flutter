import 'package:flutter/material.dart';
import 'package:giveandtake/core/utils/form_validation.dart';

/// Reads the field itself so typing, pasting and prefilled edits show the same
/// count, without relying on a shared controller's previous form state.
class AboutWordCounter extends StatelessWidget {
  const AboutWordCounter({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        final count = FormValidation.wordCount(value.text);
        return Text(
          'Minimum 1 word. Maximum ${FormValidation.aboutWordLimit} words. '
          'Current: $count/${FormValidation.aboutWordLimit}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: count > FormValidation.aboutWordLimit
                ? Colors.red
                : Colors.grey.shade600,
          ),
        );
      },
    );
  }
}
