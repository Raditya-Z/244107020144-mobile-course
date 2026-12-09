import 'package:campus_notify/features/auth/data/services/token_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({
      'access_token': 'akses-lama',
      'refresh_token': 'refresh-lama',
      'ai_api_key': 'AIzaKunciUji',
    });
  });

  test('clear hanya menghapus kunci sesi, kunci AI tetap tersimpan', () async {
    final store = TokenStore();

    await store.clear();

    const storage = FlutterSecureStorage();
    expect(await storage.read(key: 'access_token'), isNull);
    expect(await storage.read(key: 'refresh_token'), isNull);
    expect(await storage.read(key: 'ai_api_key'), 'AIzaKunciUji');
  });
}
