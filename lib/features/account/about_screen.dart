import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/env.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Widget _line(ThemeData theme, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.labelMedium),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }

  Widget _version(ThemeData theme) {
    return FutureBuilder<PackageInfo>(
      future: PackageInfo.fromPlatform(),
      builder: (context, snapshot) {
        final info = snapshot.data;
        if (info != null) {
          return _line(
            theme,
            'Версия и сборка',
            '${info.version} (${info.buildNumber})',
          );
        }
        if (snapshot.hasError) {
          return const Text('Не удалось определить версию.');
        }
        return const LinearProgressIndicator();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const mode = kReleaseMode
        ? 'release'
        : kProfileMode
        ? 'profile'
        : 'debug';
    return Scaffold(
      appBar: AppBar(title: const Text('О приложении')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Art Seminar', style: theme.textTheme.headlineLarge),
                  const SizedBox(height: 8),
                  const Text(
                    'Произведения из коллекции Чикагского института искусств для встреч арт-клуба.',
                  ),
                  const Divider(height: 32),
                  _version(theme),
                  _line(theme, 'Режим сборки', mode),
                  _line(theme, 'Окружение', Env.name),
                  _line(
                    theme,
                    'Источник данных',
                    Env.useFakes ? 'Демо без сети' : 'Каталог музея',
                  ),
                  _line(theme, 'Адрес API музея', Env.host),
                  _line(
                    theme,
                    'Адрес API программы',
                    Env.agendaHost.isEmpty ? 'Не настроен' : Env.agendaHost,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => showLicensePage(
                      context: context,
                      applicationName: 'Art Seminar',
                    ),
                    child: const Text('Лицензии'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
