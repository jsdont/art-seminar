import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/account/account_model.dart';
import '../features/account/profile_screen.dart';
import '../features/artworks/artwork.dart';
import '../features/artworks/catalogue_screen.dart';

class AppShell extends StatelessWidget {
  const AppShell({super.key, this.onAdd});

  final void Function(BuildContext, Artwork)? onAdd;

  @override
  Widget build(BuildContext context) {
    // Returning from Profile should only change the list if its filter changed.
    final filter = context.select((AccountModel model) => model.defaultFilter);
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) {
          final tabs = DefaultTabController.of(context);
          return ListenableBuilder(
            listenable: tabs,
            builder: (_, _) => Scaffold(
              body: SafeArea(
                child: IndexedStack(
                  index: tabs.index,
                  children: [
                    CatalogueScreen(defaultFilter: filter, onAdd: onAdd),
                    const ProfileScreen(),
                  ],
                ),
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: tabs.index,
                onDestinationSelected: (index) {
                  FocusScope.of(context).unfocus();
                  tabs.index = index;
                },
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.museum_outlined),
                    selectedIcon: Icon(Icons.museum),
                    label: 'Каталог',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(Icons.person),
                    label: 'Профиль',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
