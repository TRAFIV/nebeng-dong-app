import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Tempat menyimpan token login yang dikirim server.
///
/// [ApiClient] membacanya untuk header `Authorization`; alur Login yang
/// menyimpan dan menghapusnya.
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> save(String token);
  Future<void> clear();
}

/// Untuk tes: token hanya ada selama objek hidup.
class MemoryTokenStore implements TokenStore {
  MemoryTokenStore([this._token]);
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> save(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}

/// Token tetap tersimpan setelah aplikasi ditutup, terenkripsi dengan kunci di
/// Android Keystore.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore();
  static const _key = 'auth_token';
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } on PlatformException {
      // Kunci HP berubah (mis. data dipulihkan): minta masuk lagi.
      await clear();
      return null;
    }
  }

  @override
  Future<void> save(String token) => _storage.write(key: _key, value: token);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}
