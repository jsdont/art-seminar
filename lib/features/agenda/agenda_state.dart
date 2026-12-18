part of 'agenda_screen.dart';

class _AgendaState extends State<AgendaScreen> {
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final model = context.read<AgendaModel>();
      if (!model.loaded && !model.loading) {
        unawaited(model.load());
      }
    });
  }

  Future<void> _edit(AgendaModel model, AgendaEntry entry) async {
    if (_opening || model.busy) return;
    _opening = true;
    final saved = await Navigator.of(context).push<AgendaSlot>(
      MaterialPageRoute(
        settings: const RouteSettings(name: Routes.slotForm),
        builder: (_) => SlotFormScreen(
          editing: entry.slot,
          artwork: entry.artwork,
          initialDate: entry.slot.seminarDate,
          initialPosition: entry.slot.position,
        ),
      ),
    );
    _opening = false;
    if (!mounted || saved == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Пункт № ${saved.position} сохранён')),
    );
  }

  Future<void> _confirmDelete(AgendaModel model, AgendaEntry entry) async {
    final title = entry.artwork?.title ?? 'пункт № ${entry.slot.position}';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Удалить пункт программы?'),
        content: Text('«$title» (${entry.slot.minutes} мин) будет удалён.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await model.deleteSlot(entry.slot.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AgendaModel>();
    if (model.loading && !model.loaded) return const LoadingView();
    if (model.error case final error?) {
      return ErrorView(error: error, onRetry: model.load);
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: LayoutBuilder(
          builder: (context, size) => size.maxWidth >= 600
              ? _wideLayout(context, model)
              : _narrowLayout(context, model),
        ),
      ),
    );
  }

  Widget _narrowLayout(BuildContext context, AgendaModel model) {
    final entries = model.entries;
    return RefreshIndicator(
      onRefresh: model.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        children: [
          _summaryPanel(context, model),
          const SizedBox(height: 16),
          ..._feedback(context, model),
          if (entries.isEmpty) _empty(model) else ..._cards(model, entries),
        ],
      ),
    );
  }

  Widget _wideLayout(BuildContext context, AgendaModel model) {
    final entries = model.entries;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 300,
            child: SingleChildScrollView(child: _summaryPanel(context, model)),
          ),
          const SizedBox(width: 24),
          Expanded(
            child: RefreshIndicator(
              onRefresh: model.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  ..._feedback(context, model),
                  if (entries.isEmpty)
                    _empty(model)
                  else
                    ..._cards(model, entries),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryPanel(BuildContext context, AgendaModel model) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ПЛАН ВСТРЕЧИ',
          style: theme.textTheme.labelMedium?.copyWith(
            letterSpacing: 1.7,
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text('Программа дня', style: theme.textTheme.headlineLarge),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final date in model.dates)
              ChoiceChip(
                label: Text(date),
                selected: model.selectedDate == date,
                onSelected: model.busy ? null : (_) => model.selectDate(date),
              ),
          ],
        ),
        const SizedBox(height: 14),
        TimingSummaryCard(
          date: model.selectedDate,
          timing: model.timing,
          count: model.entries.length,
        ),
      ],
    );
  }

  List<Widget> _feedback(BuildContext context, AgendaModel model) {
    final colors = Theme.of(context).colorScheme;
    return [
      if (model.busy) const LinearProgressIndicator(),
      if (model.artworksUnavailable)
        _banner(
          colors.secondaryContainer,
          colors.onSecondaryContainer,
          'Музей временно недоступен — пункты показаны по ID.',
          onRetry: model.load,
        ),
      if (model.actionError case final err?)
        _banner(
          colors.errorContainer,
          colors.onErrorContainer,
          errorMessage(err),
          onClose: model.clearActionError,
        ),
    ];
  }

  Widget _banner(
    Color bg,
    Color fg,
    String text, {
    VoidCallback? onRetry,
    VoidCallback? onClose,
  }) {
    return Card.filled(
      color: bg,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        child: Row(
          children: [
            Expanded(
              child: Text(text, style: TextStyle(color: fg)),
            ),
            if (onRetry != null)
              IconButton(
                tooltip: 'Повторить',
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
              ),
            if (onClose != null)
              IconButton(
                tooltip: 'Скрыть',
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
          ],
        ),
      ),
    );
  }

  Widget _empty(AgendaModel model) {
    return EmptyView(
      icon: Icons.event_note_outlined,
      message: 'На ${model.selectedDate} пока нет пунктов программы.',
      label: 'Выбрать работу',
      onAction: widget.onPickArtwork ?? () {},
    );
  }

  List<Widget> _cards(AgendaModel model, List<AgendaEntry> entries) {
    return [
      for (var i = 0; i < entries.length; i++) ...[
        AgendaEntryCard(
          entry: entries[i],
          busy: model.busy,
          onMoveUp: i == 0
              ? null
              : () => unawaited(model.moveSlot(entries[i].slot.id, -1)),
          onMoveDown: i == entries.length - 1
              ? null
              : () => unawaited(model.moveSlot(entries[i].slot.id, 1)),
          onEdit: () => unawaited(_edit(model, entries[i])),
          onDelete: () => unawaited(_confirmDelete(model, entries[i])),
        ),
        if (i < entries.length - 1) const SizedBox(height: 12),
      ],
    ];
  }
}
