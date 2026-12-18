import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../core/storage/catalogue_file.dart';

class DeviceCatalogue implements CatalogueFile {
  Future<File> _file() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/artworks.json');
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
