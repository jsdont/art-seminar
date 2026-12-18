abstract interface class ProfileStore {
  Future<Map<String, dynamic>> read();
  Future<void> write(Map<String, dynamic> data);
  Future<String> savePhoto(String sourcePath);
}
