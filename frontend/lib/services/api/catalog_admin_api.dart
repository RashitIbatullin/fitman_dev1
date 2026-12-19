import 'base_api.dart';

/// Ответы каталогов приходят в camelCase, а общие модели используют
/// snake_case (`field_rename: snake`). Приводим ключи на границе клиента.
Map<String, dynamic> catalogResponseToSnakeCase(Map<String, dynamic> json) {
  return {
    for (final entry in json.entries)
      _camelToSnake(entry.key): _convertKeys(entry.value, toSnake: true),
  };
}

/// Данные карточки из модели (`toJson`, snake_case) нужны полям формы
/// в camelCase.
Map<String, dynamic> catalogItemToCamelCase(Map<String, dynamic> json) {
  return {
    for (final entry in json.entries)
      _snakeToCamel(entry.key): _convertKeys(entry.value, toSnake: false),
  };
}

Object? _convertKeys(Object? value, {required bool toSnake}) {
  if (value is Map) {
    return {
      for (final entry in value.entries)
        (toSnake ? _camelToSnake : _snakeToCamel)(entry.key.toString()):
            _convertKeys(entry.value, toSnake: toSnake),
    };
  }
  if (value is List) {
    return [for (final item in value) _convertKeys(item, toSnake: toSnake)];
  }
  return value;
}

String _camelToSnake(String key) {
  return key.replaceAllMapped(
    RegExp('[A-Z]'),
    (match) => '_${match[0]!.toLowerCase()}',
  );
}

String _snakeToCamel(String key) {
  return key.replaceAllMapped(
    RegExp('_([a-z0-9])'),
    (match) => match[1]!.toUpperCase(),
  );
}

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
        .map(
          (item) =>
              parse(catalogResponseToSnakeCase(item.cast<String, dynamic>())),
        )
        .toList();
  }

  Future<T> create<T>(
    String path,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    final data = await post('/api/catalog/$path', body: body);
    return parse(
      catalogResponseToSnakeCase((data as Map).cast<String, dynamic>()),
    );
  }

  Future<T> update<T>(
    String path,
    String id,
    Map<String, dynamic> body,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    final data = await put('/api/catalog/$path/$id', body: body);
    return parse(
      catalogResponseToSnakeCase((data as Map).cast<String, dynamic>()),
    );
  }

  Future<void> archive(String path, String id, {required String reason}) async {
    await post('/api/catalog/$path/$id/archive', body: {'reason': reason});
  }

  Future<void> unarchive(String path, String id) async {
    await post('/api/catalog/$path/$id/unarchive', body: const {});
  }

  Future<T> clone<T>(
    String path,
    String id,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    final data = await post('/api/catalog/$path/$id/clone', body: const {});
    return parse(
      catalogResponseToSnakeCase((data as Map).cast<String, dynamic>()),
    );
  }
}
