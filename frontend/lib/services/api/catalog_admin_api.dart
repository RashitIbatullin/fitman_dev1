import 'base_api.dart';

/// Универсальный HTTP-клиент каталогов `/api/catalog/<path>`.
class CatalogAdminApiService extends BaseApiService {
  CatalogAdminApiService({super.client});

  Future<List<T>> list<T>(
    String path,
    T Function(Map<String, dynamic> json) parse, {
    bool archived = false,
  }) async {
    final data = await get(
      '/api/catalog/$path',
      queryParams: {'archived': archived ? 'true' : 'false'},
    );
    if (data is! List) return <T>[];
    return data
        .whereType<Map>()
        .map((item) => parse(item.cast<String, dynamic>()))
        .toList();
  }

  Future<T> create<T>(
    String path,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    final data = await post('/api/catalog/$path', body: body);
    return parse((data as Map).cast<String, dynamic>());
  }

  Future<T> update<T>(
    String path,
    String id,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    final data = await put('/api/catalog/$path/$id', body: body);
    return parse((data as Map).cast<String, dynamic>());
  }

  Future<void> archive(String path, String id, {required String reason}) async {
    await post(
      '/api/catalog/$path/$id/archive',
      body: {'reason': reason},
    );
  }

  Future<void> unarchive(String path, String id) async {
    await post('/api/catalog/$path/$id/unarchive', body: const {});
  }
}
