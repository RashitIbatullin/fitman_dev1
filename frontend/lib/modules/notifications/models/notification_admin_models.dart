/// Коды событий и подписи для экранов настроек уведомлений.
const List<String> notificationEventCodes = [
  'lesson_scheduled',
  'lesson_cancelled',
  'lesson_rescheduled',
  'lesson_room_changed',
  'lesson_reminder',
  'closure_cancelled',
  'group_announcement',
  'slot_booking',
  'login_lead',
  'chat_message',
  'integration_1c_error',
  'other',
];

const Map<String, String> notificationEventLabels = {
  'lesson_scheduled': 'Занятие запланировано',
  'lesson_cancelled': 'Занятие отменено',
  'lesson_rescheduled': 'Занятие перенесено',
  'lesson_room_changed': 'Смена помещения',
  'lesson_reminder': 'Напоминание о занятии',
  'closure_cancelled': 'Закрытие центра/зала',
  'group_announcement': 'Объявление группы',
  'slot_booking': 'Запись на слот',
  'login_lead': 'Заявка с сайта',
  'chat_message': 'Новое сообщение в чате',
  'integration_1c_error': 'Ошибка интеграции с 1С',
  'other': 'Прочие рассылки',
};

const List<String> notificationChannelCodes = [
  'in_app',
  'email',
  'sms',
  'push',
];

const Map<String, String> notificationChannelLabels = {
  'in_app': 'В приложении',
  'email': 'Email',
  'sms': 'SMS',
  'push': 'Push',
};

int _asInt(Object? value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

DateTime? _asDate(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return <String, dynamic>{};
}

/// Настройки внешнего канала (без секретов).
class NotificationChannelSettingsItem {
  const NotificationChannelSettingsItem({
    required this.channel,
    required this.enabled,
    required this.testMode,
    required this.provider,
    required this.config,
    required this.hasCredentials,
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

  final String channel;
  final bool enabled;
  final bool testMode;
  final String provider;
  final Map<String, dynamic> config;
  final bool hasCredentials;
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

  factory NotificationChannelSettingsItem.fromJson(Map<String, dynamic> json) {
    return NotificationChannelSettingsItem(
      channel: json['channel']?.toString() ?? '',
      enabled: json['enabled'] == true,
      testMode: json['test_mode'] == true,
      provider: json['provider']?.toString() ?? 'none',
      config: _asMap(json['config']),
      hasCredentials: json['has_credentials'] == true,
      credentialEnvVar: json['credential_env_var']?.toString(),
      timeoutSeconds: _asInt(json['timeout_seconds'], 30),
      maxAttempts: _asInt(json['max_attempts'], 5),
      batchSize: _asInt(json['batch_size'], 20),
      retryBaseSeconds: _asInt(json['retry_base_seconds'], 60),
      retryMaxSeconds: _asInt(json['retry_max_seconds'], 3600),
      rateLimitPerMinute: _asInt(json['rate_limit_per_minute'], 60),
      dailyLimit: json['daily_limit'] == null
          ? null
          : _asInt(json['daily_limit']),
      lastTestAt: _asDate(json['last_test_at']),
      lastTestOk: json['last_test_ok'] is bool
          ? json['last_test_ok'] as bool
          : null,
      lastTestMessage: json['last_test_message']?.toString(),
    );
  }
}

/// Шаблон внешнего уведомления.
class NotificationTemplateItem {
  const NotificationTemplateItem({
    required this.id,
    required this.eventType,
    required this.channel,
    required this.locale,
    required this.subject,
    required this.body,
    required this.htmlBody,
    required this.isActive,
    required this.isDefault,
    required this.version,
  });

  final String id;
  final String eventType;
  final String channel;
  final String locale;
  final String subject;
  final String body;
  final String? htmlBody;
  final bool isActive;
  final bool isDefault;
  final int version;

  factory NotificationTemplateItem.fromJson(Map<String, dynamic> json) {
    return NotificationTemplateItem(
      id: json['id']?.toString() ?? '',
      eventType: json['event_type']?.toString() ?? '',
      channel: json['channel']?.toString() ?? '',
      locale: json['locale']?.toString() ?? 'ru',
      subject: json['subject']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      htmlBody: json['html_body']?.toString(),
      isActive: json['is_active'] == true,
      isDefault: json['is_default'] == true,
      version: _asInt(json['version'], 1),
    );
  }

  Map<String, dynamic> toSaveJson() => {
    'event_type': eventType,
    'channel': channel,
    'locale': locale,
    'subject': subject.isEmpty ? null : subject,
    'body': body,
    'html_body': htmlBody,
    'is_active': isActive,
  };
}

/// Строка журнала доставки.
class NotificationDeliveryItem {
  const NotificationDeliveryItem({
    required this.id,
    required this.eventType,
    required this.channel,
    required this.status,
    required this.recipientMasked,
    required this.attemptCount,
    required this.eventsKey,
    this.error,
    this.errorCode,
    this.externalId,
    this.campaignId,
    this.createdAt,
    this.sentAt,
    this.nextRetryAt,
    this.httpStatus,
  });

  final String id;
  final String eventType;
  final String channel;
  final String status;
  final String recipientMasked;
  final int attemptCount;
  final String eventsKey;
  final String? error;
  final String? errorCode;
  final String? externalId;
  final String? campaignId;
  final DateTime? createdAt;
  final DateTime? sentAt;
  final DateTime? nextRetryAt;
  final int? httpStatus;

  factory NotificationDeliveryItem.fromJson(Map<String, dynamic> json) {
    return NotificationDeliveryItem(
      id: json['id']?.toString() ?? '',
      eventType: json['event_type']?.toString() ?? '',
      channel: json['channel']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      recipientMasked: json['recipient_masked']?.toString() ?? '',
      attemptCount: _asInt(json['attempt_count']),
      eventsKey: json['event_key']?.toString() ?? '',
      error: json['last_error']?.toString(),
      errorCode: json['error_code']?.toString(),
      externalId: json['external_id']?.toString(),
      campaignId: json['campaign_id']?.toString(),
      createdAt: _asDate(json['created_at']),
      sentAt: _asDate(json['sent_at']),
      nextRetryAt: _asDate(json['next_retry_at']),
      httpStatus: json['http_status'] == null
          ? null
          : _asInt(json['http_status']),
    );
  }
}

/// Пользовательские настройки уведомлений.
class NotificationPreferences {
  const NotificationPreferences({
    required this.notificationsEnabled,
    required this.quietHoursStart,
    required this.quietHoursEnd,
    required this.timezone,
    required this.lessonReminderMinutes,
    required this.serviceEmailConsent,
    required this.serviceSmsConsent,
    required this.marketingEmailConsent,
    required this.marketingSmsConsent,
    required this.matrix,
    required this.defaults,
    required this.overrides,
  });

  final bool notificationsEnabled;
  final int? quietHoursStart;
  final int? quietHoursEnd;
  final String timezone;
  final int? lessonReminderMinutes;
  final bool serviceEmailConsent;
  final bool serviceSmsConsent;
  final bool marketingEmailConsent;
  final bool marketingSmsConsent;
  final Map<String, Map<String, bool>> matrix;
  final Map<String, Map<String, bool>> defaults;
  final Map<String, Map<String, bool>> overrides;

  bool enabledFor(String eventType, String channel) =>
      matrix[eventType]?[channel] ?? (channel == 'in_app');

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    Map<String, Map<String, bool>> matrix(Object? raw) {
      final source = _asMap(raw);
      return {
        for (final entry in source.entries)
          entry.key: {
            for (final channel in _asMap(entry.value).entries)
              channel.key: channel.value == true,
          },
      };
    }

    return NotificationPreferences(
      notificationsEnabled: json['notifications_enabled'] == true,
      quietHoursStart: json['quiet_hours_start'] == null
          ? null
          : _asInt(json['quiet_hours_start']),
      quietHoursEnd: json['quiet_hours_end'] == null
          ? null
          : _asInt(json['quiet_hours_end']),
      timezone: json['timezone']?.toString() ?? 'Asia/Yekaterinburg',
      lessonReminderMinutes: json['lesson_reminder_minutes'] == null
          ? null
          : _asInt(json['lesson_reminder_minutes']),
      serviceEmailConsent: json['service_email_consent'] != false,
      serviceSmsConsent: json['service_sms_consent'] != false,
      marketingEmailConsent: json['marketing_email_consent'] == true,
      marketingSmsConsent: json['marketing_sms_consent'] == true,
      matrix: matrix(json['matrix']),
      defaults: matrix(json['defaults']),
      overrides: matrix(json['overrides']),
    );
  }

  Map<String, dynamic> toUpdateJson() => {
    'notifications_enabled': notificationsEnabled,
    'quiet_hours_start': quietHoursStart,
    'quiet_hours_end': quietHoursEnd,
    'timezone': timezone,
    'lesson_reminder_minutes': lessonReminderMinutes,
    'service_email_consent': serviceEmailConsent,
    'service_sms_consent': serviceSmsConsent,
    'marketing_email_consent': marketingEmailConsent,
    'marketing_sms_consent': marketingSmsConsent,
    'matrix': matrix,
  };
}

/// Параметр «событие × канал» по умолчанию для роли.
class NotificationRoleDefault {
  const NotificationRoleDefault({
    required this.roleName,
    required this.eventType,
    required this.channel,
    required this.enabled,
  });

  final String roleName;
  final String eventType;
  final String channel;
  final bool enabled;

  factory NotificationRoleDefault.fromJson(Map<String, dynamic> json) {
    return NotificationRoleDefault(
      roleName: json['role_name']?.toString() ?? '',
      eventType: json['event_type']?.toString() ?? '',
      channel: json['channel']?.toString() ?? '',
      enabled: json['enabled'] == true,
    );
  }
}

class CampaignChannelPreview {
  const CampaignChannelPreview({
    required this.enabled,
    required this.selected,
    required this.eligible,
    required this.skipped,
  });

  final bool enabled;
  final bool selected;
  final int eligible;
  final Map<String, int> skipped;

  factory CampaignChannelPreview.fromJson(Map<String, dynamic> json) {
    final skipped = _asMap(json['skipped']);
    return CampaignChannelPreview(
      enabled: json['enabled'] == true,
      selected: json['selected'] == true,
      eligible: _asInt(json['eligible']),
      skipped: {
        for (final entry in skipped.entries) entry.key: _asInt(entry.value),
      },
    );
  }
}

/// Предпросмотр числа получателей рассылки до подтверждения.
class CampaignPreview {
  const CampaignPreview({
    required this.groupId,
    required this.audienceCount,
    required this.channels,
    required this.autoUpdate,
    required this.archived,
  });

  final String groupId;
  final int audienceCount;
  final Map<String, CampaignChannelPreview> channels;
  final bool autoUpdate;
  final bool archived;

  factory CampaignPreview.fromJson(Map<String, dynamic> json) {
    final channels = _asMap(json['channels']);
    return CampaignPreview(
      groupId: json['group_id']?.toString() ?? '',
      audienceCount: _asInt(json['audience_count']),
      channels: {
        for (final entry in channels.entries)
          entry.key: CampaignChannelPreview.fromJson(_asMap(entry.value)),
      },
      autoUpdate: json['auto_update'] == true,
      archived: json['archived'] == true,
    );
  }
}

/// Кампания массовой рассылки и её статистика.
class NotificationCampaignItem {
  const NotificationCampaignItem({
    required this.id,
    required this.groupId,
    required this.title,
    required this.body,
    required this.channels,
    required this.status,
    required this.recipientsCount,
    required this.inAppCount,
    required this.emailCount,
    required this.smsCount,
    required this.pushCount,
    required this.sentCount,
    required this.deliveredCount,
    required this.failedCount,
    required this.suppressedCount,
    this.scheduledAt,
    this.createdAt,
    this.completedAt,
  });

  final String id;
  final String groupId;
  final String title;
  final String body;
  final List<String> channels;
  final String status;
  final int recipientsCount;
  final int inAppCount;
  final int emailCount;
  final int smsCount;
  final int pushCount;
  final int sentCount;
  final int deliveredCount;
  final int failedCount;
  final int suppressedCount;
  final DateTime? scheduledAt;
  final DateTime? createdAt;
  final DateTime? completedAt;

  factory NotificationCampaignItem.fromJson(Map<String, dynamic> json) {
    return NotificationCampaignItem(
      id: json['id']?.toString() ?? '',
      groupId: json['group_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      channels: [
        for (final item in (json['channels'] as List? ?? const []))
          item.toString(),
      ],
      status: json['status']?.toString() ?? 'draft',
      recipientsCount: _asInt(json['recipients_count']),
      inAppCount: _asInt(json['in_app_count']),
      emailCount: _asInt(json['email_count']),
      smsCount: _asInt(json['sms_count']),
      pushCount: _asInt(json['push_count']),
      sentCount: _asInt(json['live_sent'] ?? json['sent_count']),
      deliveredCount: _asInt(json['live_delivered'] ?? json['delivered_count']),
      failedCount: _asInt(json['live_failed'] ?? json['failed_count']),
      suppressedCount: _asInt(
        json['live_suppressed'] ?? json['suppressed_count'],
      ),
      scheduledAt: _asDate(json['scheduled_at']),
      createdAt: _asDate(json['created_at']),
      completedAt: _asDate(json['completed_at']),
    );
  }
}
