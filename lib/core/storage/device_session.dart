import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'session_store.dart';

class DeviceSession implements SessionStore {
  DeviceSession({
    Future<String?> Function(String key)? read,
    Future<void> Function(String key, String value)? write,
    Future<void> Function(String key)? delete,
  }) : _read = read ?? _defaultRead,
       _write = write ?? _defaultWrite,
       _delete = delete ?? _defaultDelete;

  static const _storage = FlutterSecureStorage();
  static const storageKey = 'seminar.session';

  static Future<String?> _defaultRead(String key) => _storage.read(key: key);
  static Future<void> _defaultWrite(String key, String value) =>
      _storage.write(key: key, value: value);
  static Future<void> _defaultDelete(String key) => _storage.delete(key: key);

  final Future<String?> Function(String key) _read;
  final Future<void> Function(String key, String value) _write;
  final Future<void> Function(String key) _delete;

  @override
  Future<String?> readToken() => _read(storageKey);

  @override
  Future<bool> hasSession() async => (await readToken())?.isNotEmpty ?? false;

  @override
  Future<void> startDemo() {
    final random = Random.secure();
    final bytes = List.generate(32, (_) => random.nextInt(256));
    return _write(storageKey, base64Url.encode(bytes));
  }

  @override
  Future<void> clear() => _delete(storageKey);
}
