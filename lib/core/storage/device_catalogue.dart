import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'catalogue_file.dart';

class DeviceCatalogue implements CatalogueFile {
  DeviceCatalogue({Future<Directory> Function()? documentsDir})
    : _documentsDir = documentsDir ?? getApplicationDocumentsDirectory;

  static const fileName = 'artworks.json';
  final Future<Directory> Function() _documentsDir;

  Future<File> _file() async {
    final directory = await _documentsDir();
    return File('${directory.path}/$fileName');
  }

  @override
  Future<String?> read() async {
    final file = await _file();
    return await file.exists() ? await file.readAsString() : null;
  }

  @override
  Future<void> write(String data) async {
    final file = await _file();
    final pending = File('${file.path}.pending');
    await pending.writeAsString(data, flush: true);
    await pending.rename(file.path);
  }
}
