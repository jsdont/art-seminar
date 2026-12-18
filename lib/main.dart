import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api/api_client.dart';
import 'core/app_shell.dart';
import 'core/env.dart';
import 'core/gallery_theme.dart';
import 'core/storage/device_catalogue.dart';
import 'core/storage/device_profile.dart';
import 'core/storage/device_session.dart';
import 'features/account/account_model.dart';
import 'features/account/demo_account_repository.dart';
import 'features/account/fake_account_repository.dart';
import 'features/account/login_screen.dart';
import 'features/agenda/agenda_model.dart';
import 'features/agenda/agenda_repository.dart';
import 'features/agenda/fake_agenda_repository.dart';
import 'features/agenda/http_agenda_repository.dart';
import 'features/artworks/artwork_repository.dart';
import 'features/artworks/artworks_model.dart';
import 'features/artworks/fake_artwork_repository.dart';
import 'features/artworks/http_artwork_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final session = DeviceSession();
  final profile = DeviceProfile();
  final account = AccountModel(
    Env.useFakes
        ? FakeAccountRepository(session: session, profile: profile)
        : DemoAccountRepository(session, profile),
  );
  await account.restore();
  final artworks = Env.useFakes
      ? FakeArtworkRepository()
      : HttpArtworkRepository(
          ApiClient.connect(host: Env.host, onUnauthorized: account.expire),
          DeviceCatalogue(),
        );
  final agenda = Env.useFakes
      ? FakeAgendaRepository()
      : HttpAgendaRepository(
          ApiClient.connect(
            host: Env.agendaHost,
            store: session,
            onUnauthorized: account.expire,
          ),
          path: Env.agendaPath,
        );
  runApp(ArtSeminar(account: account, artworks: artworks, agenda: agenda));
}

class ArtSeminar extends StatelessWidget {
  const ArtSeminar({
    super.key,
    required this.account,
    required this.artworks,
    this.agenda,
  });

  final AccountModel account;
  final ArtworkRepository artworks;
  final AgendaRepository? agenda;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: account,
      child: Selector<AccountModel, (bool, bool)>(
        selector: (_, model) => (model.signedIn, model.darkMode),
        builder: (_, state, _) {
          final (signedIn, dark) = state;
          // Replacing the navigator also removes protected routes after a 401.
          return MultiProvider(
            key: ValueKey(signedIn),
            providers: [
              ChangeNotifierProvider(create: (_) => ArtworksModel(artworks)),
              ChangeNotifierProvider(
                create: (_) =>
                    AgendaModel(agenda ?? FakeAgendaRepository(), artworks),
              ),
            ],
            child: MaterialApp(
              title: 'Art Seminar',
              debugShowCheckedModeBanner: false,
              theme: galleryTheme(Brightness.light),
              darkTheme: galleryTheme(Brightness.dark),
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              home: signedIn ? const AppShell() : const LoginScreen(),
            ),
          );
        },
      ),
    );
  }
}
