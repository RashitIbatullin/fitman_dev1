import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/security/notification_secret_store.dart';
import 'package:fitman_backend/modules/notifications/services/notification_channel_adapters.dart';
import 'package:fitman_backend/modules/notifications/services/notification_delivery_service.dart';
import 'package:fitman_backend/modules/notifications/services/notification_template_renderer.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:uuid/uuid.dart';

/// Администрирование внешних каналов, шаблонов, предпочтений и устройств.
class NotificationAdminService {
  NotificationAdminService({
    Database? database,
    NotificationSecretStore? secretStore,
    Map<String, NotificationChannelAdapter>? adapters,
  }) : _db = database ?? Database(),
       _secrets = secretStore ?? NotificationSecretStore(),
       _adapters = {
         'email': SmtpNotificationAdapter(),
         'sms': HttpSmsNotificationAdapter(),
         'push': FcmHttpV1Adapter(),
         ...?adapters,
       };

  final Database _db;
  final NotificationSecretStore _secrets;
  final Map<String, NotificationChannelAdapter> _adapters;
  static const AuditService _audit = AuditService();
  static const Uuid _uuid = Uuid();

  static const List<String> channels = ['email', 'sms', 'push'];
  static const List<String> preferenceChannels = [
    'in_app',
    'email',
    'sms',
    'push',
  ];
  static const List<String> templateChannels = [
    'email',
    'sms',
    'push',
    'in_app',
  ];
  static const List<String> allowedRoles = [
    'admin',
    'manager',
    'trainer',
    'instructor',
    'client',
  ];
  static const Set<String> allowedVariables = {
    'title',
    'body',
    'client_name',
    'training_time',
    'lesson_title',
    'sender_name',
    'chat_fragment',
    'group_name',
    'deep_link',
    'event_type',
    'reminder_minutes',
  };

  static Set<String> get eventTypes => {
    for (final type in NotificationType.values) type.code,
  };

  Map<String, dynamic> _jsonObject(Object? value, String field) {
    if (value == null) return <String, dynamic>{};
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is String) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {
        // Ниже вернём понятную ошибку валидации.
      }
    }
    throw ValidationException('Поле $field должно быть JSON-объектом');
  }

  Object? _maskSecrets(Object? value) {
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _isSecretKey(entry.key.toString())
              ? '***'
              : _maskSecrets(entry.value),
      };
    }
    if (value is List) return [for (final item in value) _maskSecrets(item)];
    return {'value': value};
  }

  bool _isSecretKey(String key) {
    final normalized = key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    return normalized.contains('password') ||
        normalized.contains('token') ||
        normalized.contains('secret') ||
        normalized.contains('authorization') ||
        normalized.contains('apikey') ||
        normalized.contains('privatekey');
  }

  Map<String, Object?> _safeSettings(Map<String, dynamic> row) {
    final config = row['config'] is String
        ? _jsonObject(row['config'], 'config')
        : Map<String, dynamic>.from(row['config'] as Map? ?? const {});
    return {
      'channel': row['channel'],
      'enabled': row['enabled'],
      'test_mode': row['test_mode'],
      'provider': row['provider'],
      'config': _maskSecrets(config),
      'has_credentials': row['credentials_encrypted'] != null,
      'credential_env_var': row['credential_env_var'],
      'timeout_seconds': row['timeout_seconds'],
      'max_attempts': row['max_attempts'],
      'batch_size': row['batch_size'],
      'retry_base_seconds': row['retry_base_seconds'],
      'retry_max_seconds': row['retry_max_seconds'],
      'rate_limit_per_minute': row['rate_limit_per_minute'],
      'daily_limit': row['daily_limit'],
      'last_test_at': row['last_test_at']?.toString(),
      'last_test_ok': row['last_test_ok'],
      'last_test_message': row['last_test_message'],
      'updated_at': row['updated_at']?.toString(),
    };
  }

  Future<List<Map<String, Object?>>> listSettings() async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      'SELECT * FROM notification_channel_settings ORDER BY channel',
    );
    return [for (final row in rows) _safeSettings(row.toColumnMap())];
  }

  Future<Map<String, Object?>> saveSettings(
    String channel,
    Map<String, dynamic> payload, {
    required User user,
    required AuditContext audit,
  }) async {
    if (!channels.contains(channel)) {
      throw const ValidationException('Неизвестный канал уведомлений');
    }
    final conn = await _db.connection;
    final oldRows = await conn.execute(
      Sql.named(
        'SELECT * FROM notification_channel_settings WHERE channel = @channel',
      ),
      parameters: {'channel': channel},
    );
    if (oldRows.isEmpty) {
      throw const NotFoundException('Канал не найден');
    }
    final old = oldRows.first.toColumnMap();
    final config = _jsonObject(payload['config'] ?? old['config'], 'config');
    final provider = (payload['provider'] ?? old['provider']).toString();
    final timeout = _intInRange(
      payload['timeout_seconds'] ?? old['timeout_seconds'],
      'timeout_seconds',
      1,
      300,
    );
    final maxAttempts = _intInRange(
      payload['max_attempts'] ?? old['max_attempts'],
      'max_attempts',
      1,
      20,
    );
    final batch = _intInRange(
      payload['batch_size'] ?? old['batch_size'],
      'batch_size',
      1,
      500,
    );
    final retryBase = _intInRange(
      payload['retry_base_seconds'] ?? old['retry_base_seconds'],
      'retry_base_seconds',
      1,
      86400,
    );
    final retryMax = _intInRange(
      payload['retry_max_seconds'] ?? old['retry_max_seconds'],
      'retry_max_seconds',
      retryBase,
      604800,
    );
    final rate = _intInRange(
      payload['rate_limit_per_minute'] ?? old['rate_limit_per_minute'],
      'rate_limit_per_minute',
      1,
      100000,
    );
    final rawDaily = payload.containsKey('daily_limit')
        ? payload['daily_limit']
        : old['daily_limit'];
    final daily = rawDaily == null
        ? null
        : _intInRange(rawDaily, 'daily_limit', 1, 10000000);
    final envVar =
        (payload.containsKey('credential_env_var')
                ? payload['credential_env_var']
                : old['credential_env_var'])
            ?.toString()
            .trim();
    if (envVar != null &&
        !RegExp(r'^[A-Z][A-Z0-9_]{1,100}$').hasMatch(envVar)) {
      throw const ValidationException(
        'Имя переменной окружения должно состоять из A-Z, 0-9 и _',
      );
    }
    final clearCredentials = payload['clear_credentials'] == true;
    final newSecrets = payload['credentials'];
    String? encrypted = old['credentials_encrypted']?.toString();
    var maskedForAudit = <String, Object?>{
      'channel': channel,
      'enabled': payload['enabled'] ?? old['enabled'],
      'test_mode': payload['test_mode'] ?? old['test_mode'],
      'provider': provider,
      'config': _maskSecrets(config),
      'credential_env_var': envVar,
      'has_credentials': encrypted != null,
    };
    if (newSecrets != null) {
      if (newSecrets is! Map) {
        throw const ValidationException('Секреты должны быть JSON-объектом');
      }
      final normalized = Map<String, dynamic>.from(newSecrets);
      if (normalized.isNotEmpty) {
        if (!_secrets.canEncrypt) {
          throw const ValidationException(
            'Не задан NOTIFICATION_ENCRYPTION_KEY: сохранение секретов '
            'невозможно. Настройте ключ или используйте credential_env_var',
          );
        }
        encrypted = await _secrets.encrypt(jsonEncode(normalized));
        maskedForAudit = {...maskedForAudit, 'has_credentials': true};
      }
    }
    if (clearCredentials) {
      encrypted = null;
      maskedForAudit = {...maskedForAudit, 'has_credentials': false};
    }
    if (envVar != null && envVar.isNotEmpty && newSecrets == null) {
      encrypted = null;
      maskedForAudit = {...maskedForAudit, 'has_credentials': false};
    }

    return _db.runTx((session) async {
      final rows = await session.execute(
        Sql.named('''
          UPDATE notification_channel_settings
             SET enabled = @enabled,
                 test_mode = @testMode,
                 provider = @provider,
                 config = CAST(@config AS jsonb),
                 credentials_encrypted = @encrypted,
                 credential_env_var = @envVar,
                 timeout_seconds = @timeout,
                 max_attempts = @maxAttempts,
                 batch_size = @batch,
                 retry_base_seconds = @retryBase,
                 retry_max_seconds = @retryMax,
                 rate_limit_per_minute = @rate,
                 daily_limit = @daily,
                 updated_at = NOW(),
                 updated_by = CAST(@userId AS uuid)
           WHERE channel = @channel
          RETURNING *
        '''),
        parameters: {
          'channel': channel,
          'enabled': payload['enabled'] ?? old['enabled'],
          'testMode': payload['test_mode'] ?? old['test_mode'],
          'provider': provider,
          'config': jsonEncode(config),
          'encrypted': encrypted,
          'envVar': envVar == null || envVar.isEmpty ? null : envVar,
          'timeout': timeout,
          'maxAttempts': maxAttempts,
          'batch': batch,
          'retryBase': retryBase,
          'retryMax': retryMax,
          'rate': rate,
          'daily': daily,
          'userId': user.id,
        },
      );
      final newValues = _safeSettings(rows.first.toColumnMap());
      await _audit.record(
        session: session,
        tableName: 'notification_channel_settings',
        rowPk: old['id'].toString(),
        action: 'UPDATE',
        context: audit,
        oldValues: _safeSettings(old),
        newValues: newValues,
        reason: 'Изменение настроек внешнего канала уведомлений',
      );
      return newValues;
    });
  }

  int _intInRange(Object? raw, String field, int min, int max) {
    final value = raw is num
        ? raw.toInt()
        : int.tryParse(raw?.toString() ?? '');
    if (value == null || value < min || value > max) {
      throw ValidationException(
        'Поле $field должно быть в диапазоне $min…$max',
      );
    }
    return value;
  }

  Future<Map<String, dynamic>> _secretsForSettings(
    Map<String, dynamic> settings,
  ) async {
    final envVar = settings['credential_env_var']?.toString();
    if (envVar != null && envVar.trim().isNotEmpty) {
      final raw = _secrets.envValue(envVar);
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
    final encrypted = settings['credentials_encrypted']?.toString();
    if (encrypted == null || encrypted.isEmpty) return const {};
    try {
      final decoded = jsonDecode(await _secrets.decrypt(encrypted));
      return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
    } catch (_) {
      throw const ValidationException(
        'Не удалось расшифровать секреты канала — проверьте ключ шифрования',
      );
    }
  }

  Future<Map<String, Object?>> testChannel(
    String channel, {
    required String recipient,
    required User user,
    required AuditContext audit,
    String? title,
    String? body,
  }) async {
    if (!channels.contains(channel)) {
      throw const ValidationException('Неизвестный канал уведомлений');
    }
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named(
        'SELECT * FROM notification_channel_settings WHERE channel = @channel',
      ),
      parameters: {'channel': channel},
    );
    if (rows.isEmpty) throw const NotFoundException('Канал не найден');
    final settings = rows.first.toColumnMap();
    final config = _jsonObject(settings['config'], 'config');
    final secrets = await _secretsForSettings(settings);
    final normalizedRecipient = recipient.trim();
    if (normalizedRecipient.isEmpty) {
      throw const ValidationException('Укажите получателя тестового сообщения');
    }
    final connector = _adapters[channel];
    final result = await connector!.test(
      config: config,
      secrets: secrets,
      timeoutSeconds: (settings['timeout_seconds'] as num?)?.toInt() ?? 30,
      recipient: normalizedRecipient,
      title: title,
      body: body,
    );
    final testMessage =
        result.error ??
        (result.success ? 'Тестовое сообщение принято провайдером' : 'Ошибка');
    await _db.runTx((session) async {
      await session.execute(
        Sql.named('''
          UPDATE notification_channel_settings
             SET last_test_at = NOW(), last_test_ok = @ok,
                 last_test_message = @message, updated_at = NOW()
           WHERE channel = @channel
        '''),
        parameters: {
          'ok': result.success,
          'message': testMessage.length > 500
              ? testMessage.substring(0, 500)
              : testMessage,
          'channel': channel,
        },
      );
      await _audit.record(
        session: session,
        tableName: 'notification_channel_settings',
        rowPk: settings['id'].toString(),
        action: 'UPDATE',
        context: audit,
        newValues: {
          'channel': channel,
          'test_ok': result.success,
          'error_code': result.errorCode,
        },
        reason: 'Тестовая отправка канала уведомлений',
      );
    });
    return {
      'ok': result.success,
      'error': result.error,
      'error_code': result.errorCode,
      'http_status': result.httpStatus,
    };
  }

  Future<List<Map<String, dynamic>>> listTemplates({
    String? eventType,
    String? channel,
  }) async {
    final conn = await _db.connection;
    final filters = <String>[];
    final params = <String, dynamic>{};
    if (eventType != null && eventType.isNotEmpty) {
      filters.add('event_type = @eventType');
      params['eventType'] = eventType;
    }
    if (channel != null && channel.isNotEmpty) {
      filters.add('channel = @channel');
      params['channel'] = channel;
    }
    final rows = await conn.execute(
      Sql.named('''
        SELECT * FROM notification_templates
        ${filters.isEmpty ? '' : 'WHERE ${filters.join(' AND ')}'}
        ORDER BY event_type, channel, locale
      '''),
      parameters: params,
    );
    return [for (final row in rows) row.toColumnMap()];
  }

  Future<Map<String, dynamic>> saveTemplate(
    Map<String, dynamic> payload, {
    required User user,
    required AuditContext audit,
  }) async {
    final eventType = (payload['event_type'] ?? '').toString().trim();
    final channel = (payload['channel'] ?? '').toString().trim();
    final locale = (payload['locale'] ?? 'ru').toString().trim().isEmpty
        ? 'ru'
        : payload['locale'].toString().trim();
    final subject = payload['subject']?.toString();
    final body = (payload['body'] ?? '').toString();
    final html = payload['html_body']?.toString();
    final active = payload['is_active'] != false;
    if (!eventTypes.contains(eventType)) {
      throw const ValidationException('Неизвестный тип события уведомления');
    }
    if (!templateChannels.contains(channel)) {
      throw const ValidationException('Неизвестный канал шаблона');
    }
    if (body.trim().isEmpty) {
      throw const ValidationException('Текст шаблона не может быть пустым');
    }
    if (body.length > 10000 || (html?.length ?? 0) > 100000) {
      throw const ValidationException('Шаблон слишком большой');
    }
    final allowed = allowedVariables;
    try {
      const NotificationMessageRenderer().validateTemplate(
        channel: channel,
        body: body,
        subject: subject,
        html: html,
        allowedVariables: allowed,
      );
      final names = <String>{
        ...NotificationTemplateRenderer.validate(body),
        ...NotificationTemplateRenderer.validate(subject ?? ''),
        ...NotificationTemplateRenderer.validate(html ?? ''),
      };
      final unknown = names.difference(allowed);
      if (unknown.isNotEmpty) {
        throw NotificationTemplateException(
          'Неизвестные переменные: ${unknown.join(', ')}',
        );
      }
    } on NotificationTemplateException catch (error) {
      throw ValidationException(error.message);
    }
    final conn = await _db.connection;
    final existingRows = await conn.execute(
      Sql.named('''
        SELECT * FROM notification_templates
         WHERE event_type = @eventType AND channel = @channel AND locale = @locale
      '''),
      parameters: {
        'eventType': eventType,
        'channel': channel,
        'locale': locale,
      },
    );
    final existing = existingRows.isEmpty
        ? null
        : existingRows.first.toColumnMap();
    if (channel == 'in_app') {
      // Для in-app отдельная отправка не используется, но шаблон можно
      // хранить как документацию и редактировать без влияния на код.
    }
    return _db.runTx((session) async {
      Map<String, dynamic> saved;
      if (existing == null) {
        final rows = await session.execute(
          Sql.named('''
            INSERT INTO notification_templates
              (event_type, channel, locale, subject, body, html_body,
               is_active, is_default, version, updated_by)
            VALUES
              (@eventType, @channel, @locale, @subject, @body, @html,
               @active, false, 1, CAST(@userId AS uuid))
            RETURNING *
          '''),
          parameters: {
            'eventType': eventType,
            'channel': channel,
            'locale': locale,
            'subject': subject,
            'body': body,
            'html': html,
            'active': active,
            'userId': user.id,
          },
        );
        saved = rows.first.toColumnMap();
      } else {
        final rows = await session.execute(
          Sql.named('''
            UPDATE notification_templates
               SET subject = @subject, body = @body, html_body = @html,
                   is_active = @active, version = version + 1,
                   updated_at = NOW(), updated_by = CAST(@userId AS uuid)
             WHERE id = CAST(@id AS uuid)
            RETURNING *
          '''),
          parameters: {
            'id': existing['id'],
            'subject': subject,
            'body': body,
            'html': html,
            'active': active,
            'userId': user.id,
          },
        );
        saved = rows.first.toColumnMap();
      }
      await _audit.record(
        session: session,
        tableName: 'notification_templates',
        rowPk: saved['id'].toString(),
        action: existing == null ? 'INSERT' : 'UPDATE',
        context: audit,
        oldValues: existing,
        newValues: saved,
        reason: 'Изменение шаблона внешнего уведомления',
      );
      return saved;
    });
  }

  Future<Map<String, Object?>> testTemplate(
    String id, {
    required String recipient,
    required User user,
    required AuditContext audit,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named(
        'SELECT * FROM notification_templates WHERE id = CAST(@id AS uuid)',
      ),
      parameters: {'id': id},
    );
    if (rows.isEmpty) throw const NotFoundException('Шаблон не найден');
    final template = rows.first.toColumnMap();
    final channel = template['channel'].toString();
    if (channel == 'in_app') {
      throw const ValidationException(
        'In-app уведомления создаются только бизнес-событиями',
      );
    }
    final settingsRows = await conn.execute(
      Sql.named(
        'SELECT * FROM notification_channel_settings WHERE channel = @channel',
      ),
      parameters: {'channel': channel},
    );
    if (settingsRows.isEmpty) {
      throw const NotFoundException('Канал не настроен');
    }
    final settings = settingsRows.first.toColumnMap();
    final message = const NotificationMessageRenderer().render(
      channel: channel,
      recipient: recipient.trim(),
      payload: const {
        'title': 'Проверка шаблона ФитСинтез',
        'body': 'Это тестовое сообщение. Переменные подставлены безопасно.',
        'client_name': 'Клиент',
        'training_time': 'сегодня',
        'lesson_title': 'Тренировка',
        'sender_name': 'Тренер',
        'chat_fragment': 'Фрагмент сообщения',
        'group_name': 'Группа',
        'deep_link': 'fitman://test',
      },
      subjectTemplate: template['subject']?.toString() ?? '',
      bodyTemplate: template['body']?.toString() ?? '',
      htmlTemplate: template['html_body']?.toString(),
      deviceId: channel == 'push' ? 'test' : null,
    );
    final result = await _adapters[channel]!.send(
      message: message,
      config: _jsonObject(settings['config'], 'config'),
      secrets: await _secretsForSettings(settings),
      timeoutSeconds: (settings['timeout_seconds'] as num?)?.toInt() ?? 30,
    );
    return {
      'ok': result.success,
      'error': result.error,
      'error_code': result.errorCode,
    };
  }

  Future<Map<String, dynamic>> getPreferences(String userId) async {
    final conn = await _db.connection;
    final profileRows = await conn.execute(
      Sql.named('''
        SELECT COALESCE(p.notifications_enabled, true) AS notifications_enabled,
               p.quiet_hours_start, p.quiet_hours_end,
               COALESCE(NULLIF(TRIM(p.timezone), ''), 'Asia/Yekaterinburg') AS timezone,
               p.lesson_reminder_minutes,
               COALESCE(p.service_email_consent, true) AS service_email_consent,
               COALESCE(p.service_sms_consent, true) AS service_sms_consent,
               COALESCE(p.marketing_email_consent, false) AS marketing_email_consent,
               COALESCE(p.marketing_sms_consent, false) AS marketing_sms_consent
          FROM users u
          LEFT JOIN notification_preferences p ON p.user_id = u.id
         WHERE u.id = CAST(@userId AS uuid)
      '''),
      parameters: {'userId': userId},
    );
    if (profileRows.isEmpty)
      throw const NotFoundException('Пользователь не найден');
    final row = profileRows.first.toColumnMap();
    final defaults = await _roleDefaultsForUser(conn, userId);
    final overrides = await _overridesForUser(conn, userId);
    final matrix = <String, Map<String, bool>>{};
    for (final eventType in eventTypes) {
      matrix[eventType] = {
        for (final channel in preferenceChannels)
          channel:
              overrides['$eventType|$channel'] ??
              defaults['$eventType|$channel'] ??
              (channel == 'in_app'),
      };
    }
    return {
      'notifications_enabled': row['notifications_enabled'] == true,
      'quiet_hours_start': row['quiet_hours_start'],
      'quiet_hours_end': row['quiet_hours_end'],
      'timezone': row['timezone'],
      'lesson_reminder_minutes': row['lesson_reminder_minutes'],
      'service_email_consent': row['service_email_consent'] == true,
      'service_sms_consent': row['service_sms_consent'] == true,
      'marketing_email_consent': row['marketing_email_consent'] == true,
      'marketing_sms_consent': row['marketing_sms_consent'] == true,
      'matrix': matrix,
      'defaults': _groupMatrix(defaults),
      'overrides': _groupMatrix(overrides),
    };
  }

  Map<String, Map<String, bool>> _groupMatrix(Map<String, bool> values) {
    final result = <String, Map<String, bool>>{};
    for (final entry in values.entries) {
      final parts = entry.key.split('|');
      if (parts.length != 2) continue;
      result.putIfAbsent(parts[0], () => {})[parts[1]] = entry.value;
    }
    return result;
  }

  Future<Map<String, bool>> _roleDefaultsForUser(
    Connection conn,
    String userId,
  ) async {
    final rows = await conn.execute(
      Sql.named('''
        SELECT rd.event_type, rd.channel, bool_or(rd.enabled)
          FROM notification_role_defaults rd
         WHERE rd.role_name IN (
           SELECT r.name FROM user_roles ur JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = CAST(@userId AS uuid) AND ur.archived_at IS NULL
         )
         GROUP BY rd.event_type, rd.channel
      '''),
      parameters: {'userId': userId},
    );
    return {for (final row in rows) '${row[0]}|${row[1]}': row[2] == true};
  }

  Future<Map<String, bool>> _overridesForUser(
    Connection conn,
    String userId,
  ) async {
    final rows = await conn.execute(
      Sql.named('''
        SELECT event_type, channel, enabled
          FROM notification_channel_preferences
         WHERE user_id = CAST(@userId AS uuid)
      '''),
      parameters: {'userId': userId},
    );
    return {for (final row in rows) '${row[0]}|${row[1]}': row[2] == true};
  }

  Future<Map<String, dynamic>> updatePreferences(
    String userId,
    Map<String, dynamic> payload, {
    required String actorId,
    required AuditContext audit,
  }) async {
    final conn = await _db.connection;
    final old = await getPreferences(userId);
    final currentRows = await conn.execute(
      Sql.named(
        'SELECT * FROM notification_preferences WHERE user_id = CAST(@userId AS uuid)',
      ),
      parameters: {'userId': userId},
    );
    final current = currentRows.isEmpty
        ? null
        : currentRows.first.toColumnMap();
    final enabled =
        payload['notifications_enabled'] ?? old['notifications_enabled'];
    final startRaw = payload.containsKey('quiet_hours_start')
        ? payload['quiet_hours_start']
        : old['quiet_hours_start'];
    final endRaw = payload.containsKey('quiet_hours_end')
        ? payload['quiet_hours_end']
        : old['quiet_hours_end'];
    int? parseHour(Object? value, String field) {
      if (value == null || value.toString().isEmpty) return null;
      final hour = value is num
          ? value.toInt()
          : int.tryParse(value.toString());
      if (hour == null || hour < 0 || hour > 23) {
        throw ValidationException('Поле $field должно быть часом 0…23');
      }
      return hour;
    }

    final start = parseHour(startRaw, 'quiet_hours_start');
    final end = parseHour(endRaw, 'quiet_hours_end');
    if ((start == null) != (end == null)) {
      throw const ValidationException(
        'Укажите оба часа тихого режима или ни одного',
      );
    }
    final timezone = (payload['timezone'] ?? old['timezone']).toString().trim();
    if (timezone.isEmpty || timezone.length > 64) {
      throw const ValidationException('Некорректный часовой пояс');
    }
    final zoneExists = await conn.execute(
      Sql.named('SELECT 1 FROM pg_timezone_names WHERE name = @timezone'),
      parameters: {'timezone': timezone},
    );
    if (zoneExists.isEmpty)
      throw const ValidationException('Часовой пояс не найден');
    int? reminderMinutes;
    final reminderRaw = payload.containsKey('lesson_reminder_minutes')
        ? payload['lesson_reminder_minutes']
        : old['lesson_reminder_minutes'];
    if (reminderRaw != null && reminderRaw.toString().isNotEmpty) {
      reminderMinutes = _intInRange(
        reminderRaw,
        'lesson_reminder_minutes',
        5,
        10080,
      );
    }
    bool consent(String key) {
      return payload[key] is bool ? payload[key] as bool : old[key] == true;
    }

    return _db.runTx((session) async {
      await session.execute(
        Sql.named('''
          INSERT INTO notification_preferences (
            user_id, notifications_enabled, quiet_hours_start, quiet_hours_end,
            timezone, lesson_reminder_minutes, service_email_consent,
            service_sms_consent, marketing_email_consent, marketing_sms_consent,
            updated_at, updated_by
          ) VALUES (
            CAST(@userId AS uuid), @enabled, @start, @end, @timezone, @reminder,
            @serviceEmail, @serviceSms, @marketingEmail, @marketingSms,
            NOW(), CAST(@actorId AS uuid)
          )
          ON CONFLICT (user_id) DO UPDATE SET
            notifications_enabled = EXCLUDED.notifications_enabled,
            quiet_hours_start = EXCLUDED.quiet_hours_start,
            quiet_hours_end = EXCLUDED.quiet_hours_end,
            timezone = EXCLUDED.timezone,
            lesson_reminder_minutes = EXCLUDED.lesson_reminder_minutes,
            service_email_consent = EXCLUDED.service_email_consent,
            service_sms_consent = EXCLUDED.service_sms_consent,
            marketing_email_consent = EXCLUDED.marketing_email_consent,
            marketing_sms_consent = EXCLUDED.marketing_sms_consent,
            updated_at = NOW(), updated_by = CAST(@actorId AS uuid)
        '''),
        parameters: {
          'userId': userId,
          'enabled': enabled == true,
          'start': start,
          'end': end,
          'timezone': timezone,
          'reminder': reminderMinutes,
          'serviceEmail': consent('service_email_consent'),
          'serviceSms': consent('service_sms_consent'),
          'marketingEmail': consent('marketing_email_consent'),
          'marketingSms': consent('marketing_sms_consent'),
          'actorId': actorId,
        },
      );
      final matrix = payload['matrix'];
      if (matrix != null) {
        if (matrix is! Map) {
          throw const ValidationException('matrix должна быть объектом');
        }
        for (final eventEntry in matrix.entries) {
          final eventType = eventEntry.key.toString();
          if (!eventTypes.contains(eventType)) {
            throw ValidationException('Неизвестное событие: $eventType');
          }
          if (eventEntry.value is! Map) {
            throw const ValidationException(
              'Значение matrix должно быть объектом',
            );
          }
          for (final channelEntry in (eventEntry.value as Map).entries) {
            final channel = channelEntry.key.toString();
            if (!preferenceChannels.contains(channel)) {
              throw ValidationException('Неизвестный канал: $channel');
            }
            await session.execute(
              Sql.named('''
                INSERT INTO notification_channel_preferences
                  (user_id, event_type, channel, enabled, updated_at)
                VALUES (CAST(@userId AS uuid), @eventType, @channel, @enabled, NOW())
                ON CONFLICT (user_id, event_type, channel)
                DO UPDATE SET enabled = EXCLUDED.enabled, updated_at = NOW()
              '''),
              parameters: {
                'userId': userId,
                'eventType': eventType,
                'channel': channel,
                'enabled': channelEntry.value == true,
              },
            );
          }
        }
      }
      await _audit.record(
        session: session,
        tableName: 'notification_preferences',
        rowPk: userId,
        action: current == null ? 'INSERT' : 'UPDATE',
        context: audit,
        oldValues: {'preferences': old, 'matrix': old['matrix']},
        newValues: {
          'notifications_enabled': enabled,
          'quiet_hours_start': start,
          'quiet_hours_end': end,
          'timezone': timezone,
          'lesson_reminder_minutes': reminderMinutes,
          'matrix': matrix ?? old['matrix'],
        },
        reason: 'Изменение пользовательских настроек уведомлений',
      );
      return getPreferences(userId);
    });
  }

  Future<List<Map<String, dynamic>>> listRoleDefaults() async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      'SELECT * FROM notification_role_defaults ORDER BY role_name, event_type, channel',
    );
    return [
      for (final row in rows)
        {
          'role_name': row[0],
          'event_type': row[1],
          'channel': row[2],
          'enabled': row[3] == true,
        },
    ];
  }

  Future<void> setRoleDefault({
    required String roleName,
    required String eventType,
    required String channel,
    required bool enabled,
    required String actorId,
    required AuditContext audit,
  }) async {
    if (!allowedRoles.contains(roleName)) {
      throw const ValidationException('Неизвестная роль');
    }
    if (!eventTypes.contains(eventType)) {
      throw const ValidationException('Неизвестное событие');
    }
    if (!preferenceChannels.contains(channel)) {
      throw const ValidationException('Неизвестный канал');
    }
    await _db.runTx((session) async {
      final oldRows = await session.execute(
        Sql.named('''
          SELECT enabled FROM notification_role_defaults
           WHERE role_name = @roleName AND event_type = @eventType AND channel = @channel
        '''),
        parameters: {
          'roleName': roleName,
          'eventType': eventType,
          'channel': channel,
        },
      );
      await session.execute(
        Sql.named('''
          INSERT INTO notification_role_defaults
            (role_name, event_type, channel, enabled, updated_by, updated_at)
          VALUES (@roleName, @eventType, @channel, @enabled, CAST(@actorId AS uuid), NOW())
          ON CONFLICT (role_name, event_type, channel)
          DO UPDATE SET enabled = EXCLUDED.enabled, updated_by = EXCLUDED.updated_by,
                        updated_at = NOW()
        '''),
        parameters: {
          'roleName': roleName,
          'eventType': eventType,
          'channel': channel,
          'enabled': enabled,
          'actorId': actorId,
        },
      );
      await _audit.record(
        session: session,
        tableName: 'notification_role_defaults',
        rowPk: actorId,
        action: oldRows.isEmpty ? 'INSERT' : 'UPDATE',
        context: audit,
        oldValues: oldRows.isEmpty
            ? null
            : {'enabled': oldRows.first[0] == true},
        newValues: {
          'role_name': roleName,
          'event_type': eventType,
          'channel': channel,
          'enabled': enabled,
        },
        reason: 'Изменение настроек уведомлений по умолчанию для роли',
      );
    });
  }

  Future<List<Map<String, Object?>>> listDevices(String userId) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT id, platform, app_version, is_active, last_seen_at, created_at
          FROM notification_devices
         WHERE user_id = CAST(@userId AS uuid)
         ORDER BY last_seen_at DESC
      '''),
      parameters: {'userId': userId},
    );
    return [
      for (final row in rows)
        {
          'id': row[0].toString(),
          'platform': row[1],
          'app_version': row[2],
          'is_active': row[3] == true,
          'last_seen_at': row[4]?.toString(),
          'created_at': row[5]?.toString(),
        },
    ];
  }

  Future<Map<String, Object?>> registerDevice({
    required String userId,
    required String platform,
    required String token,
    String? appVersion,
    required AuditContext audit,
  }) async {
    final cleanToken = token.trim();
    if (cleanToken.length < 20 || cleanToken.length > 4096) {
      throw const ValidationException('Некорректный токен устройства');
    }
    if (!const {'android', 'ios', 'web'}.contains(platform)) {
      throw const ValidationException(
        'Платформа должна быть android, ios или web',
      );
    }
    if (!_secrets.canEncrypt) {
      throw const ValidationException(
        'Push-канал не настроен: не задан ключ шифрования токенов',
      );
    }
    final tokenHash = sha256.convert(utf8.encode(cleanToken)).toString();
    final encrypted = await _secrets.encrypt(cleanToken);
    final id = _uuid.v4();
    await _db.runTx((session) async {
      final rows = await session.execute(
        Sql.named('''
          INSERT INTO notification_devices
            (id, user_id, platform, token_hash, token_encrypted, app_version,
             is_active, last_seen_at, created_at, updated_at)
          VALUES (
            CAST(@id AS uuid), CAST(@userId AS uuid), @platform, @tokenHash,
            @encrypted, @appVersion, true, NOW(), NOW(), NOW()
          )
          ON CONFLICT (token_hash) DO UPDATE SET
            user_id = EXCLUDED.user_id,
            platform = EXCLUDED.platform,
            token_encrypted = EXCLUDED.token_encrypted,
            app_version = EXCLUDED.app_version,
            is_active = true,
            last_seen_at = NOW(),
            updated_at = NOW()
          RETURNING id
        '''),
        parameters: {
          'id': id,
          'userId': userId,
          'platform': platform,
          'tokenHash': tokenHash,
          'encrypted': encrypted,
          'appVersion': appVersion,
        },
      );
      final savedId = rows.first[0].toString();
      await _audit.record(
        session: session,
        tableName: 'notification_devices',
        rowPk: savedId,
        action: 'INSERT',
        context: audit,
        newValues: {
          'platform': platform,
          'app_version': appVersion,
          'is_active': true,
        },
        reason: 'Регистрация устройства для push-уведомлений',
      );
    });
    final pushConn = await _db.connection;
    final pushRows = await pushConn.execute('''
      SELECT enabled FROM notification_channel_settings
       WHERE channel = 'push'
      ''');
    final pushEnabled = pushRows.isNotEmpty && pushRows.first[0] == true;
    return {'platform': platform, 'active': true, 'push_enabled': pushEnabled};
  }

  Future<void> deleteDevice({
    required String userId,
    required String deviceId,
    required AuditContext audit,
  }) async {
    await _db.runTx((session) async {
      final rows = await session.execute(
        Sql.named('''
          UPDATE notification_devices
             SET is_active = false, updated_at = NOW()
           WHERE id = CAST(@id AS uuid) AND user_id = CAST(@userId AS uuid)
          RETURNING id
        '''),
        parameters: {'id': deviceId, 'userId': userId},
      );
      if (rows.isEmpty) {
        // Не раскрываем существование чужого устройства.
        throw const NotFoundException('Устройство не найдено');
      }
      await _audit.record(
        session: session,
        tableName: 'notification_devices',
        rowPk: deviceId,
        action: 'UPDATE',
        context: audit,
        newValues: {'is_active': false},
        reason: 'Устройство отключено пользователем',
      );
    });
  }

  Future<List<Map<String, dynamic>>> listDeliveries({
    String? channel,
    String? status,
    String? eventType,
    String? campaignId,
    DateTime? from,
    DateTime? to,
    int limit = 100,
    int offset = 0,
  }) async {
    final conn = await _db.connection;
    final filters = <String>[];
    final params = <String, dynamic>{
      'limit': limit.clamp(1, 500),
      'offset': offset < 0 ? 0 : offset,
    };
    if (channel != null && channel.isNotEmpty) {
      filters.add('channel = @channel');
      params['channel'] = channel;
    }
    if (status != null && status.isNotEmpty) {
      filters.add('status = @status');
      params['status'] = status;
    }
    if (eventType != null && eventType.isNotEmpty) {
      filters.add('event_type = @eventType');
      params['eventType'] = eventType;
    }
    if (campaignId != null && campaignId.isNotEmpty) {
      filters.add('campaign_id = CAST(@campaignId AS uuid)');
      params['campaignId'] = campaignId;
    }
    if (from != null) {
      filters.add('created_at >= CAST(@from AS timestamptz)');
      params['from'] = from.toUtc();
    }
    if (to != null) {
      filters.add('created_at < CAST(@to AS timestamptz)');
      params['to'] = to.toUtc();
    }
    final rows = await conn.execute(
      Sql.named('''
        SELECT id, event_type, recipient_user_id, channel, template_code,
               event_key, recipient_masked, status, attempt_count,
               next_retry_at, last_error, error_code, external_id,
               correlation_id, campaign_id, device_id, http_status,
               sent_at, delivered_at, created_at, updated_at
          FROM notification_deliveries
          ${filters.isEmpty ? '' : 'WHERE ${filters.join(' AND ')}'}
         ORDER BY created_at DESC
         LIMIT @limit OFFSET @offset
      '''),
      parameters: params,
    );
    return [
      for (final row in rows)
        {
          for (final entry in row.toColumnMap().entries)
            entry.key: entry.value is DateTime
                ? (entry.value as DateTime).toUtc().toIso8601String()
                : entry.value?.toString(),
          'id': row[0].toString(),
          'recipient_user_id': row[2]?.toString(),
          'correlation_id': row[13]?.toString(),
          'campaign_id': row[14]?.toString(),
          'device_id': row[15]?.toString(),
        },
    ];
  }

  Future<void> retryDelivery({
    required String id,
    required User user,
    required AuditContext audit,
  }) async {
    await _db.runTx((session) async {
      final rows = await session.execute(
        Sql.named('''
          UPDATE notification_deliveries
             SET status = 'pending', attempt_count = 0, next_retry_at = NOW(),
                 lease_until = NULL, last_error = NULL, error_code = NULL,
                 updated_at = NOW()
           WHERE id = CAST(@id AS uuid)
             AND status IN ('dead_letter', 'failed', 'cancelled')
          RETURNING id
        '''),
        parameters: {'id': id},
      );
      if (rows.isEmpty) {
        throw const ConflictException(
          'Повторить можно только неудачную, отменённую или ожидающую доставку',
        );
      }
      await _audit.record(
        session: session,
        tableName: 'notification_deliveries',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        newValues: {'status': 'pending', 'retry': true},
        reason: 'Ручной повтор доставки уведомления',
      );
    });
  }

  Future<void> cancelDelivery({
    required String id,
    required User user,
    required AuditContext audit,
  }) async {
    await _db.runTx((session) async {
      final rows = await session.execute(
        Sql.named('''
          UPDATE notification_deliveries
             SET status = 'cancelled', lease_until = NULL, updated_at = NOW()
           WHERE id = CAST(@id AS uuid)
             AND status IN ('pending', 'failed')
          RETURNING id
        '''),
        parameters: {'id': id},
      );
      if (rows.isEmpty) {
        throw const ConflictException(
          'Отменить можно только ожидающую доставку; отправка уже выполняется',
        );
      }
      await _audit.record(
        session: session,
        tableName: 'notification_deliveries',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        newValues: {'status': 'cancelled'},
        reason: 'Ручная отмена доставки уведомления',
      );
    });
  }

  Future<String> exportDeliveriesCsv({
    String? channel,
    String? status,
    String? eventType,
    String? campaignId,
    DateTime? from,
    DateTime? to,
  }) async {
    final items = await listDeliveries(
      channel: channel,
      status: status,
      eventType: eventType,
      campaignId: campaignId,
      from: from,
      to: to,
      limit: 10000,
    );
    final buffer = StringBuffer(
      'id,created_at,event_type,channel,status,recipient_masked,attempt_count,'
      'error_code,external_id,campaign_id\n',
    );
    for (final item in items) {
      final values = [
        item['id'],
        item['created_at'],
        item['event_type'],
        item['channel'],
        item['status'],
        item['recipient_masked'],
        item['attempt_count'],
        item['error_code'],
        item['external_id'],
        item['campaign_id'],
      ];
      buffer.writeln(
        values
            .map((value) {
              final text = (value ?? '').toString();
              return '"${text.replaceAll('"', '""')}"';
            })
            .join(','),
      );
    }
    return buffer.toString();
  }
}
