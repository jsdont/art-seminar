import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/storage/profile_store.dart';

class DeviceProfile implements ProfileStore {
  final _prefs = SharedPreferencesAsync();
  static const _key = 'seminar.profile';

  @override
  Future<Map<String, dynamic>> read() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return {};
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('profile');
    }
    final name = data['photoPath'];
    if (name is String) {
      final folder = await getApplicationDocumentsDirectory();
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
    await _prefs.setString(_key, jsonEncode(saved));
  }

  @override
  Future<String> savePhoto(String sourcePath) async {
    final folder = await getApplicationDocumentsDirectory();
    final current = (await read())['photoPath'] as String?;
    // Keep the previous image intact until the new preference is saved.
    final next = (current?.endsWith('profile-a.jpg') ?? false)
        ? 'profile-b.jpg'
        : 'profile-a.jpg';
    final file = await File(sourcePath).copy('${folder.path}/$next');
    return file.path;
  }
}
