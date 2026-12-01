import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:topicos_ciudadano/core/storage/secure_storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SecureStorageService storage;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    storage = SecureStorageService();
  });

  test('initial storage has no token', () async {
    expect(await storage.readToken(), isNull);
  });

  test('token can be saved and recovered', () async {
    await storage.saveToken('test-token');

    expect(await storage.readToken(), 'test-token');
  });

  test('new token replaces previous token', () async {
    await storage.saveToken('previous-token');
    await storage.saveToken('new-token');

    expect(await storage.readToken(), 'new-token');
  });

  test('token can be deleted', () async {
    await storage.saveToken('test-token');
    await storage.deleteToken();

    expect(await storage.readToken(), isNull);
  });

  test('empty token is rejected', () async {
    await expectLater(storage.saveToken(''), throwsArgumentError);
  });

  test('deleting token preserves unrelated keys', () async {
    const plugin = FlutterSecureStorage();

    await plugin.write(key: 'unrelated_key', value: 'preserved');

    await storage.saveToken('test-token');
    await storage.deleteToken();

    expect(await plugin.read(key: 'unrelated_key'), 'preserved');
  });
}
