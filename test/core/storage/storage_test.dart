import 'dart:convert';
import 'dart:io';

import 'package:art_seminar/core/storage/device_catalogue.dart';
import 'package:art_seminar/core/storage/device_profile.dart';
import 'package:art_seminar/core/storage/device_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('art_seminar_storage_');
  });

  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test(
    'DeviceCatalogue returns null when missing and writes atomically',
    () async {
      final catalogue = DeviceCatalogue(documentsDir: () async => tempDir);
      expect(await catalogue.read(), isNull);

      await catalogue.write('{"data":[{"id":16568}]}');
      expect(await catalogue.read(), '{"data":[{"id":16568}]}');
      expect(
        await File('${tempDir.path}/${DeviceCatalogue.fileName}.pending')
            .exists(),
        isFalse,
      );

      await catalogue.write('{"data":[{"id":28560}]}');
      expect(await catalogue.read(), '{"data":[{"id":28560}]}');
    },
  );

  test(
    'DeviceProfile stores filename only, resolves path, alternates photos',
    () async {
      final store = <String, String>{};
      final profile = DeviceProfile(
        getString: (k) async => store[k],
        setString: (k, v) async => store[k] = v,
        documentsDir: () async => tempDir,
      );

      expect(await profile.read(), isEmpty);

      store[DeviceProfile.storageKey] = '["not-a-map"]';
      await expectLater(profile.read(), throwsFormatException);
      store.remove(DeviceProfile.storageKey);

      final src = File('${tempDir.path}/camera_capture.jpg');
      await src.writeAsBytes([1, 2, 3]);

      final firstSaved = await profile.savePhoto(src.path);
      expect(firstSaved, '${tempDir.path}/profile-a.jpg');
      await profile.write({'darkMode': true, 'photoPath': firstSaved});

      final encoded = jsonDecode(store[DeviceProfile.storageKey] ?? '') as Map;
      expect(encoded['photoPath'], 'profile-a.jpg');

      final restored = await profile.read();
      expect(restored['darkMode'], true);
      expect(restored['photoPath'], '${tempDir.path}/profile-a.jpg');

      final secondSaved = await profile.savePhoto(src.path);
      expect(secondSaved, '${tempDir.path}/profile-b.jpg');
      await profile.write({'darkMode': true, 'photoPath': secondSaved});

      await File(secondSaved).delete();
      final afterDelete = await profile.read();
      expect(afterDelete['photoPath'], isNull);
    },
  );

  test('DeviceSession generates a random token under seminar.session and clears it', () async {
    final secure = <String, String>{};
    final session = DeviceSession(
      read: (k) async => secure[k],
      write: (k, v) async => secure[k] = v,
      delete: (k) async => secure.remove(k),
    );

    expect(await session.hasSession(), isFalse);
    expect(await session.readToken(), isNull);

    await session.startDemo();
    expect(await session.hasSession(), isTrue);
    final token = await session.readToken();
    expect(token, isNotNull);
    expect(token, isNotEmpty);
    expect(secure.containsKey(DeviceSession.storageKey), isTrue);

    await session.clear();
    expect(await session.hasSession(), isFalse);
    expect(await session.readToken(), isNull);
  });
}
