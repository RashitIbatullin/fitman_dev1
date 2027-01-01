import 'package:fitman_app/modules/notifications/models/notification_admin_models.dart';

import 'base_api.dart';

/// Пользовательские и административные настройки уведомлений.
class NotificationSettingsApi extends BaseApiService {
  NotificationSettingsApi({super.client});

  Future<NotificationPreferences> getPreferences() async {
    return NotificationPreferences.fromJson(
      Map<String, dynamic>.from(
        await get('/api/notifications/preferences') as Map,
      ),
    );
  }

  Future<NotificationPreferences> updatePreferences(
    Map<String, dynamic> body,
  ) async {
    return NotificationPreferences.fromJson(
      Map<String, dynamic>.from(
        await put('/api/notifications/preferences', body: body) as Map,
      ),
    );
  }

  Future<List<Map<String, dynamic>>> getDevices() async {
    final data = await get('/api/notifications/devices');
    return [
      for (final item in data as List)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<bool> registerDevice({
    required String platform,
    required String token,
    String? appVersion,
  }) async {
    final data = await post(
      '/api/notifications/devices',
      body: {'platform': platform, 'token': token, 'app_version': ?appVersion},
    );
    return data is Map && data['push_enabled'] == true;
  }

  Future<void> deleteDevice(String id) async {
    await delete('/api/notifications/devices/$id');
  }

  Future<List<NotificationChannelSettingsItem>> getChannelSettings() async {
    final data = await get('/api/notifications/channels/settings');
    return [
      for (final item in data as List)
        NotificationChannelSettingsItem.fromJson(
          Map<String, dynamic>.from(item as Map),
        ),
    ];
  }

  Future<NotificationChannelSettingsItem> saveChannelSettings(
    String channel,
    Map<String, dynamic> body,
  ) async {
    final data = await put(
      '/api/notifications/channels/$channel/settings',
      body: body,
    );
    return NotificationChannelSettingsItem.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<Map<String, dynamic>> testChannel(
    String channel, {
    required String recipient,
    String? title,
    String? body,
  }) async {
    final data = await post(
      '/api/notifications/channels/$channel/test',
      body: {'recipient': recipient, 'title': ?title, 'body': ?body},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<NotificationTemplateItem>> getTemplates({
    String? eventType,
    String? channel,
  }) async {
    final data = await get(
      '/api/notifications/templates',
      queryParams: {'event_type': ?eventType, 'channel': ?channel},
    );
    return [
      for (final item in data as List)
        NotificationTemplateItem.fromJson(
          Map<String, dynamic>.from(item as Map),
        ),
    ];
  }

  Future<NotificationTemplateItem> saveTemplate(
    NotificationTemplateItem template,
  ) async {
    final data = await put(
      '/api/notifications/templates',
      body: template.toSaveJson(),
    );
    return NotificationTemplateItem.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<Map<String, dynamic>> testTemplate(
    String id, {
    required String recipient,
  }) async {
    final data = await post(
      '/api/notifications/templates/$id/test',
      body: {'recipient': recipient},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<NotificationDeliveryItem>> getDeliveries({
    String? channel,
    String? status,
    String? eventType,
    String? campaignId,
    DateTime? from,
    DateTime? to,
    int limit = 100,
    int offset = 0,
  }) async {
    final data = await get(
      '/api/notifications/deliveries',
      queryParams: {
        'channel': ?channel,
        'status': ?status,
        'event_type': ?eventType,
        'campaign_id': ?campaignId,
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
        'limit': '$limit',
        'offset': '$offset',
      },
    );
    return [
      for (final item in data as List)
        NotificationDeliveryItem.fromJson(
          Map<String, dynamic>.from(item as Map),
        ),
    ];
  }

  Future<String> exportDeliveries({
    String? channel,
    String? status,
    String? eventType,
  }) {
    return getText(
      '/api/notifications/deliveries/export',
      queryParams: {
        'channel': ?channel,
        'status': ?status,
        'event_type': ?eventType,
      },
    );
  }

  Future<void> retryDelivery(String id) async {
    await post('/api/notifications/deliveries/$id/retry', body: const {});
  }

  Future<void> cancelDelivery(String id) async {
    await post('/api/notifications/deliveries/$id/cancel', body: const {});
  }

  Future<List<NotificationRoleDefault>> getRoleDefaults() async {
    final data = await get('/api/notifications/role-defaults');
    return [
      for (final item in data as List)
        NotificationRoleDefault.fromJson(
          Map<String, dynamic>.from(item as Map),
        ),
    ];
  }

  Future<void> saveRoleDefault({
    required String roleName,
    required String eventType,
    required String channel,
    required bool enabled,
  }) async {
    await put(
      '/api/notifications/role-defaults',
      body: {
        'role_name': roleName,
        'event_type': eventType,
        'channel': channel,
        'enabled': enabled,
      },
    );
  }

  Future<CampaignPreview> previewCampaign({
    required String groupId,
    required List<String> channels,
  }) async {
    final data = await post(
      '/api/notifications/campaigns/preview',
      body: {'group_id': groupId, 'channels': channels},
    );
    return CampaignPreview.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<NotificationCampaignItem> createCampaign({
    required String groupId,
    required String title,
    required String body,
    required List<String> channels,
    DateTime? scheduledAt,
  }) async {
    final data = await post(
      '/api/notifications/campaigns',
      body: {
        'group_id': groupId,
        'title': title,
        'body': body,
        'channels': channels,
        if (scheduledAt != null)
          'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      },
    );
    return NotificationCampaignItem.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<List<NotificationCampaignItem>> getCampaigns(String groupId) async {
    final data = await get(
      '/api/notifications/campaigns',
      queryParams: {'group_id': groupId},
    );
    return [
      for (final item in data as List)
        NotificationCampaignItem.fromJson(
          Map<String, dynamic>.from(item as Map),
        ),
    ];
  }

  Future<void> cancelCampaign(String id) async {
    await post('/api/notifications/campaigns/$id/cancel', body: const {});
  }

  Future<int> retryCampaign(String id) async {
    final data = await post(
      '/api/notifications/campaigns/$id/retry',
      body: const {},
    );
    return (data['retried'] as num?)?.toInt() ?? 0;
  }
}
