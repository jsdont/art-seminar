import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/storage/session_store.dart';

class DeviceSession implements SessionStore {
  static const _storage = FlutterSecureStorage();
  static const _key = 'seminar.session';

  @override
  Future<String?> readToken() => _storage.read(key: _key);

  @override
  Future<bool> hasSession() async => (await readToken())?.isNotEmpty ?? false;

  @override
  Future<void> startDemo() {
    final random = Random.secure();
    final bytes = List.generate(32, (_) => random.nextInt(256));
    return _storage.write(key: _key, value: base64Url.encode(bytes));
  }

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
