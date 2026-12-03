part of 'catalogue_screen.dart';

class _CatalogueState extends State<CatalogueScreen> {
  final _input = TextEditingController();
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _applyDefault();
  }

  @override
  void didUpdateWidget(CatalogueScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.defaultFilter != widget.defaultFilter) _applyDefault();
  }

  void _applyDefault() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        context.read<ArtworksModel>().search(
          _input.text,
          publicOnly: widget.defaultFilter == 'publicDomain',
        ),
      );
    });
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _open(ArtworksModel model, Artwork item) async {
    if (_opening) return;
    _opening = true;
    FocusScope.of(context).unfocus();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        settings: const RouteSettings(name: Routes.detail),
        builder: (_) => DetailScreen(
          artwork: item,
          load: model.detail,
          stale: model.stale,
          onAdd: widget.onAdd,
        ),
      ),
    );
    _opening = false;
  }

  void _clear(ArtworksModel model, {bool reset = false}) {
    _input.clear();
    unawaited(model.search('', publicOnly: reset ? false : null));
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ArtworksModel>();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: LayoutBuilder(
          builder: (context, size) {
            return RefreshIndicator(
              onRefresh: model.refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(child: _header(model)),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    sliver: _results(model, size.maxWidth),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _header(ArtworksModel model) {
    final theme = Theme.of(context);
    final result = model.result;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ART INSTITUTE OF CHICAGO',
            style: theme.textTheme.labelMedium?.copyWith(
              letterSpacing: 1.7,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text('Коллекция', style: theme.textTheme.headlineLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _input,
            decoration: InputDecoration(
              labelText: 'Автор или название',
              hintText: 'Например, Monet',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _input.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Очистить поиск',
                      icon: const Icon(Icons.close),
                      onPressed: () => _clear(model),
                    ),
            ),
            textInputAction: TextInputAction.search,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            onChanged: model.type,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _chip(model, false),
              _chip(model, true),
              const ResultCount(),
            ],
          ),
          if (!model.loading && result != null && result.stale)
            StaleBanner(
              label:
                  '${result.query.isEmpty ? 'Подборка' : '«${result.query}»'} · ${result.publicOnly ? 'Public Domain' : 'Все'}',
              onRetry: model.refresh,
            ),
        ],
      ),
    );
  }

  Widget _chip(ArtworksModel model, bool publicOnly) => ChoiceChip(
    label: Text(publicOnly ? 'Public Domain' : 'Все'),
    selected: model.publicOnly == publicOnly,
    onSelected: model.loading
        ? null
        : (value) {
            if (value) {
              unawaited(model.search(_input.text, publicOnly: publicOnly));
            }
          },
  );

  Widget _results(ArtworksModel model, double width) {
    final error = model.error;
    if (model.loading || (model.result == null && error == null)) {
      return const SliverToBoxAdapter(
        child: Padding(padding: EdgeInsets.all(40), child: LoadingView()),
      );
    }
    if (error != null) {
      return SliverToBoxAdapter(
        child: ErrorView(error: error, onRetry: model.refresh),
      );
    }
    if (model.items.isEmpty) {
      return SliverToBoxAdapter(
        child: EmptyView(
          message: 'Работы не найдены. Попробуйте имя автора на английском.',
          label: 'Сбросить поиск',
          onAction: () => _clear(model, reset: true),
        ),
      );
    }
    Widget card(BuildContext context, int index) {
      final item = model.items[index];
      return ArtworkCard(
        item: item,
        offline: model.stale,
        onTap: () => _open(model, item),
      );
    }

    if (width < 600) {
      return SliverList.separated(
        itemCount: model.items.length,
        itemBuilder: card,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
      );
    }
    final count = width < 900 ? 2 : 3;
    final scaler = MediaQuery.textScalerOf(context);
    return SliverGrid.builder(
      itemBuilder: card,
      itemCount: model.items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: count,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        mainAxisExtent:
            width / count / 2 +
            48 +
            scaler.scale(20) * 2.9 +
            scaler.scale(14) * 1.6,
      ),
    );
  }
}
