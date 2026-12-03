import 'package:flutter/material.dart';

class StaleBanner extends StatelessWidget {
  const StaleBanner({super.key, required this.label, required this.onRetry});
  final String label;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card.filled(
      color: colors.secondaryContainer,
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Нет сети. Сохранённая копия\n$label',
                style: TextStyle(color: colors.onSecondaryContainer),
              ),
            ),
            IconButton(
              onPressed: onRetry,
              tooltip: 'Повторить',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
      ),
    );
  }
}
