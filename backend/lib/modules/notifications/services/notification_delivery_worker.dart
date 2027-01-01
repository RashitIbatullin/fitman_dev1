import 'dart:async';
import 'dart:convert';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/notifications/security/notification_secret_store.dart';
import 'package:fitman_backend/modules/notifications/services/notification_channel_adapters.dart';
import 'package:fitman_backend/modules/notifications/services/notification_delivery_service.dart';
import 'package:fitman_backend/modules/notifications/services/notification_template_renderer.dart';
import 'package:postgres/postgres.dart';

/// Настройки канала, прочитанные из БД.
class NotificationChannelSettings {
  const NotificationChannelSettings({
    required this.channel,
    required this.enabled,
    required this.testMode,
    required this.provider,
    required this.config,
    required this.credentialsEncrypted,
    required this.credentialEnvVar,
    required this.timeoutSeconds,
    required this.maxAttempts,
    required this.batchSize,
    required this.retryBaseSeconds,
    required this.retryMaxSeconds,
    required this.rateLimitPerMinute,
    required this.dailyLimit,
    this.lastTestAt,
    this.lastTestOk,
    this.lastTestMessage,
  });

  factory NotificationChannelSettings.fromRow(Map<String, dynamic> row) {
    Object? rawConfig = row['config'];
    if (rawConfig is String) rawConfig = jsonDecode(rawConfig);
    return NotificationChannelSettings(
      channel: row['channel'].toString(),
      enabled: row['enabled'] == true,
      testMode: row['test_mode'] == true,
      provider: row['provider']?.toString() ?? 'none',
      config: Map<String, dynamic>.from(rawConfig as Map? ?? const {}),
      credentialsEncrypted: row['credentials_encrypted']?.toString(),
      credentialEnvVar: row['credential_env_var']?.toString(),
      timeoutSeconds: (row['timeout_seconds'] as num?)?.toInt() ?? 30,
      maxAttempts: (row['max_attempts'] as num?)?.toInt() ?? 5,
      batchSize: (row['batch_size'] as num?)?.toInt() ?? 20,
      retryBaseSeconds: (row['retry_base_seconds'] as num?)?.toInt() ?? 60,
      retryMaxSeconds: (row['retry_max_seconds'] as num?)?.toInt() ?? 3600,
      rateLimitPerMinute: (row['rate_limit_per_minute'] as num?)?.toInt() ?? 60,
      dailyLimit: (row['daily_limit'] as num?)?.toInt(),
      lastTestAt: row['last_test_at'] as DateTime?,
      lastTestOk: row['last_test_ok'] as bool?,
      lastTestMessage: row['last_test_message']?.toString(),
    );
  }

  final String channel;
  final bool enabled;
  final bool testMode;
  final String provider;
  final Map<String, dynamic> config;
  final String? credentialsEncrypted;
  final String? credentialEnvVar;
  final int timeoutSeconds;
  final int maxAttempts;
  final int batchSize;
  final int retryBaseSeconds;
  final int retryMaxSeconds;
  final int rateLimitPerMinute;
  final int? dailyLimit;
  final DateTime? lastTestAt;
  final bool? lastTestOk;
  final String? lastTestMessage;
}

/// Задержка повтора: экспоненциально от числа попыток, с учётом Retry-After.
abstract final class NotificationBackoffPolicy {
  static Duration delay({
    required int attempt,
    required int baseSeconds,
    required int maxSeconds,
    Duration? retryAfter,
  }) {
    final safeAttempt = attempt < 1 ? 1 : attempt;
    final multiplier = 1 << (safeAttempt - 1).clamp(0, 20);
    final seconds = (baseSeconds * multiplier).clamp(1, maxSeconds);
    var result = Duration(seconds: seconds);
    if (retryAfter != null && retryAfter > result) {
      result = retryAfter;
    }
    return result;
  }
}

/// Воркер исходящей очереди Email/SMS/Push.
///
/// Забирает задания батчами через `FOR UPDATE SKIP LOCKED`, удерживает lease
/// на время отправки, повторяет только временные ошибки и отправляет
/// окончательно упавшие задания в dead-letter с уведомлением администратора.
class NotificationDeliveryWorker {
  NotificationDeliveryWorker({
    Database? database,
    NotificationSecretStore? secretStore,
    Map<String, NotificationChannelAdapter>? adapters,
    NotificationMessageRenderer? renderer,
  }) : _db = database ?? Database(),
       _secrets = secretStore ?? NotificationSecretStore(),
       _renderer = renderer ?? const NotificationMessageRenderer(),
       _adapters = {
         'email': SmtpNotificationAdapter(),
         'sms': HttpSmsNotificationAdapter(),
         'push': FcmHttpV1Adapter(),
         ...?adapters,
       };

  final Database _db;
  final NotificationSecretStore _secrets;
  final NotificationMessageRenderer _renderer;
  final Map<String, NotificationChannelAdapter> _adapters;

  Timer? _timer;
  bool _loopRunning = false;
  bool _stopping = false;

  /// Запускается из `bin/server.dart`; внешние credentials не обязательны.
  void start({Duration tick = const Duration(seconds: 10)}) {
    _stopping = false;
    _timer?.cancel();
    _timer = Timer.periodic(tick, (_) => unawaited(_tick()));
    unawaited(_tick());
  }

  Future<void> stop() async {
    _stopping = true;
    _timer?.cancel();
    _timer = null;
    var waited = 0;
    while (_loopRunning && waited < 30000) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      waited += 50;
    }
  }

  Future<void> _tick() async {
    if (_loopRunning || _stopping) return;
    _loopRunning = true;
    try {
      await runOnce();
    } catch (error, stackTrace) {
      appLog.error(
        'Ошибка воркера внешних уведомлений',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      _loopRunning = false;
    }
  }

  /// Один проход по всем включённым каналам. Возвращает число обработанных.
  Future<int> runOnce({String? onlyChannel}) async {
    final settings = await listSettings();
    var processed = 0;
    for (final setting in settings) {
      if (_stopping) break;
      if (!setting.enabled) continue;
      if (onlyChannel != null && setting.channel != onlyChannel) continue;
      try {
        for (var i = 0; i < 50; i++) {
          if (_stopping) break;
          final batch = await _claim(setting);
          if (batch.isEmpty) break;
          for (final delivery in batch) {
            if (_stopping) break;
            await _process(setting, delivery);
            processed++;
          }
          if (batch.length < setting.batchSize) break;
        }
      } catch (error, stackTrace) {
        appLog.error(
          'Ошибка обработки канала уведомлений',
          fields: {'channel': setting.channel},
          error: error,
          stackTrace: stackTrace,
        );
      }
    }
    return processed;
  }

  Future<List<NotificationChannelSettings>> listSettings() async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      'SELECT * FROM notification_channel_settings ORDER BY channel',
    );
    return [
      for (final row in rows)
        NotificationChannelSettings.fromRow(row.toColumnMap()),
    ];
  }

  Future<NotificationChannelSettings?> getSettings(String channel) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named(
        'SELECT * FROM notification_channel_settings WHERE channel = @channel',
      ),
      parameters: {'channel': channel},
    );
    return rows.isEmpty
        ? null
        : NotificationChannelSettings.fromRow(rows.first.toColumnMap());
  }

  Future<Map<String, dynamic>> _decryptSecrets(
    NotificationChannelSettings settings,
  ) async {
    if (settings.credentialEnvVar != null &&
        settings.credentialEnvVar!.trim().isNotEmpty) {
      final raw = _secrets.envValue(settings.credentialEnvVar!);
      if (raw == null) return const {};
      try {
        final decoded = jsonDecode(raw);
        return decoded is Map
            ? Map<String, dynamic>.from(decoded)
            : {'value': decoded};
      } catch (_) {
        return {'value': raw};
      }
    }
    if (settings.credentialsEncrypted == null ||
        settings.credentialsEncrypted!.isEmpty) {
      return const {};
    }
    try {
      final decoded = jsonDecode(
        await _secrets.decrypt(settings.credentialsEncrypted!),
      );
      return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
    } catch (error) {
      appLog.warning(
        'Не удалось расшифровать секреты канала уведомлений',
        fields: {'channel': settings.channel},
      );
      return const {'_decrypt_error': true};
    }
  }

  Future<List<Map<String, dynamic>>> _claim(
    NotificationChannelSettings settings, {
    int? take,
  }) async {
    return _db.runTx((session) async {
      // Сериализуем claim в пределах канала: так суточный и минутный лимиты
      // не превышаются даже при нескольких процессах backend.
      await session.execute(
        Sql.named(
          "SELECT pg_advisory_xact_lock(hashtext('notification_claim_' || @channel))",
        ),
        parameters: {'channel': settings.channel},
      );
      final usageRows = await session.execute(
        Sql.named('''
          SELECT sent_count FROM notification_channel_usage
           WHERE channel = @channel AND day = CURRENT_DATE
        '''),
        parameters: {'channel': settings.channel},
      );
      final usedToday = usageRows.isEmpty
          ? 0
          : (usageRows.first[0] as num).toInt();
      final dailyRemaining = settings.dailyLimit == null
          ? settings.batchSize
          : settings.dailyLimit! - usedToday;
      final rateRows = await session.execute(
        Sql.named('''
          SELECT COUNT(*)::int FROM notification_deliveries
           WHERE channel = @channel
             AND (
               sent_at > NOW() - INTERVAL '1 minute'
               OR (status = 'processing' AND lease_until > NOW())
             )
        '''),
        parameters: {'channel': settings.channel},
      );
      final rateUsed = (rateRows.first[0] as num).toInt();
      final rateRemaining = settings.rateLimitPerMinute - rateUsed;
      var limit = take ?? settings.batchSize;
      if (limit > dailyRemaining) limit = dailyRemaining;
      if (limit > rateRemaining) limit = rateRemaining;
      if (limit <= 0) return const [];

      final claimed = await session.execute(
        Sql.named('''
          WITH candidates AS (
            SELECT id
              FROM notification_deliveries
             WHERE channel = @channel
               AND (
                 (status IN ('pending', 'failed') AND next_retry_at <= NOW())
                 OR (status = 'processing' AND lease_until < NOW())
               )
               AND attempt_count < @maxAttempts
               AND (
                 campaign_id IS NULL
                 OR EXISTS (
                   SELECT 1 FROM notification_campaigns c
                    WHERE c.id = campaign_id AND c.status = 'sending'
                 )
               )
             ORDER BY next_retry_at, created_at
             FOR UPDATE SKIP LOCKED
             LIMIT @limit
          )
          UPDATE notification_deliveries d
             SET status = 'processing',
                 attempt_count = d.attempt_count + 1,
                 lease_until = NOW() + make_interval(secs => @leaseSeconds),
                 last_error = NULL,
                 updated_at = NOW()
            FROM candidates c
           WHERE d.id = c.id
          RETURNING d.*
        '''),
        parameters: {
          'channel': settings.channel,
          'maxAttempts': settings.maxAttempts,
          'limit': limit,
          'leaseSeconds': settings.timeoutSeconds + 60,
        },
      );
      if (claimed.isNotEmpty) {
        await session.execute(
          Sql.named('''
            INSERT INTO notification_channel_usage (channel, day, sent_count)
            VALUES (@channel, CURRENT_DATE, @count)
            ON CONFLICT (channel, day)
            DO UPDATE SET sent_count = notification_channel_usage.sent_count + EXCLUDED.sent_count
          '''),
          parameters: {'channel': settings.channel, 'count': claimed.length},
        );
      }
      return [for (final row in claimed) row.toColumnMap()];
    });
  }

  Future<void> _process(
    NotificationChannelSettings settings,
    Map<String, dynamic> delivery,
  ) async {
    final id = delivery['id'].toString();
    final channel = delivery['channel'].toString();
    final eventType = delivery['event_type'].toString();
    final adapter = _adapters[channel];
    if (adapter == null) {
      await _deadLetter(delivery, 'Адаптер канала не зарегистрирован');
      return;
    }
    final secrets = await _decryptSecrets(settings);
    if (secrets['_decrypt_error'] == true) {
      await _retryOrDead(
        delivery,
        ChannelSendResult.failure(
          error: 'Секреты канала недоступны: проверьте ключ шифрования',
          errorCode: 'SECRET_DECRYPT_ERROR',
          retryable: false,
        ),
      );
      return;
    }
    final template = await _loadTemplate(eventType, channel);
    if (template == null) {
      await _deadLetter(delivery, 'Не найден активный шаблон уведомления');
      return;
    }
    final recipient = await _resolveRecipient(delivery, settings, channel);
    if (recipient.error != null) {
      await _deadLetter(delivery, recipient.error!, incrementAttempt: false);
      return;
    }
    try {
      final payload = Map<String, dynamic>.from(
        (delivery['payload'] is String
                    ? jsonDecode(delivery['payload'] as String)
                    : delivery['payload'])
                as Map? ??
            const {},
      );
      payload['delivery_id'] = id;
      final message = _renderer.render(
        channel: channel,
        recipient: recipient.address!,
        payload: payload,
        subjectTemplate: template['subject']?.toString() ?? '',
        bodyTemplate: template['body']?.toString() ?? '',
        htmlTemplate: template['html_body']?.toString(),
        deviceId: recipient.deviceId,
      );
      final result = await adapter.send(
        message: message,
        config: settings.config,
        secrets: secrets,
        timeoutSeconds: settings.timeoutSeconds,
      );
      if (result.success) {
        await _markSuccess(delivery, result);
      } else if (result.invalidRecipient) {
        if (channel == 'push' && recipient.deviceId != null) {
          await _deactivateDevice(recipient.deviceId!);
        }
        await _deadLetter(
          delivery,
          result.error ?? 'Получатель отклонён провайдером',
          result: result,
        );
      } else {
        await _retryOrDead(delivery, result);
      }
    } catch (error) {
      if (error is NotificationTemplateException) {
        await _deadLetter(delivery, 'Ошибка шаблона: ${error.message}');
      } else {
        await _retryOrDead(
          delivery,
          ChannelSendResult.failure(
            error: 'Внутренняя ошибка отправки: ${error.runtimeType}',
            errorCode: 'INTERNAL_ERROR',
            retryable: true,
          ),
        );
      }
    }
  }

  Future<Map<String, dynamic>?> _loadTemplate(
    String eventType,
    String channel,
  ) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT * FROM notification_templates
         WHERE event_type = @eventType AND channel = @channel
           AND locale = 'ru' AND is_active
         ORDER BY is_default DESC, version DESC
         LIMIT 1
      '''),
      parameters: {'eventType': eventType, 'channel': channel},
    );
    return rows.isEmpty ? null : rows.first.toColumnMap();
  }

  Future<({String? address, String? deviceId, String? error})>
  _resolveRecipient(
    Map<String, dynamic> delivery,
    NotificationChannelSettings settings,
    String channel,
  ) async {
    final conn = await _db.connection;
    if (channel == 'push') {
      final deviceId = delivery['device_id']?.toString();
      if (deviceId == null || deviceId.isEmpty) {
        return (address: null, deviceId: null, error: 'Не указано устройство');
      }
      final rows = await conn.execute(
        Sql.named('''
          SELECT token_encrypted, is_active FROM notification_devices
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': deviceId},
      );
      if (rows.isEmpty) {
        return (address: null, deviceId: null, error: 'Устройство удалено');
      }
      final row = rows.first.toColumnMap();
      if (row['is_active'] != true) {
        return (
          address: null,
          deviceId: deviceId,
          error: 'Токен устройства деактивирован',
        );
      }
      try {
        final token = await _secrets.decrypt(row['token_encrypted'].toString());
        return (address: token, deviceId: deviceId, error: null);
      } catch (_) {
        return (
          address: null,
          deviceId: deviceId,
          error: 'Не удалось расшифровать токен устройства',
        );
      }
    }
    final userId = delivery['recipient_user_id']?.toString();
    if (userId == null) {
      return (address: null, deviceId: null, error: 'Получатель удалён');
    }
    final rows = await conn.execute(
      Sql.named('SELECT email, phone FROM users WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': userId},
    );
    if (rows.isEmpty) {
      return (address: null, deviceId: null, error: 'Получатель удалён');
    }
    final row = rows.first.toColumnMap();
    final address = channel == 'email'
        ? row['email']?.toString().trim()
        : row['phone']?.toString().trim();
    if (address == null || address.isEmpty) {
      return (
        address: null,
        deviceId: null,
        error: channel == 'email' ? 'Не указан email' : 'Не указан телефон',
      );
    }
    return (address: address, deviceId: null, error: null);
  }

  Future<void> _markSuccess(
    Map<String, dynamic> delivery,
    ChannelSendResult result,
  ) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE notification_deliveries
           SET status = @status,
               external_id = COALESCE(@externalId, external_id),
               http_status = @httpStatus,
               sent_at = NOW(),
               delivered_at = CASE WHEN @status = 'delivered' THEN NOW() ELSE delivered_at END,
               lease_until = NULL,
               last_error = NULL,
               error_code = NULL,
               updated_at = NOW()
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': delivery['id'],
        'status': result.delivered ? 'delivered' : 'sent',
        'externalId': result.externalId,
        'httpStatus': result.httpStatus,
      },
    );
  }

  Future<void> _retryOrDead(
    Map<String, dynamic> delivery,
    ChannelSendResult result,
  ) async {
    final settings = await getSettings(delivery['channel'].toString());
    final attempt = (delivery['attempt_count'] as num?)?.toInt() ?? 1;
    final maxAttempts = settings?.maxAttempts ?? 5;
    final safeError =
        NotificationContactMasker.maskText(result.error ?? 'Ошибка отправки') ??
        'Ошибка отправки';
    if (!result.retryable || attempt >= maxAttempts) {
      await _deadLetter(
        delivery,
        result.retryable
            ? 'Исчерпано число попыток ($maxAttempts): $safeError'
            : safeError,
        result: result,
        incrementAttempt: false,
      );
      return;
    }
    final delay = NotificationBackoffPolicy.delay(
      attempt: attempt,
      baseSeconds: settings?.retryBaseSeconds ?? 60,
      maxSeconds: settings?.retryMaxSeconds ?? 3600,
      retryAfter: result.retryAfter,
    );
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE notification_deliveries
           SET status = 'failed',
               next_retry_at = NOW() + make_interval(secs => @delaySeconds),
               lease_until = NULL,
               last_error = @error,
               error_code = @errorCode,
               http_status = @httpStatus,
               updated_at = NOW()
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': delivery['id'],
        'delaySeconds': delay.inSeconds,
        'error': _clip(safeError, 2000),
        'errorCode': result.errorCode,
        'httpStatus': result.httpStatus,
      },
    );
    appLog.warning(
      'Повтор внешней доставки запланирован',
      fields: {
        'delivery_id': delivery['id'],
        'channel': delivery['channel'],
        'attempt': attempt,
        'delay_seconds': delay.inSeconds,
        'error_code': result.errorCode,
      },
    );
  }

  Future<void> _deactivateDevice(String deviceId) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE notification_devices
           SET is_active = false, updated_at = NOW()
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': deviceId},
    );
  }

  Future<void> _deadLetter(
    Map<String, dynamic> delivery,
    String error, {
    ChannelSendResult? result,
    bool incrementAttempt = true,
  }) async {
    final safeError = NotificationContactMasker.maskText(error) ?? error;
    final conn = await _db.connection;
    final updated = await conn.execute(
      Sql.named('''
        UPDATE notification_deliveries
           SET status = 'dead_letter',
               lease_until = NULL,
               last_error = @error,
               error_code = COALESCE(@errorCode, error_code),
               http_status = COALESCE(@httpStatus, http_status),
               attempt_count = attempt_count + @increment,
               updated_at = NOW()
         WHERE id = CAST(@id AS uuid)
        RETURNING id, channel, event_type
      '''),
      parameters: {
        'id': delivery['id'],
        'error': _clip(safeError, 2000),
        'errorCode': result?.errorCode,
        'httpStatus': result?.httpStatus,
        'increment': incrementAttempt ? 1 : 0,
      },
    );
    if (updated.isEmpty) return;
    appLog.error(
      'Внешняя доставка помещена в dead-letter',
      fields: {
        'delivery_id': delivery['id'],
        'channel': delivery['channel'],
        'event_type': delivery['event_type'],
        'error_code': result?.errorCode,
      },
    );
    try {
      await conn.execute(
        Sql.named('''
          INSERT INTO notifications (user_id, type, title, body)
          SELECT ur.user_id,
                 'other',
                 'Ошибка доставки уведомления',
                 @body
            FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
           WHERE r.name = 'admin'
             AND ur.archived_at IS NULL
             AND NOT EXISTS (
               SELECT 1 FROM notifications n
                WHERE n.user_id = ur.user_id
                  AND n.type = 'other'
                  AND n.title = 'Ошибка доставки уведомления'
                  AND n.body = @body
                  AND n.created_at > NOW() - INTERVAL '1 hour'
             )
        '''),
        parameters: {
          'body':
              'Доставка ${delivery['channel']} '
              '(${delivery['event_type']}) требует вмешательства: '
              '${_clip(safeError, 300)}',
        },
      );
    } catch (error) {
      appLog.warning(
        'Не удалось уведомить администратора о dead-letter',
        fields: {'delivery_id': delivery['id']},
      );
    }
  }

  String _clip(String value, int max) =>
      value.length <= max ? value : value.substring(0, max);
}
