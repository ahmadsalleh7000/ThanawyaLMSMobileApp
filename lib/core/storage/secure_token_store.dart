import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'token_store.dart';

final class SecureTokenStore implements TokenStore {
  SecureTokenStore(this._storage);
  static const _key = 'tebyan.access_token.v1';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String token) {
    if (token.trim().isEmpty) {
      throw ArgumentError('An access token must not be empty.');
    }
    return _storage.write(key: _key, value: token);
  }

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
