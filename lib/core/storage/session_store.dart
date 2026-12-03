abstract interface class SessionStore {
  Future<bool> hasSession();
  Future<String?> readToken();
  Future<void> startDemo();
  Future<void> clear();
}
