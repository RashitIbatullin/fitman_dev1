import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/security/secret_store.dart';

/// Шифрование секретов каналов уведомлений.
///
/// Использует отдельную переменную `NOTIFICATION_ENCRYPTION_KEY`
/// (base64, 32 байта). Для совместимости существующих установок допускается
/// fallback на `INTEGRATION_1C_ENCRYPTION_KEY`: ключ не хранится в БД и не
/// возвращается через API.
class NotificationSecretStore extends AppSecretStore {
  NotificationSecretStore({
    String? masterKeyBase64,
    String? Function(String name)? envReader,
  }) : super(
         masterKeyBase64:
             masterKeyBase64 ??
             _env(envReader, 'NOTIFICATION_ENCRYPTION_KEY') ??
             AppConfig.instance.integration1CEncryptionKey,
         keyName: 'NOTIFICATION_ENCRYPTION_KEY',
         envReader: envReader ?? AppConfig.instance.envValue,
       );

  static String? _env(String? Function(String name)? reader, String name) {
    if (reader != null) return reader(name);
    return AppConfig.instance.envValue(name);
  }
}
