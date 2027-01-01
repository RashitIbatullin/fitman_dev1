import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Защищённое хранилище токена доступа.
///
/// Токен не хранится в Sembast и не дублируется в `shared_preferences`.
/// На мобильных используется Keychain/Keystore, на web — защищённое
/// хранилище плагина (ограничение web описано в docs/offline-mode.md).
class TokenStore {
  const TokenStore._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  static const String _key = 'fitman_auth_token';

  static Future<String?> read() => _storage.read(key: _key);

  static Future<void> write(String token) =>
      _storage.write(key: _key, value: token);

  static Future<void> clear() => _storage.delete(key: _key);
}
