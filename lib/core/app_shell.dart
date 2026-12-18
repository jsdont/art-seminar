import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/account/account_model.dart';
import '../features/account/profile_screen.dart';
import '../features/agenda/agenda_model.dart';
import '../features/agenda/agenda_screen.dart';
import '../features/agenda/agenda_slot.dart';
import '../features/agenda/slot_form_screen.dart';
import '../features/artworks/artwork.dart';
import '../features/artworks/catalogue_screen.dart';
import 'api/api_exception.dart';
import 'routes.dart';
import 'widgets/error_view.dart';
import 'widgets/loading_view.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, this.onAdd});

  final void Function(BuildContext, Artwork)? onAdd;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 3, vsync: this);
  bool _opening = false;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _addFromArtwork(
    BuildContext detailContext,
    Artwork artwork,
  ) async {
    if (_opening) return;
    _opening = true;
    final agenda = detailContext.read<AgendaModel>();
    final saved = await Navigator.of(detailContext)
        .push<AgendaSlot>(_slotRoute(artwork, agenda));
    _opening = false;
    if (!mounted || saved == null || !detailContext.mounted) return;
    if (ModalRoute.of(detailContext)?.isCurrent != true) return;
    Navigator.of(detailContext).pop();
    _tabs.index = 1;
  }

  MaterialPageRoute<AgendaSlot> _slotRoute(
    Artwork artwork,
    AgendaModel agenda,
  ) {
    // Wait for the server's day and positions before suggesting the next slot.
    Future<ApiException?> prepare() async {
      await agenda.load();
      return agenda.error;
    }

    var ready = !agenda.loaded || agenda.loading || agenda.error != null
        ? prepare()
        : Future<ApiException?>.value();
    return MaterialPageRoute(
      settings: const RouteSettings(name: Routes.slotForm),
      builder: (_) => StatefulBuilder(
        builder: (_, rebuild) => FutureBuilder<ApiException?>(
          future: ready,
          builder: (_, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Scaffold(appBar: AppBar(), body: const LoadingView());
            }
            if (snapshot.data case final error?) {
              return Scaffold(
                appBar: AppBar(),
                body: ErrorView(
                  error: error,
                  onRetry: () => rebuild(() {
                    ready = prepare();
                  }),
                ),
              );
            }
            return SlotFormScreen(
              artwork: artwork,
              initialDate: agenda.selectedDate,
              initialPosition: agenda.nextPositionFor(agenda.selectedDate),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Returning from Profile should only change the list if its filter changed.
    final filter = context.select((AccountModel model) => model.defaultFilter);
    final onAdd = widget.onAdd ?? (c, a) => unawaited(_addFromArtwork(c, a));
    return ListenableBuilder(
      listenable: _tabs,
      builder: (_, _) => Scaffold(
        body: SafeArea(
          child: IndexedStack(
            index: _tabs.index,
            children: [
              CatalogueScreen(defaultFilter: filter, onAdd: onAdd),
              AgendaScreen(onPickArtwork: () => _tabs.index = 0),
              const ProfileScreen(),
            ],
          ),
        ),
        bottomNavigationBar: _navigationBar(context),
      ),
    );
  }

  Widget _navigationBar(BuildContext context) {
    return NavigationBar(
      selectedIndex: _tabs.index,
      onDestinationSelected: (index) {
        FocusScope.of(context).unfocus();
        _tabs.index = index;
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.museum_outlined),
          selectedIcon: Icon(Icons.museum),
          label: 'Каталог',
        ),
        NavigationDestination(
          icon: Icon(Icons.event_note_outlined),
          selectedIcon: Icon(Icons.event_note),
          label: 'Программа',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Профиль',
        ),
      ],
    );
  }
}
