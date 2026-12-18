import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/error_message.dart';
import 'account_repository.dart';
import 'profile.dart';

class AccountModel extends ChangeNotifier {
  AccountModel(this._repository);

  final AccountRepository _repository;
  Profile _profile = const Profile();
  bool _signedIn = false;
  bool _working = false;
  bool _expiring = false;
  String? _message;

  bool get signedIn => _signedIn;
  bool get busy => _working || _expiring;
  String? get message => _message;
  bool get darkMode => _profile.darkMode;
  String get defaultFilter => _profile.defaultFilter;
  String? get photoPath => _profile.photoPath;

  Future<void> restore() => _run(() async {
    _profile = await _repository.getProfile();
    _signedIn = await _repository.hasSession();
  });

  Future<void> signIn(String email, String password) => _run(() async {
    await _repository.signIn(email, password);
    _signedIn = true;
  });

  Future<void> signOut() => _run(() async {
    await _repository.signOut();
    _signedIn = false;
  });

  // A 401 must close the gate even during a settings write.
  Future<void> expire() async {
    if (!_signedIn || _expiring) return;
    _expiring = true;
    _signedIn = false;
    _message = 'Сессия завершена (401). Войдите снова.';
    notifyListeners();
    try {
      await _repository.signOut();
    } on Exception {
      _message = 'Сессия завершена (401). Не удалось удалить данные входа.';
    } finally {
      _expiring = false;
      notifyListeners();
    }
  }

  Future<void> setDarkMode(bool enabled) =>
      _run(() => _save(_profile.copyWith(darkMode: enabled)));

  Future<void> setPublicDomain(bool enabled) => _run(
    () => _save(
      _profile.copyWith(defaultFilter: enabled ? 'publicDomain' : 'all'),
    ),
  );

  Future<void> changePhoto(String path) => _run(() async {
    final saved = await _repository.savePhoto(path);
    await _save(_profile.copyWith(photoPath: saved));
  });

  Future<void> _save(Profile next) async {
    await _repository.saveProfile(next);
    _profile = next;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    _working = true;
    _message = null;
    notifyListeners();
    try {
      await action();
    } on UnauthorizedException {
      _message ??= 'Проверьте почту и пароль демо-аккаунта.';
    } on BadResponseException catch (e) {
      if (kDebugMode) developer.log(e.detail ?? 'profile', name: 'account');
      _message ??= 'Не удалось прочитать настройки профиля.';
    } on ApiException catch (e) {
      _message ??= errorMessage(e);
    } on Exception {
      _message ??= 'Ошибка хранилища устройства. Попробуйте ещё раз.';
    } finally {
      _working = false;
      notifyListeners();
    }
  }
}
