part of 'profile_screen.dart';

class _ProfileScreenState extends State<ProfileScreen> {
  bool _takingPhoto = false;

  Future<bool> _confirm(String message, String action) async {
    final answer = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return answer == true;
  }

  Future<void> _signOut() async {
    if (await _confirm('Выйти из аккаунта?', 'Выйти') && mounted) {
      await context.read<AccountModel>().signOut();
    }
  }

  void _notice(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> _canTakePhoto() async {
    final permission = await widget.camera.request();
    if (!mounted) return false;
    switch (permission) {
      case PermissionStatus.granted:
        return true;
      case PermissionStatus.permanentlyDenied:
        final open = await _confirm(
          'Доступ к камере заблокирован. Открыть настройки приложения?',
          'Настройки',
        );
        if (mounted && open && !(await widget.camera.openSettings())) {
          _notice('Откройте настройки телефона и разрешите доступ к камере.');
        }
      case PermissionStatus.restricted:
        _notice('На этом устройстве доступ к камере ограничен.');
      case PermissionStatus.denied:
      case PermissionStatus.limited:
      case PermissionStatus.provisional:
        _notice('Для съёмки фото разрешите доступ к камере.');
    }
    return false;
  }

  Future<void> _takePhoto() async {
    if (_takingPhoto) return;
    setState(() => _takingPhoto = true);
    try {
      if (!(await _canTakePhoto()) || !mounted) return;
      final path = await widget.camera.capture();
      if (path == null || !mounted) return;
      final model = context.read<AccountModel>();
      if (model.photoPath != null) {
        final replace = await _confirm('Заменить фото профиля?', 'Заменить');
        if (!mounted || !replace) return;
      }
      await model.changePhoto(path);
      final saved = model.photoPath;
      // The store can reuse a filename for a later photo.
      if (model.message == null && saved != null) {
        await FileImage(File(saved)).evict();
      }
    } on Exception {
      _notice('Не удалось сделать фото. Проверьте камеру и повторите.');
    } finally {
      if (mounted) setState(() => _takingPhoto = false);
    }
  }

  Widget _identity(ThemeData theme, String? path, bool busy) {
    const icon = Icon(Icons.person_outline, size: 38);
    return Column(
      children: [
        CircleAvatar(
          radius: 38,
          child: path == null
              ? icon
              : ClipOval(
                  child: Image.file(
                    File(path),
                    width: 76,
                    height: 76,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => icon,
                  ),
                ),
        ),
        const SizedBox(height: 12),
        Text(
          'Ведущий арт-клуба',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const Text(DemoAccountRepository.email, textAlign: TextAlign.center),
        TextButton.icon(
          onPressed: busy ? null : _takePhoto,
          icon: _takingPhoto
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.photo_camera_outlined),
          label: Text(path == null ? 'Сделать фото' : 'Сменить фото'),
        ),
      ],
    );
  }

  Widget _settings(AccountModel model, bool busy) {
    return Card(
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Тёмная тема'),
            value: model.darkMode,
            onChanged: busy ? null : model.setDarkMode,
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          SwitchListTile(
            title: const Text('Только общественное достояние'),
            subtitle: const Text('Фильтр поиска по умолчанию'),
            value: model.defaultFilter == 'publicDomain',
            onChanged: busy ? null : model.setPublicDomain,
          ),
        ],
      ),
    );
  }

  Widget _panels(ThemeData theme, AccountModel model, bool busy) {
    final profile = _identity(theme, model.photoPath, busy);
    final settings = _settings(model, busy);
    return LayoutBuilder(
      builder: (context, size) {
        // The scroll view already removed 20 px of padding on each side.
        if (size.maxWidth + 40 >= 600) {
          return Row(
            children: [
              Expanded(flex: 2, child: profile),
              const SizedBox(width: 20),
              Expanded(flex: 3, child: settings),
            ],
          );
        }
        return Column(
          children: [profile, const SizedBox(height: 20), settings],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final model = context.watch<AccountModel>();
    final busy = _takingPhoto || model.busy;
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Профиль', style: theme.textTheme.headlineLarge),
                const SizedBox(height: 24),
                _panels(theme, model, busy),
                if (model.busy) const LinearProgressIndicator(),
                if (model.message case final text?)
                  Text(text, style: TextStyle(color: theme.colorScheme.error)),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: busy
                      ? null
                      : () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            settings: const RouteSettings(name: Routes.about),
                            builder: (_) => const AboutScreen(),
                          ),
                        ),
                  icon: const Icon(Icons.info_outline),
                  label: const Text('О приложении'),
                ),
                TextButton(
                  onPressed: busy ? null : _signOut,
                  child: Text(
                    'Выйти',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
