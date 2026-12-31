import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/integrations/repositories/integration_1c_repository.dart';
import 'package:fitman_backend/modules/integrations/security/integration_1c_secret_store.dart';
import 'package:fitman_common/fitman_common.dart';

/// Секреты подключения, разрешённые в памяти на время запроса.
class Integration1CCredentials {
  const Integration1CCredentials({
    this.apiKey,
    this.username,
    this.password,
  });

  final String? apiKey;
  final String? username;
  final String? password;
}

/// Профиль и его секреты. Наружу не сериализуется.
class Integration1CResolvedProfile {
  const Integration1CResolvedProfile({
    required this.settings,
    required this.credentials,
    this.credentialError,
  });

  final Integration1CSettings settings;
  final Integration1CCredentials credentials;
  final String? credentialError;
}

/// Разрешает настройки и секрет: шифротекст имеет приоритет над env-ссылкой.
class Integration1CProfileResolver {
  Integration1CProfileResolver({
    required Integration1CRepository repository,
    required Integration1CSecretStore secretStore,
  })  : _repository = repository,
        _secretStore = secretStore;

  final Integration1CRepository _repository;
  final Integration1CSecretStore _secretStore;

  Future<Integration1CResolvedProfile> resolve(String? profileId) async {
    final stored = profileId != null && profileId.isNotEmpty
        ? await _repository.getStoredSettings(profileId)
        : await _repository.getActiveStoredSettings();
    if (stored == null) {
      throw const NotFoundException('Профиль интеграции с 1С не найден');
    }
    final settings = _withActualSecretState(stored.settings, stored);
    final baseCredentials = Integration1CCredentials(
      username: settings.username,
    );
    if (settings.authType == Integration1CAuthType.none) {
      return Integration1CResolvedProfile(
        settings: settings,
        credentials: baseCredentials,
      );
    }

    String? error;
    var resolved = baseCredentials;
    if (stored.credentialsEncrypted != null &&
        stored.credentialsEncrypted!.isNotEmpty) {
      if (!_secretStore.canEncrypt) {
        error = 'Не задан мастер-ключ INTEGRATION_1C_ENCRYPTION_KEY';
      } else {
        try {
          final raw = await _secretStore.decrypt(stored.credentialsEncrypted!);
          final decoded = jsonDecode(raw);
          if (decoded is! Map) {
            error = 'Повреждён формат сохранённого секрета';
          } else {
            resolved = _parseCredentials(
              decoded.map((key, value) => MapEntry(key.toString(), value)),
              settings,
            );
            error = _credentialError(settings, resolved);
          }
        } catch (_) {
          error = 'Не удалось расшифровать сохранённый секрет';
        }
      }
    } else if (settings.credentialEnvVar != null &&
        settings.credentialEnvVar!.isNotEmpty) {
      final value = _secretStore.envValue(settings.credentialEnvVar!);
      if (value == null) {
        error = 'Переменная окружения ${settings.credentialEnvVar} не задана';
      } else {
        resolved = _parseEnvCredentials(value, settings);
        error = _credentialError(settings, resolved);
      }
    } else {
      error = 'Секрет подключения к 1С не задан';
    }
    return Integration1CResolvedProfile(
      settings: settings,
      credentials: resolved,
      credentialError: error,
    );
  }

  Integration1CSettings _withActualSecretState(
    Integration1CSettings settings,
    Integration1CStoredSettings stored,
  ) {
    final hasEncrypted = stored.credentialsEncrypted?.isNotEmpty == true;
    final hasEnv =
        _secretStore.envValue(settings.credentialEnvVar ?? '') != null;
    return settings.copyWith(hasCredentials: hasEncrypted || hasEnv);
  }

  Integration1CCredentials _parseCredentials(
    Map<String, dynamic> data,
    Integration1CSettings settings,
  ) {
    return Integration1CCredentials(
      apiKey: data['apiKey']?.toString(),
      username: data['username']?.toString() ?? settings.username,
      password: data['password']?.toString(),
    );
  }

  Integration1CCredentials _parseEnvCredentials(
    String value,
    Integration1CSettings settings,
  ) {
    final trimmed = value.trim();
    if (settings.authType == Integration1CAuthType.basic) {
      if (trimmed.startsWith('{')) {
        try {
          final decoded = jsonDecode(trimmed);
          if (decoded is Map) {
            return _parseCredentials(
              decoded.map((key, value) => MapEntry(key.toString(), value)),
              settings,
            );
          }
        } catch (_) {
          // Ниже попробуем формат «логин:пароль».
        }
      }
      final separator = trimmed.indexOf(':');
      if (separator > 0) {
        return Integration1CCredentials(
          username: trimmed.substring(0, separator),
          password: trimmed.substring(separator + 1),
        );
      }
      return Integration1CCredentials(
        username: settings.username,
        password: trimmed,
      );
    }
    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map && decoded['apiKey'] != null) {
          return Integration1CCredentials(
            apiKey: decoded['apiKey'].toString(),
            username: settings.username,
          );
        }
      } catch (_) {
        // Считаем значение обычным API-ключом.
      }
    }
    return Integration1CCredentials(
      apiKey: trimmed,
      username: settings.username,
    );
  }

  String? _credentialError(
    Integration1CSettings settings,
    Integration1CCredentials credentials,
  ) {
    if (settings.authType == Integration1CAuthType.apiKey &&
        (credentials.apiKey == null || credentials.apiKey!.isEmpty)) {
      return 'Не задан API-ключ 1С';
    }
    if (settings.authType == Integration1CAuthType.basic &&
        (credentials.username == null ||
            credentials.username!.isEmpty ||
            credentials.password == null ||
            credentials.password!.isEmpty)) {
      return 'Не заданы логин и пароль 1С';
    }
    return null;
  }
}
