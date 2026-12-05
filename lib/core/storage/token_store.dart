/// Session persistence contract. Preferences must never store credentials.
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String token);
  Future<void> clear();
}
