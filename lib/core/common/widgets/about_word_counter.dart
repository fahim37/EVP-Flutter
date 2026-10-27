import 'package:flutter/material.dart';
import 'package:giveandtake/core/utils/form_validation.dart';

/// Reads the field itself so typing, pasting and prefilled edits show the same
/// count, without relying on a shared controller's previous form state.
class AboutCharacterCounter extends StatelessWidget {
  const AboutCharacterCounter({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, child) {
        final count = value.text.length;
        return Text(
          '$count/${FormValidation.aboutCharacterLimit} characters',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: count > FormValidation.aboutCharacterLimit
                ? Colors.red
                : Colors.grey.shade600,
          ),
        );
      },
    );
  }
}
