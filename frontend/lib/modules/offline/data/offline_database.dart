import 'dart:convert';

import 'package:sembast/sembast.dart';

import 'local_database_factory.dart';
import 'offline_models.dart';

/// Локальное хранилище Sembast: изолированные по пользователю кэш-наборы,
/// очередь операций и служебные курсоры синхронизации.
///
/// `shared_preferences` здесь не используется: он не подходит для
/// структурированного кэша, очередей и больших JSON-наборов.
class OfflineDatabase {
  OfflineDatabase._();

  static final OfflineDatabase instance = OfflineDatabase._();

  Database? _db;
  Future<Database>? _opening;
  static const int maxPendingOperations = 500;

  final StoreRef<String, Map<String, Object?>> _cacheStore =
      StoreRef<String, Map<String, Object?>>('cache_entries');
  final StoreRef<String, Map<String, Object?>> _operationsStore =
      StoreRef<String, Map<String, Object?>>('pending_sync_operations');
  final StoreRef<String, Map<String, Object?>> _metaStore =
      StoreRef<String, Map<String, Object?>>('sync_meta');

  Future<Database> get _database async {
    if (_db != null) return _db!;
    _opening ??= openOfflineDatabase().then((database) {
      _db = database;
      return database;
    });
    return _opening!;
  }

  /// Для unit-тестов: подменить хранилище in-memory базой.
  Future<void> useForTests(Database database) async {
    _db = database;
    _opening = null;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
    _opening = null;
  }

  String _cacheKey(String ownerId, String dataset) => '$ownerId::$dataset';

  /// Сохраняет полный снимок pull. Каждый набор данных получает единое
  /// серверное время синхронизации и курсор; старые лишние записи обрезаются.
  Future<void> savePull({
    required String ownerId,
    required Map<String, dynamic> datasets,
    required String cursor,
    required DateTime syncedAt,
  }) async {
    final database = await _database;
    final syncedIso = syncedAt.toUtc().toIso8601String();
    await database.transaction((txn) async {
      for (final entry in datasets.entries) {
        final raw = entry.value;
        final payload = raw is List
            ? _trimPayload(entry.key, [
                for (final item in raw)
                  if (item is Map) Map<String, dynamic>.from(item),
              ])
            : <Map<String, dynamic>>[];
        await _cacheStore.record(_cacheKey(ownerId, entry.key)).put(txn, {
          'ownerId': ownerId,
          'dataset': entry.key,
          'payload': payload,
          'cursor': cursor,
          'syncedAt': syncedIso,
        });
      }
      await _metaStore.record(ownerId).put(txn, {
        'ownerId': ownerId,
        'lastSyncedAt': syncedIso,
        'cursor': cursor,
        'lastPullAt': syncedIso,
      });
    });
  }

  /// Оптимистичное изменение локального набора после действия пользователя.
  Future<void> updateDataset(
    String ownerId,
    String dataset,
    List<Map<String, dynamic>> Function(List<Map<String, dynamic>>) update,
  ) async {
    final current = await loadDataset(ownerId, dataset);
    final payload = _trimPayload(dataset, update(current.payload));
    final database = await _database;
    await _cacheStore.record(_cacheKey(ownerId, dataset)).put(database, {
      'ownerId': ownerId,
      'dataset': dataset,
      'payload': payload,
      'cursor': current.cursor,
      'syncedAt': current.syncedAt?.toUtc().toIso8601String(),
    });
  }

  Future<OfflineCacheEntry> loadDataset(String ownerId, String dataset) async {
    final database = await _database;
    final row = await _cacheStore
        .record(_cacheKey(ownerId, dataset))
        .get(database);
    if (row == null) {
      return OfflineCacheEntry(
        dataset: dataset,
        payload: const [],
        syncedAt: null,
        cursor: null,
        ownerId: ownerId,
      );
    }
    return OfflineCacheEntry.fromMap(row);
  }

  Future<Map<String, OfflineCacheEntry>> loadAllDatasets(String ownerId) async {
    final database = await _database;
    final rows = await _cacheStore.find(
      database,
      finder: Finder(filter: Filter.equals('ownerId', ownerId)),
    );
    final result = <String, OfflineCacheEntry>{};
    for (final row in rows) {
      final entry = OfflineCacheEntry.fromMap(row.value);
      result[entry.dataset] = entry;
    }
    return result;
  }

  Future<Map<String, Object?>> loadMeta(String ownerId) async {
    final database = await _database;
    return await _metaStore.record(ownerId).get(database) ?? const {};
  }

  Future<void> saveCursor(String ownerId, String cursor) async {
    final database = await _database;
    final meta = await loadMeta(ownerId);
    await _metaStore.record(ownerId).put(database, {
      ...meta,
      'ownerId': ownerId,
      'cursor': cursor,
      'lastPullAt': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> markSynced(String ownerId, DateTime syncedAt) async {
    final database = await _database;
    final meta = await loadMeta(ownerId);
    await _metaStore.record(ownerId).put(database, {
      ...meta,
      'ownerId': ownerId,
      'lastSyncedAt': syncedAt.toUtc().toIso8601String(),
    });
  }

  Future<void> putOperation(PendingSyncOperation operation) async {
    final database = await _database;
    final pending = await pendingOperations(operation.ownerId);
    if (pending.length >= maxPendingOperations &&
        !pending.any((item) => item.id == operation.id)) {
      throw StateError(
        'Очередь синхронизации переполнена ($maxPendingOperations операций). '
        'Подключитесь к сети и дождитесь отправки.',
      );
    }
    await _operationsStore
        .record(operation.id)
        .put(database, operation.toMap());
  }

  Future<void> deleteOperation(String id) async {
    final database = await _database;
    await _operationsStore.record(id).delete(database);
  }

  /// После успешного применения операции сдвигает базовую версию следующих
  /// операций той же сущности, чтобы они не получили ложный конфликт.
  Future<void> advanceEntityBaseVersion(
    String ownerId,
    String entityType,
    String entityId,
    int serverVersion,
  ) async {
    final all = await allOperations(ownerId);
    for (final operation in all) {
      if (operation.entityType == entityType &&
          operation.entityId == entityId &&
          operation.baseVersion < serverVersion &&
          operation.status != PendingSyncOperation.statusRejected &&
          operation.status != PendingSyncOperation.statusConflict) {
        await putOperation(operation.copyWith(baseVersion: serverVersion));
      }
    }
  }

  /// Обновляет версию сущности в кэше после успешной синхронизации.
  Future<void> updateCachedEntityVersion(
    String ownerId,
    String dataset,
    String entityId,
    int serverVersion,
  ) async {
    final entry = await loadDataset(ownerId, dataset);
    final index = entry.payload.indexWhere(
      (item) => item['id']?.toString() == entityId,
    );
    if (index < 0) return;
    final updated = [
      for (var i = 0; i < entry.payload.length; i++)
        if (i == index)
          {...entry.payload[i], 'sync_version': serverVersion}
        else
          entry.payload[i],
    ];
    await updateDataset(ownerId, dataset, (_) => updated);
  }

  Future<List<PendingSyncOperation>> allOperations(String ownerId) async {
    final database = await _database;
    final rows = await _operationsStore.find(
      database,
      finder: Finder(
        filter: Filter.equals('ownerId', ownerId),
        sortOrders: [SortOrder('createdAt'), SortOrder('id')],
      ),
    );
    return [for (final row in rows) PendingSyncOperation.fromMap(row.value)];
  }

  Future<List<PendingSyncOperation>> pendingOperations(String ownerId) async {
    final all = await allOperations(ownerId);
    return [
      for (final operation in all)
        if (!operation.isTerminal) operation,
    ];
  }

  Future<int> pendingCount(String ownerId) async {
    final all = await allOperations(ownerId);
    return all
        .where(
          (operation) =>
              operation.status == PendingSyncOperation.statusQueued ||
              operation.status == PendingSyncOperation.statusSyncing,
        )
        .length;
  }

  Future<int> manualCount(String ownerId) async {
    final all = await allOperations(ownerId);
    return all.where((operation) => operation.needsManualAction).length;
  }

  /// Полная очистка данных пользователя: кэш, очередь, курсоры.
  /// Вызывается при выходе из аккаунта после предупреждения о несинхронизированных
  /// операциях. Чужие данные не затрагиваются.
  Future<void> clearUser(String ownerId) async {
    final database = await _database;
    await database.transaction((txn) async {
      final cacheRows = await _cacheStore.find(
        txn,
        finder: Finder(filter: Filter.equals('ownerId', ownerId)),
      );
      for (final row in cacheRows) {
        await _cacheStore.record(row.key).delete(txn);
      }
      final operationRows = await _operationsStore.find(
        txn,
        finder: Finder(filter: Filter.equals('ownerId', ownerId)),
      );
      for (final row in operationRows) {
        await _operationsStore.record(row.key).delete(txn);
      }
      await _metaStore.record(ownerId).delete(txn);
    });
  }

  /// Удаляет наборы данных пользователей, отличных от [keepOwnerId].
  /// Страховка при смене аккаунта без штатного logout.
  Future<void> clearOtherUsers(String keepOwnerId) async {
    final database = await _database;
    final rows = await _cacheStore.find(database);
    final owners = {
      for (final row in rows)
        if (row.value['ownerId']?.toString() != keepOwnerId)
          row.value['ownerId']?.toString() ?? '',
    };
    final operationRows = await _operationsStore.find(database);
    owners.addAll({
      for (final row in operationRows)
        if (row.value['ownerId']?.toString() != keepOwnerId)
          row.value['ownerId']?.toString() ?? '',
    });
    owners.remove('');
    for (final owner in owners) {
      await clearUser(owner);
    }
  }

  List<Map<String, dynamic>> _trimPayload(
    String dataset,
    List<Map<String, dynamic>> payload,
  ) {
    final limits = <String, int>{
      'messages': 300,
      'calorie_entries': 200,
      'notifications': 100,
      'chats': 100,
      'clients': 200,
    };
    final limit = limits[dataset];
    if (limit != null && payload.length > limit) {
      return payload.sublist(0, limit);
    }
    if (dataset == 'measurements') {
      final counts = <String, int>{};
      final result = <Map<String, dynamic>>[];
      for (final item in payload) {
        final userId = item['user_id']?.toString() ?? '';
        final count = counts[userId] ?? 0;
        if (count < 10) {
          result.add(item);
          counts[userId] = count + 1;
        }
      }
      return result;
    }
    return payload;
  }

  /// Приблизительный размер JSON-кэша пользователя — для диагностики.
  Future<int> cacheSizeBytes(String ownerId) async {
    final datasets = await loadAllDatasets(ownerId);
    var size = 0;
    for (final entry in datasets.values) {
      size += utf8.encode(jsonEncode(entry.payload)).length;
    }
    return size;
  }
}
