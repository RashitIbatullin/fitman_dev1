import 'base_api.dart';

/// HTTP-клиент офлайн-синхронизации и health-check.
class OfflineApi extends BaseApiService {
  OfflineApi({super.client});

  Future<bool> checkHealth() async {
    try {
      final data = await get('/api/health').timeout(const Duration(seconds: 6));
      return data is Map && data['status'] == 'OK';
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> push(
    List<Map<String, dynamic>> operations,
  ) async {
    final data = await post('/api/sync/push', body: {'operations': operations});
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> pull({String? since}) async {
    final data = await get(
      '/api/sync/pull',
      queryParams: since == null || since.isEmpty ? null : {'since': since},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> status() async {
    final data = await get('/api/sync/status');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<List<Map<String, dynamic>>> conflicts() async {
    final data = await get('/api/sync/conflicts');
    return [
      for (final item in data as List)
        if (item is Map) Map<String, dynamic>.from(item),
    ];
  }

  Future<Map<String, dynamic>> resolveConflict(
    String id, {
    required String action,
  }) async {
    final data = await post(
      '/api/sync/conflicts/$id/resolve',
      body: {'action': action},
    );
    return Map<String, dynamic>.from(data as Map);
  }
}
