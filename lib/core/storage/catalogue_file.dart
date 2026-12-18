abstract interface class CatalogueFile {
  Future<String?> read();
  Future<void> write(String data);
}
