import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/security/secret_store.dart';

/// Шифрование секретов интеграции с 1С.
///
/// Алгоритм и формат шифротекста вынесены в общий [AppSecretStore].
/// Мастер-ключ задаётся переменной окружения `INTEGRATION_1C_ENCRYPTION_KEY`
/// и никогда не сохраняется в БД.
class Integration1CSecretStore extends AppSecretStore {
  Integration1CSecretStore({
    String? masterKeyBase64,
    String? Function(String name)? envReader,
  }) : super(
         masterKeyBase64:
             masterKeyBase64 ?? AppConfig.instance.integration1CEncryptionKey,
         keyName: 'INTEGRATION_1C_ENCRYPTION_KEY',
         envReader: envReader ?? AppConfig.instance.envValue,
       );

  static bool secureEquals(String? left, String? right) =>
      AppSecretStore.secureEquals(left, right);
}
