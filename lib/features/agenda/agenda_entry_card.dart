import 'package:flutter/material.dart';

import '../artworks/artwork.dart';
import '../artworks/artwork_image.dart';
import 'agenda_entry.dart';

class AgendaEntryCard extends StatelessWidget {
  const AgendaEntryCard({
    super.key,
    required this.entry,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
    this.onMoveUp,
    this.onMoveDown,
  });

  final AgendaEntry entry;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final slot = entry.slot;
    final art = entry.artwork;
    return Card.outlined(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _summaryRow(theme, art),
            if (slot.question case final question?) ...[
              const SizedBox(height: 10),
              Text(
                'Вопрос: $question',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 8),
            _actions(theme),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(ThemeData theme, Artwork? art) {
    final slot = entry.slot;
    final title = art?.title ?? 'Картина № ${slot.artworkId}';
    final subtitle = art == null ? 'Сведения из музея недоступны' : art.author;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _preview(theme, art),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _badge(theme, '#${slot.position}'),
                  _badge(theme, '${slot.minutes} мин'),
                  _badge(theme, slot.format.label),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontFamily: 'serif',
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: art == null
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Ведущий: ${slot.speaker}',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _preview(ThemeData theme, Artwork? art) {
    final box = art != null
        ? ArtworkImage(artwork: art)
        : ColoredBox(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Icon(
              Icons.broken_image_outlined,
              color: theme.colorScheme.error,
              semanticLabel: 'Картина недоступна',
            ),
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(width: 68, height: 68, child: box),
    );
  }

  Widget _badge(ThemeData theme, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
        ),
      ),
    );
  }

  Widget _actions(ThemeData theme) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      alignment: WrapAlignment.end,
      children: [
        IconButton(
          tooltip: 'Выше',
          onPressed: busy ? null : onMoveUp,
          icon: const Icon(Icons.arrow_upward),
        ),
        IconButton(
          tooltip: 'Ниже',
          onPressed: busy ? null : onMoveDown,
          icon: const Icon(Icons.arrow_downward),
        ),
        TextButton.icon(
          onPressed: busy ? null : onEdit,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Изменить'),
        ),
        TextButton.icon(
          onPressed: busy ? null : onDelete,
          icon: Icon(
            Icons.delete_outline,
            size: 18,
            color: theme.colorScheme.error,
          ),
          label: Text(
            'Удалить',
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ),
      ],
    );
  }
}
