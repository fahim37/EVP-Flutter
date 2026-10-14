import 'package:flutter/material.dart';

class CountryLoadStatus extends StatelessWidget {
  const CountryLoadStatus({
    super.key,
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  final bool loading;
  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) return const LinearProgressIndicator();
    if (error.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(child: Text(error)),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    );
  }
}
