import 'dart:convert';

import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

class Integration1CSettingsPage {
  const Integration1CSettingsPage({
    required this.items,
    this.activeProfileId,
  });

  final List<Integration1CSettings> items;
  final String? activeProfileId;
}

class Integration1CQueuePage {
  const Integration1CQueuePage({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<Integration1CQueueItem> items;
  final int total;
  final int limit;
  final int offset;
}

class Integration1CLogPage {
  const Integration1CLogPage({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<Integration1CLogRecord> items;
  final int total;
  final int limit;
  final int offset;
}

/// API интеграции с бухгалтерией / 1С. Доступен только администратору.
class Integration1CApiService extends BaseApiService {
  Integration1CApiService({super.client});

  Future<Integration1CSettingsPage> getSettings() async {
    final data = await get('/api/integrations/1c/settings') as Map;
    final items = (data['items'] as List<dynamic>? ?? const [])
        .map(
          (item) => Integration1CSettings.fromJson(
            (item as Map).map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .toList();
    return Integration1CSettingsPage(
      items: items,
      activeProfileId: data['activeProfileId']?.toString(),
    );
  }

  Future<Integration1CSettings> saveSettings(
    Map<String, dynamic> body,
  ) async {
    final data = await put('/api/integrations/1c/settings', body: body);
    return Integration1CSettings.fromJson(
      (data as Map).map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  Future<Integration1CTestResult> testConnection({String? profileId}) async {
    final data = await post(
      '/api/integrations/1c/test-connection',
      body: {'profileId': ?profileId},
    );
    return Integration1CTestResult.fromJson(
      (data as Map).map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  Future<Integration1CSyncResult> sync({
    String? profileId,
    Iterable<Integration1CEntityType>? entityTypes,
    DateTime? from,
    DateTime? to,
    bool? dryRun,
  }) async {
    final data = await post(
      '/api/integrations/1c/sync',
      body: {
        'profileId': ?profileId,
        if (entityTypes != null)
          'entityTypes': [for (final type in entityTypes) type.wire],
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
        'dryRun': ?dryRun,
      },
    );
    return Integration1CSyncResult.fromJson(
      (data as Map).map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  Future<Integration1CStatus> getStatus({String? profileId}) async {
    final data = await get(
      '/api/integrations/1c/status',
      queryParams: {
        if (profileId != null && profileId.isNotEmpty) 'profileId': profileId,
      },
    );
    return Integration1CStatus.fromJson(
      (data as Map).map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  Future<Integration1CQueuePage> getQueue({
    String? profileId,
    Integration1CQueueStatus? status,
    Integration1CEntityType? entityType,
    Integration1CDirection? direction,
    DateTime? from,
    DateTime? to,
    bool includeArchived = false,
    int limit = 50,
    int offset = 0,
  }) async {
    final data = await get(
      '/api/integrations/1c/queue',
      queryParams: {
        if (profileId != null && profileId.isNotEmpty) 'profileId': profileId,
        if (status != null) 'status': status.wire,
        if (entityType != null) 'entityType': entityType.wire,
        if (direction != null) 'direction': direction.name,
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
        if (includeArchived) 'includeArchived': 'true',
        'limit': limit.toString(),
        'offset': offset.toString(),
      },
    ) as Map;
    return Integration1CQueuePage(
      items: (data['items'] as List<dynamic>? ?? const [])
          .map(
            (item) => Integration1CQueueItem.fromJson(
              (item as Map).map(
                (key, value) => MapEntry(key.toString(), value),
              ),
            ),
          )
          .toList(),
      total: (data['total'] as num?)?.toInt() ?? 0,
      limit: (data['limit'] as num?)?.toInt() ?? limit,
      offset: (data['offset'] as num?)?.toInt() ?? offset,
    );
  }

  Future<Integration1CQueueItem> retryQueueItem(String id) async {
    final data = await post(
      '/api/integrations/1c/queue/$id/retry',
      body: const {},
    );
    return Integration1CQueueItem.fromJson(
      (data as Map).map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  Future<Integration1CQueueItem> cancelQueueItem(String id) async {
    final data = await post(
      '/api/integrations/1c/queue/$id/cancel',
      body: const {},
    );
    return Integration1CQueueItem.fromJson(
      (data as Map).map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  Future<Integration1CLogPage> getLogs({
    String? profileId,
    String? level,
    String? entityType,
    String? event,
    DateTime? from,
    DateTime? to,
    int limit = 50,
    int offset = 0,
  }) async {
    final data = await get(
      '/api/integrations/1c/logs',
      queryParams: {
        if (profileId != null && profileId.isNotEmpty) 'profileId': profileId,
        if (level != null && level.isNotEmpty) 'level': level,
        if (entityType != null && entityType.isNotEmpty)
          'entityType': entityType,
        if (event != null && event.isNotEmpty) 'event': event,
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
        'limit': limit.toString(),
        'offset': offset.toString(),
      },
    ) as Map;
    return Integration1CLogPage(
      items: (data['items'] as List<dynamic>? ?? const [])
          .map(
            (item) => Integration1CLogRecord.fromJson(
              (item as Map).map(
                (key, value) => MapEntry(key.toString(), value),
              ),
            ),
          )
          .toList(),
      total: (data['total'] as num?)?.toInt() ?? 0,
      limit: (data['limit'] as num?)?.toInt() ?? limit,
      offset: (data['offset'] as num?)?.toInt() ?? offset,
    );
  }

  Future<String> exportLogs({
    String? profileId,
    String? level,
    String? entityType,
    String? event,
    DateTime? from,
    DateTime? to,
  }) async {
    final query = <String, String>{
      if (profileId != null && profileId.isNotEmpty) 'profileId': profileId,
      if (level != null && level.isNotEmpty) 'level': level,
      if (entityType != null && entityType.isNotEmpty)
        'entityType': entityType,
      if (event != null && event.isNotEmpty) 'event': event,
      if (from != null) 'from': from.toUtc().toIso8601String(),
      if (to != null) 'to': to.toUtc().toIso8601String(),
    };
    final response = await client.get(
      Uri.parse('${BaseApiService.baseUrl}/api/integrations/1c/logs/export')
          .replace(queryParameters: query.isEmpty ? null : query),
      headers: BaseApiService.headers,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Не удалось экспортировать журнал';
      try {
        final decoded = jsonDecode(response.body) as Map;
        final error = decoded['error'];
        if (error is Map && error['message'] != null) {
          message = error['message'].toString();
        }
      } catch (_) {
        // Оставляем общее сообщение.
      }
      throw ApiException(message, statusCode: response.statusCode);
    }
    return response.body;
  }

  Future<List<Integration1CMapping>> getMappings({
    String? profileId,
    Integration1CMappingEntityType? entityType,
  }) async {
    final data = await get(
      '/api/integrations/1c/mappings',
      queryParams: {
        if (profileId != null && profileId.isNotEmpty) 'profileId': profileId,
        if (entityType != null) 'entityType': entityType.wire,
      },
    ) as Map;
    return (data['items'] as List<dynamic>? ?? const [])
        .map(
          (item) => Integration1CMapping.fromJson(
            (item as Map).map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .toList();
  }

  Future<Integration1CMapping> saveMapping(Map<String, dynamic> body) async {
    final data = await put('/api/integrations/1c/mappings', body: body);
    return Integration1CMapping.fromJson(
      (data as Map).map((key, value) => MapEntry(key.toString(), value)),
    );
  }
}
