part of 'slot_form_screen.dart';

class _SlotFormState extends State<SlotFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _date;
  late final TextEditingController _position;
  late final TextEditingController _speaker;
  late final TextEditingController _minutes;
  late final TextEditingController _question;
  late SlotFormat _format;
  late final String _initDate;
  late final String _initPosition;
  late final String _initSpeaker;
  late final String _initMinutes;
  late final String _initQuestion;
  late final SlotFormat _initFormat;
  bool _saving = false;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    final edit = widget.editing;
    _initDate = edit?.seminarDate ?? widget.initialDate;
    _initPosition = '${edit?.position ?? widget.initialPosition}';
    _initSpeaker = edit?.speaker ?? '';
    _initMinutes = '${edit?.minutes ?? 15}';
    _initQuestion = edit?.question ?? '';
    _initFormat = edit?.format ?? SlotFormat.discussion;

    _date = TextEditingController(text: _initDate);
    _position = TextEditingController(text: _initPosition);
    _speaker = TextEditingController(text: _initSpeaker);
    _minutes = TextEditingController(text: _initMinutes);
    _question = TextEditingController(text: _initQuestion);
    _format = _initFormat;
  }

  @override
  void dispose() {
    _date.dispose();
    _position.dispose();
    _speaker.dispose();
    _minutes.dispose();
    _question.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _date.text.trim() != _initDate ||
      _position.text.trim() != _initPosition ||
      _speaker.text.trim() != _initSpeaker ||
      _minutes.text.trim() != _initMinutes ||
      _question.text.trim() != _initQuestion ||
      _format != _initFormat;

  Future<void> _pickDate() async {
    final parsed = DateTime.tryParse(_date.text.trim());
    final initial = parsed ?? DateTime(2026, 12, 14);
    final chosen = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
    );
    if (chosen != null && mounted) {
      final y = chosen.year.toString().padLeft(4, '0');
      final m = chosen.month.toString().padLeft(2, '0');
      final d = chosen.day.toString().padLeft(2, '0');
      setState(() => _date.text = '$y-$m-$d');
    }
  }

  Future<void> _confirmDiscard() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Выйти без сохранения?'),
        content: const Text('Несохранённые изменения будут потеряны.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Остаться'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop(false);
    }
  }

  Future<void> _submit() async {
    if (_saving || _form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    final model = context.read<AgendaModel>();
    final editing = widget.editing;
    final artworkId = editing?.artworkId ?? widget.artwork?.id ?? 0;
    final questionText = _question.text.trim();
    final draft = AgendaSlot(
      id: editing?.id ?? '',
      artworkId: artworkId,
      seminarDate: _date.text.trim(),
      position: int.parse(_position.text.trim()),
      speaker: _speaker.text.trim(),
      minutes: int.parse(_minutes.text.trim()),
      format: _format,
      question: questionText.isEmpty ? null : questionText,
    );
    final ok = editing == null
        ? await model.createSlot(draft)
        : await model.updateSlot(draft);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = model.actionError;
      });
    }
  }

  String? _validateDate(String? value) {
    final text = value?.trim() ?? '';
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
      return 'Формат ГГГГ-ММ-ДД';
    }
    if (DateTime.tryParse(text) == null) return 'Неверная дата';
    return null;
  }

  String? _validateInt(String? value, int min, int max, String label) {
    final n = int.tryParse(value?.trim() ?? '');
    if (n == null || n < min || n > max) {
      return '$label: от $min до $max';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.editing;
    return PopScope(
      canPop: !_dirty || _saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmDiscard());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(editing == null ? 'Новый пункт' : 'Правка пункта'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _formBody(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formBody(BuildContext context) {
    final theme = Theme.of(context);
    final art = widget.artwork;
    final artId = widget.editing?.artworkId ?? art?.id;
    final title = art?.title ?? 'Картина № ${artId ?? '—'}';
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, size) {
        final sideBySide = size.maxWidth >= 460 && scale <= 1.3;
        return Form(
          key: _form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              if (art != null) ...[
                const SizedBox(height: 2),
                Text(art.author, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 16),
              _pair(sideBySide, _dateField(), _positionField()),
              const SizedBox(height: 14),
              _speakerField(),
              const SizedBox(height: 14),
              _pair(sideBySide, _minutesField(), _formatField()),
              const SizedBox(height: 14),
              _questionField(),
              if (_error case final error?) ...[
                const SizedBox(height: 12),
                Text(
                  errorMessage(error),
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ],
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Сохранить'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _pair(bool sideBySide, Widget first, Widget second) {
    if (!sideBySide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [first, const SizedBox(height: 14), second],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: first),
        const SizedBox(width: 12),
        Expanded(child: second),
      ],
    );
  }

  Widget _dateField() {
    return TextFormField(
      controller: _date,
      enabled: !_saving,
      decoration: InputDecoration(
        labelText: 'Дата',
        errorMaxLines: 2,
        suffixIcon: IconButton(
          tooltip: 'Выбрать дату',
          onPressed: _saving ? null : _pickDate,
          icon: const Icon(Icons.calendar_today_outlined),
        ),
      ),
      textInputAction: TextInputAction.next,
      onChanged: (_) => setState(() {}),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      validator: _validateDate,
    );
  }

  Widget _positionField() {
    return TextFormField(
      controller: _position,
      enabled: !_saving,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(labelText: 'Позиция', errorMaxLines: 2),
      textInputAction: TextInputAction.next,
      onChanged: (_) => setState(() {}),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      validator: (v) => _validateInt(v, 1, 99, 'Позиция'),
    );
  }

  Widget _speakerField() {
    return TextFormField(
      controller: _speaker,
      enabled: !_saving,
      decoration: const InputDecoration(
        labelText: 'Ведущий обсуждения',
        errorMaxLines: 2,
      ),
      textInputAction: TextInputAction.next,
      onChanged: (_) => setState(() {}),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      validator: (v) =>
          (v?.trim().length ?? 0) < 2 ? 'Укажите имя (от 2 символов)' : null,
    );
  }

  Widget _minutesField() {
    return TextFormField(
      controller: _minutes,
      enabled: !_saving,
      keyboardType: TextInputType.number,
      decoration: const InputDecoration(labelText: 'Минуты', errorMaxLines: 2),
      textInputAction: TextInputAction.next,
      onChanged: (_) => setState(() {}),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      validator: (v) => _validateInt(v, 1, 180, 'Минуты'),
    );
  }

  Widget _formatField() {
    return DropdownButtonFormField<SlotFormat>(
      initialValue: _format,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Формат'),
      items: [
        for (final fmt in SlotFormat.values)
          DropdownMenuItem(value: fmt, child: Text(fmt.label)),
      ],
      onChanged: _saving
          ? null
          : (value) {
              if (value != null) setState(() => _format = value);
            },
    );
  }

  Widget _questionField() {
    return TextFormField(
      controller: _question,
      enabled: !_saving,
      minLines: 2,
      maxLines: 3,
      decoration: const InputDecoration(
        labelText: 'Вопрос к обсуждению (необязательно)',
      ),
      textInputAction: TextInputAction.done,
      onChanged: (_) => setState(() {}),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
    );
  }
}
