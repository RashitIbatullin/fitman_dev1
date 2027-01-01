import 'dart:convert';

import 'package:fitman_backend/modules/notifications/services/notification_channel_adapters.dart';
import 'package:fitman_backend/modules/notifications/services/notification_template_renderer.dart';
import 'package:postgres/postgres.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:uuid/uuid.dart';

/// Профиль получателя, нужный для решения о внешней доставке.
class NotificationRecipientProfile {
  const NotificationRecipientProfile({
    required this.userId,
    required this.name,
    required this.email,
    required this.phone,
    required this.notificationsEnabled,
    required this.preferences,
    required this.serviceEmailConsent,
    required this.serviceSmsConsent,
    required this.marketingEmailConsent,
    required this.marketingSmsConsent,
    required this.quietHoursStart,
    required this.quietHoursEnd,
    required this.timezone,
  });

  final String userId;
  final String name;
  final String? email;
  final String? phone;
  final bool notificationsEnabled;

  /// Итоговые значения «событие × канал» с учётом ролей и переопределений.
  final Map<String, Map<String, bool>> preferences;
  final bool serviceEmailConsent;
  final bool serviceSmsConsent;
  final bool marketingEmailConsent;
  final bool marketingSmsConsent;
  final int? quietHoursStart;
  final int? quietHoursEnd;
  final String timezone;
}

/// Единая точка постановки внешних доставок в PostgreSQL.
///
/// Вызывается внутри уже открытой транзакции бизнес-события: запись
/// in-app-уведомления и задания Email/SMS/Push коммитятся вместе. Сама
/// отправка выполняется только воркером после commit.
class NotificationDeliveryService {
  NotificationDeliveryService({
    Uuid uuid = const Uuid(),
    DateTime Function()? clock,
  }) : _uuid = uuid,
       _clock = clock ?? (() => DateTime.now().toUtc());

  final Uuid _uuid;
  final DateTime Function() _clock;

  static const List<String> externalChannels = ['email', 'sms', 'push'];

  Future<NotificationRecipientProfile> loadProfile(
    Session session, {
    required String userId,
    required String eventType,
  }) async {
    final rows = await session.execute(
      Sql.named('''
        SELECT u.id,
               TRIM(CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name)) AS name,
               NULLIF(TRIM(u.email), '') AS email,
               NULLIF(TRIM(u.phone), '') AS phone,
               COALESCE(p.notifications_enabled, true) AS notifications_enabled,
               p.quiet_hours_start, p.quiet_hours_end,
               COALESCE(NULLIF(TRIM(p.timezone), ''),
                 COALESCE((SELECT timezone FROM center_settings LIMIT 1),
                          'Asia/Yekaterinburg')) AS timezone,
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
    if (rows.isEmpty) {
      throw StateError('Получатель уведомления не найден');
    }
    final row = rows.first.toColumnMap();
    final defaults = await session.execute(
      Sql.named('''
        SELECT rd.channel, bool_or(rd.enabled) AS enabled
          FROM notification_role_defaults rd
         WHERE rd.event_type = @eventType
           AND rd.role_name IN (
             SELECT r.name
               FROM user_roles ur
               JOIN roles r ON r.id = ur.role_id
              WHERE ur.user_id = CAST(@userId AS uuid)
                AND ur.archived_at IS NULL
           )
         GROUP BY rd.channel
      '''),
      parameters: {'userId': userId, 'eventType': eventType},
    );
    final roleDefaults = <String, bool>{};
    for (final item in defaults) {
      final map = item.toColumnMap();
      roleDefaults[map['channel'].toString()] = map['enabled'] == true;
    }
    final overrides = await session.execute(
      Sql.named('''
        SELECT channel, enabled
          FROM notification_channel_preferences
         WHERE user_id = CAST(@userId AS uuid) AND event_type = @eventType
      '''),
      parameters: {'userId': userId, 'eventType': eventType},
    );
    final overridesByChannel = <String, bool>{};
    for (final item in overrides) {
      final map = item.toColumnMap();
      overridesByChannel[map['channel'].toString()] = map['enabled'] == true;
    }
    final normalized = <String, Map<String, bool>>{};
    for (final channel in const ['in_app', 'email', 'sms', 'push']) {
      final enabled =
          overridesByChannel[channel] ??
          roleDefaults[channel] ??
          (channel == 'in_app');
      normalized[channel] = {eventType: enabled};
    }
    return NotificationRecipientProfile(
      userId: userId,
      name: (row['name']?.toString() ?? '').trim(),
      email: row['email']?.toString(),
      phone: row['phone']?.toString(),
      notificationsEnabled: row['notifications_enabled'] == true,
      preferences: normalized,
      serviceEmailConsent: row['service_email_consent'] == true,
      serviceSmsConsent: row['service_sms_consent'] == true,
      marketingEmailConsent: row['marketing_email_consent'] == true,
      marketingSmsConsent: row['marketing_sms_consent'] == true,
      quietHoursStart: (row['quiet_hours_start'] as num?)?.toInt(),
      quietHoursEnd: (row['quiet_hours_end'] as num?)?.toInt(),
      timezone: row['timezone']?.toString() ?? 'Asia/Yekaterinburg',
    );
  }

  bool _enabled(
    NotificationRecipientProfile profile,
    String eventType,
    String channel,
  ) {
    if (!profile.notificationsEnabled) return false;
    return profile.preferences[channel]?[eventType] ?? (channel == 'in_app');
  }

  /// Оставляет получателей, которым разрешены in-app-уведомления с учётом
  /// общего переключателя и матрицы предпочтений.
  Future<Set<String>> filterInAppRecipients(
    Session session, {
    required Iterable<String> userIds,
    required String eventType,
  }) async {
    if (!await _externalSchemaReady(session)) {
      // До применения миграции 0101 внешние каналы отсутствуют; прежнее
      // поведение in-app уведомлений сохраняется.
      return userIds.toSet();
    }
    final allowed = <String>{};
    for (final userId in userIds) {
      try {
        final profile = await loadProfile(
          session,
          userId: userId,
          eventType: eventType,
        );
        if (_enabled(profile, eventType, 'in_app')) allowed.add(userId);
      } catch (_) {
        // Неизвестный получатель просто пропускается.
      }
    }
    return allowed;
  }

  /// Создаёт задания на внешние каналы для набора пользователей.
  ///
  /// [channels] ограничивает набор каналов (например, для кампании).
  /// [campaignId] сохраняется в доставке для последующей статистики.
  Future<int> enqueueForRecipients(
    Session session, {
    required Iterable<String> userIds,
    required String eventType,
    required String title,
    required String body,
    Map<String, dynamic> metadata = const {},
    String? eventKey,
    bool marketing = false,
    Set<String>? channels,
    String? campaignId,
  }) async {
    final recipients = {for (final id in userIds) id}
      ..removeWhere((id) => id.isEmpty);
    if (recipients.isEmpty) return 0;
    if (!await _externalSchemaReady(session)) return 0;

    final settingsRows = await session.execute(
      Sql.named('''
        SELECT channel, enabled, test_mode, provider, config,
               rate_limit_per_minute
          FROM notification_channel_settings
      '''),
    );
    final settings = {
      for (final row in settingsRows) row[0].toString(): row.toColumnMap(),
    };
    final eventId = eventKey ?? _uuid.v4();
    var created = 0;
    for (final userId in recipients) {
      final profile = await loadProfile(
        session,
        userId: userId,
        eventType: eventType,
      );
      final externalAllowed = profile.notificationsEnabled;
      final devices = externalAllowed && _enabled(profile, eventType, 'push')
          ? await _activeDevices(session, userId)
          : const <Map<String, dynamic>>[];
      for (final channel in externalChannels) {
        if (channels != null && !channels.contains(channel)) continue;
        if (!externalAllowed) continue;
        final setting = settings[channel];
        if (setting == null || setting['enabled'] != true) continue;
        if (!_enabled(profile, eventType, channel)) continue;

        final variablePayload = <String, dynamic>{
          ...metadata,
          'event_type': eventType,
          'title': title,
          'body': body,
          'client_name': profile.name,
          'training_time': _metadataString(metadata['training_time']),
          'lesson_title':
              _metadataString(metadata['lesson_title']) ?? 'Тренировка',
          'sender_name': _metadataString(metadata['sender_name']) ?? '',
          'chat_fragment': _metadataString(metadata['chat_fragment']) ?? body,
          'group_name': _metadataString(metadata['group_name']) ?? '',
          'deep_link': _metadataString(metadata['deep_link']) ?? '',
        };

        if (channel == 'push') {
          for (final device in devices) {
            created += await _insertDelivery(
              session,
              eventType: eventType,
              userId: userId,
              channel: channel,
              eventKey: eventId,
              dedupeSuffix: 'device:${device['id']}',
              recipientMasked:
                  (device['platform']?.toString() ?? 'device') +
                  ':${device['id'].toString().substring(0, 8)}***',
              payload: variablePayload,
              config: setting,
              marketing: marketing,
              campaignId: campaignId,
              deviceId: device['id']?.toString(),
              profile: profile,
              hasContact: true,
            );
          }
          continue;
        }

        final hasContact = channel == 'email'
            ? (profile.email ?? '').isNotEmpty
            : (profile.phone ?? '').isNotEmpty;
        final consent = channel == 'email'
            ? (marketing
                  ? profile.marketingEmailConsent
                  : profile.serviceEmailConsent)
            : (marketing
                  ? profile.marketingSmsConsent
                  : profile.serviceSmsConsent);
        final recipientMasked = channel == 'email'
            ? NotificationContactMasker.email(profile.email)
            : NotificationContactMasker.phone(profile.phone);
        created += await _insertDelivery(
          session,
          eventType: eventType,
          userId: userId,
          channel: channel,
          eventKey: eventId,
          dedupeSuffix: 'primary',
          recipientMasked: recipientMasked,
          payload: variablePayload,
          config: setting,
          marketing: marketing,
          campaignId: campaignId,
          profile: profile,
          hasContact: hasContact && consent,
          suppressionCode: !hasContact
              ? (channel == 'email' ? 'no_email' : 'no_phone')
              : 'no_consent',
        );
      }
    }
    return created;
  }

  /// Проверяет наличие таблиц внешних каналов. Нужно для старых тестовых
  /// баз и поэтапного развёртывания: без миграции in-app продолжает работать,
  /// а внешние задания не создаются.
  Future<bool> _externalSchemaReady(Session session) async {
    final rows = await session.execute('''
      SELECT to_regclass('notification_deliveries') IS NOT NULL
         AND to_regclass('notification_channel_settings') IS NOT NULL
         AND to_regclass('notification_preferences') IS NOT NULL
         AND to_regclass('notification_role_defaults') IS NOT NULL
         AND to_regclass('notification_channel_preferences') IS NOT NULL
    ''');
    return rows.isNotEmpty && rows.first[0] == true;
  }

  Future<List<Map<String, dynamic>>> _activeDevices(
    Session session,
    String userId,
  ) async {
    final rows = await session.execute(
      Sql.named('''
        SELECT id, platform
          FROM notification_devices
         WHERE user_id = CAST(@userId AS uuid) AND is_active
         ORDER BY last_seen_at DESC
      '''),
      parameters: {'userId': userId},
    );
    // В payload не попадает ни токен, ни его шифротекст: только идентификатор
    // устройства. Воркер получает токен отдельным защищённым запросом.
    return [
      for (final row in rows)
        {'id': row[0].toString(), 'platform': row[1].toString()},
    ];
  }

  Future<int> _insertDelivery(
    Session session, {
    required String eventType,
    required String userId,
    required String channel,
    required String eventKey,
    required String dedupeSuffix,
    required String recipientMasked,
    required Map<String, dynamic> payload,
    required Map<String, dynamic> config,
    required bool marketing,
    required NotificationRecipientProfile profile,
    required bool hasContact,
    String? campaignId,
    String? deviceId,
    String? suppressionCode,
  }) async {
    String? suppression;
    if (!hasContact) {
      suppression =
          suppressionCode ?? (channel == 'email' ? 'no_email' : 'no_phone');
    }
    final status = suppression == null ? 'pending' : 'suppressed';
    final nextRetryAt = suppression == null
        ? _nextAllowedAt(profile)
        : _clock();
    final templateCode = eventType;
    final dedupe = '$eventKey|$channel|$userId|$dedupeSuffix|$templateCode';
    final result = await session.execute(
      Sql.named('''
        INSERT INTO notification_deliveries (
          event_type, recipient_user_id, channel, template_code, event_key,
          dedupe_key, recipient_masked, payload, status, next_retry_at,
          last_error, error_code, campaign_id, device_id, rate_limit_key
        ) VALUES (
          @eventType, CAST(@userId AS uuid), @channel, @templateCode, @eventKey,
          @dedupe, @recipientMasked, CAST(@payload AS jsonb), @status,
          CAST(@nextRetryAt AS timestamptz), @lastError, @errorCode,
          CAST(@campaignId AS uuid), CAST(@deviceId AS uuid), @rateLimitKey
        )
        ON CONFLICT (dedupe_key) DO NOTHING
        RETURNING id
      '''),
      parameters: {
        'eventType': eventType,
        'userId': userId,
        'channel': channel,
        'templateCode': templateCode,
        'eventKey': eventKey,
        'dedupe': dedupe,
        'recipientMasked': recipientMasked,
        'payload': jsonEncode(payload),
        'status': status,
        'nextRetryAt': nextRetryAt,
        'lastError': suppression == null
            ? null
            : suppression == 'no_consent'
            ? 'Нет согласия на рассылку'
            : suppression == 'no_email'
            ? 'Не указан email'
            : 'Не указан телефон',
        'errorCode': suppression,
        'campaignId': campaignId,
        'deviceId': deviceId,
        'rateLimitKey': config['provider']?.toString() ?? 'default',
      },
    );
    return result.length;
  }

  /// Учитывает тихие часы: доставка не отправляется сразу, а переносится
  /// на ближайшее разрешённое время. Часовой пояс берётся из предпочтений.
  DateTime _nextAllowedAt(NotificationRecipientProfile profile) {
    final now = _clock();
    final start = profile.quietHoursStart;
    final end = profile.quietHoursEnd;
    if (start == null || end == null || start == end) return now;
    try {
      tzdata.initializeTimeZones();
      final location = tz.getLocation(profile.timezone);
      final local = tz.TZDateTime.from(now, location);
      final hour = local.hour;
      final quiet = start < end
          ? hour >= start && hour < end
          : hour >= start || hour < end;
      if (!quiet) return now;
      var target = tz.TZDateTime(
        location,
        local.year,
        local.month,
        local.day,
        end,
      );
      if (!target.isAfter(local)) {
        target = target.add(const Duration(days: 1));
      }
      return target.toUtc();
    } catch (_) {
      // Некорректный часовой пояс не должен блокировать уведомления.
      return now;
    }
  }

  String? _metadataString(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}

/// Преобразование шаблона и payload в сообщение канала.
class NotificationMessageRenderer {
  const NotificationMessageRenderer();

  RenderedChannelMessage render({
    required String channel,
    required String recipient,
    required Map<String, dynamic> payload,
    required String subjectTemplate,
    required String bodyTemplate,
    String? htmlTemplate,
    String? deviceId,
  }) {
    final variables = <String, Object?>{
      for (final entry in payload.entries) entry.key: entry.value,
    };
    variables.putIfAbsent('title', () => 'ФитСинтез');
    variables.putIfAbsent('body', () => '');
    if (channel == 'email') {
      return RenderedChannelMessage(
        channel: channel,
        recipient: recipient,
        subject: NotificationTemplateRenderer.render(
          subjectTemplate.isEmpty ? '{{title}}' : subjectTemplate,
          variables,
          format: NotificationRenderFormat.emailSubject,
        ),
        body: NotificationTemplateRenderer.render(
          bodyTemplate,
          variables,
          format: NotificationRenderFormat.plain,
        ),
        htmlBody: htmlTemplate == null || htmlTemplate.isEmpty
            ? null
            : NotificationTemplateRenderer.render(
                htmlTemplate,
                variables,
                format: NotificationRenderFormat.html,
              ),
        payload: payload,
      );
    }
    if (channel == 'sms') {
      return RenderedChannelMessage(
        channel: channel,
        recipient: recipient,
        subject: '',
        body: NotificationTemplateRenderer.render(
          bodyTemplate,
          variables,
          format: NotificationRenderFormat.sms,
        ),
        htmlBody: null,
        payload: payload,
      );
    }
    final titleTemplate = subjectTemplate.isEmpty
        ? '{{title}}'
        : subjectTemplate;
    return RenderedChannelMessage(
      channel: 'push',
      recipient: recipient,
      subject: NotificationTemplateRenderer.render(
        titleTemplate,
        variables,
        format: NotificationRenderFormat.pushTitle,
      ),
      body: NotificationTemplateRenderer.render(
        bodyTemplate,
        variables,
        format: NotificationRenderFormat.pushBody,
      ),
      htmlBody: null,
      payload: payload,
      deviceId: deviceId,
    );
  }

  /// Проверяет шаблон перед сохранением, чтобы ошибка не всплыла в воркере.
  void validateTemplate({
    required String channel,
    required String body,
    String? subject,
    String? html,
    required Set<String> allowedVariables,
  }) {
    for (final template in [body, subject ?? '', html ?? '']) {
      final names = NotificationTemplateRenderer.validate(template);
      final unknown = names.difference(allowedVariables);
      if (unknown.isNotEmpty) {
        throw NotificationTemplateException(
          'Неизвестные переменные: ${unknown.join(', ')}',
        );
      }
    }
  }
}
