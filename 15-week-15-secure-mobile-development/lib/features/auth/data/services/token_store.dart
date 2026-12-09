import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStore {
  TokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';

  Future<void> save({required String access, required String refresh}) async {
    await _storage.write(key: _accessKey, value: access);

    await _storage.write(key: _refreshKey, value: refresh);
  }

  Future<String?> readAccess() {
    return _storage.read(key: _accessKey);
  }

  Future<String?> readRefresh() {
    return _storage.read(key: _refreshKey);
  }

  Future<void> clear() async {
    // Hapus hanya kunci sesi; aset lain (mis. ai_api_key) tidak boleh ikut
    // terhapus oleh logout.
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
