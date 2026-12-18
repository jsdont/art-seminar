part of 'login_screen.dart';

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(text: DemoAccountRepository.email);
  final _password = TextEditingController(text: DemoAccountRepository.password);
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_form.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    await context.read<AccountModel>().signIn(_email.text, _password.text);
  }

  void _fillDemo() {
    _email.text = DemoAccountRepository.email;
    _password.text = DemoAccountRepository.password;
    _form.currentState?.validate();
  }

  Widget _header(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.asset(
            'assets/art/16568.jpg',
            width: double.infinity,
            height: 138,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(height: 6),
        Text('Клод Моне · Кувшинки, 1906', style: theme.textTheme.bodySmall),
        const SizedBox(height: 20),
        Text(
          'Art Seminar',
          style: theme.textTheme.displaySmall?.copyWith(
            fontFamily: 'serif',
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Подберите работы для обсуждения в арт-клубе. Для входа используйте демо-аккаунт.',
        ),
      ],
    );
  }

  Widget _emailField(bool busy) {
    return TextFormField(
      controller: _email,
      enabled: !busy,
      decoration: const InputDecoration(labelText: 'Почта', errorMaxLines: 3),
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      validator: (value) {
        final valid = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
        return valid.hasMatch(value?.trim() ?? '')
            ? null
            : 'Проверьте адрес почты';
      },
    );
  }

  Widget _passwordField(bool busy) {
    return TextFormField(
      controller: _password,
      enabled: !busy,
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: 'Пароль',
        errorMaxLines: 3,
        suffixIcon: IconButton(
          tooltip: _obscure ? 'Показать пароль' : 'Скрыть пароль',
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => _submit(),
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      validator: (value) => (value ?? '').isEmpty ? 'Введите пароль' : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AccountModel>();
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 470),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _form,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _header(theme),
                    const SizedBox(height: 24),
                    _emailField(model.busy),
                    const SizedBox(height: 16),
                    _passwordField(model.busy),
                    if (model.message case final message?) ...[
                      const SizedBox(height: 12),
                      Text(
                        message,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: model.busy ? null : _submit,
                      child: model.busy
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Войти'),
                    ),
                    TextButton(
                      onPressed: model.busy ? null : _fillDemo,
                      child: const Text(
                        'Заполнить демо-данные',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
