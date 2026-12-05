import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tebyan_mobile/core/storage/secure_token_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('stores and clears only the session token', () async {
    const storage = FlutterSecureStorage();
    await storage.write(key: 'unrelated', value: 'preserve');
    final tokens = SecureTokenStore(storage);
    expect(await tokens.read(), isNull);
    await tokens.write('test-session');
    expect(await tokens.read(), 'test-session');
    await tokens.clear();
    expect(await tokens.read(), isNull);
    expect(await storage.read(key: 'unrelated'), 'preserve');
    expect(() => tokens.write(' '), throwsArgumentError);
  });
}
