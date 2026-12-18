import 'package:flutter/material.dart';

import 'agenda_entry.dart';

class TimingSummaryCard extends StatelessWidget {
  const TimingSummaryCard({
    super.key,
    required this.date,
    required this.timing,
    required this.count,
  });

  final String date;
  final AgendaTiming timing;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final over = timing.isOvertime;
    final bg = over ? colors.errorContainer : colors.primaryContainer;
    final fg = over ? colors.onErrorContainer : colors.onPrimaryContainer;
    final progress = (timing.totalMinutes / AgendaTiming.limitMinutes).clamp(
      0.0,
      1.0,
    );
    final status = over
        ? 'Перерасход ${timing.overtimeMinutes} мин'
        : 'Осталось ${timing.remainingMinutes} мин';
    return Card.filled(
      color: bg,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _topRow(theme, fg),
            const SizedBox(height: 8),
            Text(
              '${timing.totalMinutes} из ${AgendaTiming.limitMinutes} мин',
              style: theme.textTheme.headlineSmall?.copyWith(color: fg),
            ),
            const SizedBox(height: 4),
            Text(
              status,
              style: theme.textTheme.titleSmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                color: over ? colors.error : colors.primary,
                backgroundColor: colors.surface.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topRow(ThemeData theme, Color fg) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Text(
          'Занятие $date',
          style: theme.textTheme.labelLarge?.copyWith(color: fg),
        ),
        Text(
          'Пунктов: $count',
          style: theme.textTheme.labelMedium?.copyWith(color: fg),
        ),
      ],
    );
  }
}
