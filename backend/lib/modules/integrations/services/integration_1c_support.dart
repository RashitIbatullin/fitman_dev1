import 'dart:convert';

import 'package:fitman_common/fitman_common.dart';

/// Выбор типа документа 1С для конкретного события.
///
/// Для типовой «1С:Бухгалтерии предприятия 3.0» используются metadata-имена:
/// `ПоступлениеНаличных`, `ПоступлениеНаРасчетныйСчет`,
/// `РеализацияТоваровУслуг`. Способ оплаты можно переопределить в
/// `config.paymentDocumentTypes` (`cash`, `terminal`, `sbp`, `transfer`,
/// `refund`), чтобы одна интеграция работала с разными банковскими схемами.
abstract final class Integration1CDocumentTypes {
  static const String _bankReceipt = 'ПоступлениеНаРасчетныйСчет';

  static String? resolve(
    Integration1CSettings settings,
    Integration1CEntityType entityType,
    Map<String, dynamic> payload,
  ) {
    switch (entityType) {
      case Integration1CEntityType.payment:
        return _paymentDocument(
          settings,
          payload['paymentSource']?.toString(),
        );
      case Integration1CEntityType.refund:
        return _configured(settings, 'refund') ?? settings.paymentDocumentType;
      case Integration1CEntityType.subscription:
        return settings.subscriptionDocumentType;
      case Integration1CEntityType.serviceRendered:
        return settings.serviceDocumentType;
      case Integration1CEntityType.client:
      case Integration1CEntityType.corporateClient:
      case Integration1CEntityType.employee:
      case Integration1CEntityType.equipment:
        return null;
    }
  }

  static String _paymentDocument(
    Integration1CSettings settings,
    String? source,
  ) {
    final paymentSource = (source == null || source.isEmpty) ? 'cash' : source;
    final configured = _configured(settings, paymentSource) ??
        _configured(settings, 'default');
    if (configured != null) return configured;
    if (paymentSource == 'cash') return settings.paymentDocumentType;
    // Для типовой БП 3.0 безналичные поступления (эквайринг, СБП, перевод)
    // оформляются документом «Поступление на расчетный счет».
    return _bankReceipt;
  }

  static String? _configured(
    Integration1CSettings settings,
    String key,
  ) {
    final raw = settings.config['paymentDocumentTypes'];
    if (raw is! Map) return null;
    final value = raw[key]?.toString().trim();
    return value == null || value.isEmpty ? null : value;
  }
}

/// Ретраи: экспоненциальная задержка с ограничением сверху.
abstract final class Integration1CBackoffPolicy {
  /// Задержка перед следующей попыткой.
  ///
  /// `attempt` — номер уже выполненной попытки (1 — после первого сбоя).
  static Duration delay({
    required int attempt,
    required int baseSeconds,
    required int maxSeconds,
  }) {
    final safeAttempt = attempt < 1 ? 1 : attempt;
    final base = baseSeconds < 1 ? 1 : baseSeconds;
    final cap = maxSeconds < base ? base : maxSeconds;
    // Защита от переполнения при большом числе попыток.
    final shift = safeAttempt > 20 ? 20 : safeAttempt - 1;
    final seconds = base * (1 << shift);
    return Duration(seconds: seconds > cap ? cap : seconds);
  }

  /// Нужно ли повторять запрос при таком HTTP-статусе.
  static bool retryableStatus(int statusCode) {
    return statusCode == 408 ||
        statusCode == 425 ||
        statusCode == 429 ||
        statusCode >= 500;
  }
}

/// Маскирование чувствительных данных в API, логах и UI-ответах.
abstract final class Integration1CDataMasker {
  static const _secretKeys = {
    'password',
    'passwordhash',
    'apikey',
    'api_key',
    'token',
    'accesstoken',
    'refreshtoken',
    'authorization',
    'secret',
    'credentials',
    'credentialsencrypted',
    'credentialenvvar',
    'clientsecret',
    'username',
  };

  static Object? mask(Object? value) {
    if (value is Map) {
      final result = <String, Object?>{};
      for (final entry in value.entries) {
        result[entry.key.toString()] = _maskValue(entry.key.toString(), entry.value);
      }
      return result;
    }
    if (value is List) {
      return value.map(mask).toList();
    }
    return value;
  }

  static Object? _maskValue(String key, Object? value) {
    final normalized = key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (_secretKeys.contains(normalized) ||
        normalized.contains('password') ||
        normalized.contains('apikey') ||
        normalized.endsWith('token') ||
        normalized.contains('secret')) {
      return value == null ? null : '***';
    }
    if (normalized == 'phone' || normalized == 'phonenumber') {
      return _maskPhone(value?.toString());
    }
    if (normalized == 'email') {
      return _maskEmail(value?.toString());
    }
    if (normalized == 'birthdate' ||
        normalized == 'dateofbirth' ||
        normalized == 'snils' ||
        normalized == 'inn' ||
        normalized == 'passport') {
      return value == null ? null : '***';
    }
    if (value is Map) return mask(value);
    if (value is List) return value.map(mask).toList();
    return value;
  }

  static String? _maskPhone(String? value) {
    if (value == null || value.isEmpty) return value;
    if (value.length <= 4) return '***';
    return '${value.substring(0, 2)}***${value.substring(value.length - 2)}';
  }

  static String? _maskEmail(String? value) {
    if (value == null || value.isEmpty) return value;
    final at = value.indexOf('@');
    if (at <= 0) return '***';
    return '${value.substring(0, 1)}***${value.substring(at)}';
  }

  static String? maskText(String? value) {
    if (value == null || value.isEmpty) return value;
    var result = value;
    result = result.replaceAllMapped(
      RegExp(
        r'(authorization\s*[:=]\s*)([^;,\n]+)',
        caseSensitive: false,
      ),
      (match) => '${match[1]}***',
    );
    result = result.replaceAllMapped(
      RegExp(
        r'''((?:api[_-]?key|password|token)\s*["']?\s*[:=]\s*["']?)([^"'\s,}]+)''',
        caseSensitive: false,
      ),
      (match) => '${match[1]}***',
    );
    return result;
  }

  static String jsonPreview(Object? value, {int maxLength = 4000}) {
    final encoded = const JsonEncoder.withIndent('  ').convert(mask(value));
    if (encoded.length <= maxLength) return encoded;
    return '${encoded.substring(0, maxLength)}…';
  }
}
