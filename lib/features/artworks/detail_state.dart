part of 'detail_screen.dart';

class _DetailState extends State<DetailScreen> {
  late Artwork _item = widget.artwork;
  late bool _stale = widget.stale;
  bool _loading = false;
  bool _linkBusy = false;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    if (!_stale) unawaited(_load());
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final item = await widget.load(_item.id);
      if (!mounted) return;
      _item = item;
      _stale = false;
    } on NoConnectionException {
      _stale = true;
    } on ApiException catch (e) {
      _error = e;
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _openLink() async {
    if (_linkBusy) return;
    setState(() => _linkBusy = true);
    bool opened;
    try {
      opened = await launchUrl(
        _item.museumLink,
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      opened = false;
    } on MissingPluginException {
      opened = false;
    }
    if (!mounted) return;
    setState(() => _linkBusy = false);
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Не удалось открыть сайт музея. Проверьте браузер.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text('№ ${_item.id}')),
      body: SafeArea(
        child: _loading
            ? const LoadingView()
            : error != null
            ? ErrorView(error: error, onRetry: _load)
            : _body(context),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final theme = Theme.of(context);
    final description = _item.thumbnail?.altText;
    final add = widget.onAdd;
    return SingleChildScrollView(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_stale) StaleBanner(label: _item.title, onRetry: _load),
                if (_item.isPublicDomain && _item.imageId != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 440),
                    child: ArtworkImage(
                      artwork: _item,
                      offline: _stale,
                      fit: BoxFit.contain,
                    ),
                  )
                else
                  Text(
                    'Изображение недоступно',
                    style: theme.textTheme.bodyMedium,
                  ),
                const SizedBox(height: 20),
                if (_item.dateDisplay case final date?)
                  Text(
                    date,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(_item.title, style: theme.textTheme.headlineLarge),
                const SizedBox(height: 8),
                Text(
                  _item.artistDisplay ?? _item.author,
                  style: theme.textTheme.bodyLarge,
                ),
                if (description != null && description.isNotEmpty) ...[
                  const Divider(height: 32),
                  Text(description, style: theme.textTheme.bodyLarge),
                ],
                const SizedBox(height: 24),
                if (add != null) ...[
                  FilledButton.icon(
                    onPressed: () => add(context, _item),
                    icon: const Icon(Icons.add),
                    label: const Text('Добавить в программу'),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: _linkBusy ? null : _openLink,
                  icon: _linkBusy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.open_in_new),
                  label: const Text('Сайт музея'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
