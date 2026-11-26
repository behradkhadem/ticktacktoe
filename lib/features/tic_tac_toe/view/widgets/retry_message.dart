import 'package:flutter/material.dart';

class RetryMessage extends StatelessWidget {
  const RetryMessage({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Semantics(
        liveRegion: true,
        child: Text(message, textAlign: TextAlign.center),
      ),
      TextButton(onPressed: onRetry, child: const Text('Retry')),
    ],
  );
}
