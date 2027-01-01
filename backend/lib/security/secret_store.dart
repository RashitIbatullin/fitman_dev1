import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// Общий AES-256-GCM secret store для внешних интеграций и каналов.
///
/// Мастер-ключ (32 байта, base64) задаётся переменной окружения и не
/// сохраняется в БД. В БД попадает только шифротекст формата
/// `v1:<nonce base64>:<ciphertext+tag base64>`.
class AppSecretStore {
  AppSecretStore({
    required String? masterKeyBase64,
    required String keyName,
    String? Function(String name)? envReader,
  }) : _envReader = envReader,
       _keyName = keyName,
       _key = decodeKey(masterKeyBase64 ?? '');

  final String? Function(String name)? _envReader;
  final String _keyName;
  final Uint8List? _key;

  bool get canEncrypt => _key != null;

  String? envValue(String name) {
    final normalized = name.trim();
    if (normalized.isEmpty) return null;
    final value = _envReader?.call(normalized);
    return value == null || value.isEmpty ? null : value;
  }

  static Uint8List? decodeKey(String value) {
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
      throw StateError('Не задан $_keyName (base64, 32 байта)');
    }
    final nonce = Uint8List.fromList(
      List<int>.generate(12, (_) => Random.secure().nextInt(256)),
    );
    final cipher = GCMBlockCipher(AESEngine())
      ..init(true, AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)));
    final encrypted = cipher.process(
      Uint8List.fromList(utf8.encode(plaintext)),
    );
    return 'v1:${base64Encode(nonce)}:${base64Encode(encrypted)}';
  }

  Future<String> decrypt(String payload) async {
    final key = _key;
    if (key == null) {
      throw StateError('Не задан $_keyName (base64, 32 байта)');
    }
    final parts = payload.split(':');
    if (parts.length != 3 || parts.first != 'v1') {
      throw const FormatException('Неизвестный формат шифротекста секрета');
    }
    final nonce = base64Decode(parts[1]);
    final data = base64Decode(parts[2]);
    final cipher = GCMBlockCipher(
      AESEngine(),
    )..init(false, AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)));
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
