import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile_store.dart';

class DeviceProfile implements ProfileStore {
  DeviceProfile({
    Future<String?> Function(String key)? getString,
    Future<void> Function(String key, String value)? setString,
    Future<Directory> Function()? documentsDir,
  }) : _getString = getString ?? _prefs.getString,
       _setString = setString ?? _prefs.setString,
       _documentsDir = documentsDir ?? getApplicationDocumentsDirectory;

  static final _prefs = SharedPreferencesAsync();
  static const storageKey = 'seminar.profile';

  final Future<String?> Function(String key) _getString;
  final Future<void> Function(String key, String value) _setString;
  final Future<Directory> Function() _documentsDir;

  @override
  Future<Map<String, dynamic>> read() async {
    final raw = await _getString(storageKey);
    if (raw == null) return {};
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('profile');
    }
    final name = data['photoPath'];
    if (name is String) {
      final folder = await _documentsDir();
      final photo = File('${folder.path}/${name.split('/').last}');
      data['photoPath'] = await photo.exists() ? photo.path : null;
    }
    return data;
  }

  @override
  Future<void> write(Map<String, dynamic> data) async {
    final path = data['photoPath'] as String?;
    // The container path can change on iOS. Store only the filename.
    final saved = {...data, 'photoPath': path?.split('/').last};
    await _setString(storageKey, jsonEncode(saved));
  }

  @override
  Future<String> savePhoto(String sourcePath) async {
    final folder = await _documentsDir();
    final current = (await read())['photoPath'] as String?;
    // Keep the previous image intact until the new preference is saved.
    final next = (current?.endsWith('profile-a.jpg') ?? false)
        ? 'profile-b.jpg'
        : 'profile-a.jpg';
    final file = await File(sourcePath).copy('${folder.path}/$next');
    return file.path;
  }
}
