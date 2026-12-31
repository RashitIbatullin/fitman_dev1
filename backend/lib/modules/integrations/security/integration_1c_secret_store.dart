import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:fitman_backend/config/app_config.dart';
import 'package:pointycastle/export.dart';

/// Шифрование секретов интеграции с 1С.
///
/// В БД попадает только AES-256-GCM шифротекст формата
/// `v1:<nonce base64>:<ciphertext+tag base64>`. Мастер-ключ (32 байта,
/// base64) задаётся переменной окружения `INTEGRATION_1C_ENCRYPTION_KEY`
/// и никогда не сохраняется в БД. Без ключа сохранение нового секрета
/// отклоняется; уже сохранённые секреты расшифровать невозможно.
///
/// Альтернативный режим — ссылка на переменную окружения
/// (`credentialEnvVar`): тогда в БД нет даже шифротекста.
class Integration1CSecretStore {
  Integration1CSecretStore({
    String? masterKeyBase64,
    String? Function(String name)? envReader,
  })  : _envReader = envReader ?? AppConfig.instance.envValue,
        _key = _decodeKey(masterKeyBase64 ?? AppConfig.instance.integration1CEncryptionKey);

  final String? Function(String name) _envReader;
  final Uint8List? _key;

  bool get canEncrypt => _key != null;

  String? envValue(String name) {
    final normalized = name.trim();
    if (normalized.isEmpty) return null;
    final value = _envReader(normalized);
    return value == null || value.isEmpty ? null : value;
  }

  static Uint8List? _decodeKey(String value) {
    if (value.trim().isEmpty) return null;
    try {
      final bytes = base64Decode(value.trim());
      if (bytes.length != 32) return null;
      return Uint8List.fromList(bytes);
    } catch (_) {
      return null;
    }
  }

  Future<String> encrypt(String plaintext) async {
    final key = _key;
    if (key == null) {
      throw StateError(
        'Не задан INTEGRATION_1C_ENCRYPTION_KEY (base64, 32 байта)',
      );
    }
    final nonce = Uint8List.fromList(
      List<int>.generate(12, (_) => Random.secure().nextInt(256)),
    );
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)),
      );
    final encrypted = cipher.process(
      Uint8List.fromList(utf8.encode(plaintext)),
    );
    return 'v1:${base64Encode(nonce)}:${base64Encode(encrypted)}';
  }

  Future<String> decrypt(String payload) async {
    final key = _key;
    if (key == null) {
      throw StateError(
        'Не задан INTEGRATION_1C_ENCRYPTION_KEY (base64, 32 байта)',
      );
    }
    final parts = payload.split(':');
    if (parts.length != 3 || parts.first != 'v1') {
      throw const FormatException('Неизвестный формат шифротекста секрета');
    }
    final nonce = base64Decode(parts[1]);
    final data = base64Decode(parts[2]);
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        false,
        AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)),
      );
    final plain = cipher.process(Uint8List.fromList(data));
    return utf8.decode(plain);
  }

  /// Безопасное сравнение строк без раннего выхода по длине.
  static bool secureEquals(String? left, String? right) {
    if (left == null || right == null) return false;
    final a = utf8.encode(left);
    final b = utf8.encode(right);
    var diff = a.length ^ b.length;
    final length = a.length > b.length ? a.length : b.length;
    for (var i = 0; i < length; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      diff |= x ^ y;
    }
    return diff == 0;
  }
}
