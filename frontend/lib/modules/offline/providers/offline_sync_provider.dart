import 'dart:async';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:fitman_app/modules/offline/data/offline_database.dart';
import 'package:fitman_app/modules/offline/data/offline_models.dart';
import 'package:fitman_app/modules/notifications/providers/notification_providers.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/services/api/base_api.dart';
import 'package:fitman_app/services/api/offline_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Состояние глобального индикатора и очереди синхронизации.
class OfflineSyncState {
  const OfflineSyncState({
    this.status = OfflineNetworkStatus.offline,
    this.pendingCount = 0,
    this.manualCount = 0,
    this.lastSyncedAt,
    this.cacheStale = false,
    this.error,
    this.completionCounter = 0,
    this.dataVersion = 0,
  });

  final OfflineNetworkStatus status;
  final int pendingCount;
  final int manualCount;
  final DateTime? lastSyncedAt;
  final bool cacheStale;
  final String? error;

  /// Увеличивается после успешного завершения синхронизации — UI показывает
  /// сообщение «Все данные синхронизированы».
  final int completionCounter;
  final int dataVersion;

  bool get isSyncing => status == OfflineNetworkStatus.syncing;

  OfflineSyncState copyWith({
    OfflineNetworkStatus? status,
    int? pendingCount,
    int? manualCount,
    DateTime? lastSyncedAt,
    bool? cacheStale,
    String? error,
    bool clearError = false,
    int? completionCounter,
    int? dataVersion,
  }) {
    return OfflineSyncState(
      status: status ?? this.status,
      pendingCount: pendingCount ?? this.pendingCount,
      manualCount: manualCount ?? this.manualCount,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      cacheStale: cacheStale ?? this.cacheStale,
      error: clearError ? null : (error ?? this.error),
      completionCounter: completionCounter ?? this.completionCounter,
      dataVersion: dataVersion ?? this.dataVersion,
    );
  }
}

class OfflineSyncNotifier extends Notifier<OfflineSyncState> {
  static const int _maxAttempts = 8;

  final OfflineApi _api = OfflineApi();
  final Uuid _uuid = const Uuid();

  String? _userId;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _timer;
  bool _syncing = false;

  @override
  OfflineSyncState build() {
    final user = ref.watch(authProvider).value?.user;
    _connectivitySubscription?.cancel();
    _timer?.cancel();
    _connectivitySubscription = null;
    _timer = null;
    _userId = user?.id;
    ref.onDispose(() {
      _connectivitySubscription?.cancel();
      _timer?.cancel();
    });
    if (user == null) {
      return const OfflineSyncState();
    }
    final userId = user.id;
    Future<void>.microtask(() => _initialize(userId));
    return const OfflineSyncState(status: OfflineNetworkStatus.offline);
  }

  Future<void> _initialize(String userId) async {
    try {
      await OfflineDatabase.instance.clearOtherUsers(userId);
      final database = OfflineDatabase.instance;
      final pending = await database.pendingCount(userId);
      final manual = await database.manualCount(userId);
      final meta = await database.loadMeta(userId);
      final lastSyncedAt = DateTime.tryParse(
        meta['lastSyncedAt']?.toString() ?? '',
      );
      if (_userId != userId) return;
      state = state.copyWith(
        pendingCount: pending,
        manualCount: manual,
        lastSyncedAt: lastSyncedAt,
        cacheStale: await _isCacheStale(userId, lastSyncedAt),
      );
      try {
        _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
          (results) {
            if (_userId != userId) return;
            final available = results.any(
              (result) => result != ConnectivityResult.none,
            );
            if (!available) {
              state = state.copyWith(
                status: OfflineNetworkStatus.offline,
                clearError: true,
              );
            } else {
              unawaited(syncNow(manual: false));
            }
          },
        );
      } catch (_) {
        // Web/тестовая среда может не поддерживать плагин — остаётся
        // периодическая проверка health.
      }
      _timer = Timer.periodic(
        const Duration(seconds: 45),
        (_) => unawaited(syncNow(manual: false)),
      );
      await syncNow(manual: false);
    } catch (error) {
      if (_userId != userId) return;
      state = state.copyWith(
        status: OfflineNetworkStatus.error,
        error: 'Не удалось инициализировать офлайн-хранилище: $error',
      );
    }
  }

  Future<bool> _isCacheStale(String userId, DateTime? lastSyncedAt) async {
    if (lastSyncedAt == null) return false;
    if (DateTime.now().toUtc().difference(lastSyncedAt.toUtc()) >
        const Duration(hours: 24)) {
      return true;
    }
    final datasets = await OfflineDatabase.instance.loadAllDatasets(userId);
    final now = DateTime.now().toUtc();
    return datasets.values.any(
      (entry) => entry.payload.isNotEmpty && entry.isStale(now),
    );
  }

  /// Ручной pull-to-refresh, возврат из фона или автоматический триггер.
  Future<void> syncNow({bool manual = true}) async {
    final userId = _userId;
    if (userId == null || _syncing) return;
    _syncing = true;
    var completed = false;
    try {
      final healthy = await _api.checkHealth();
      if (!healthy) {
        state = state.copyWith(
          status: OfflineNetworkStatus.offline,
          cacheStale: await _isCacheStale(userId, state.lastSyncedAt),
          clearError: true,
        );
        return;
      }
      final hadPending = state.pendingCount > 0;
      state = state.copyWith(
        status: OfflineNetworkStatus.syncing,
        clearError: true,
      );
      final canContinue = await _pushQueue(userId);
      if (!canContinue) return;
      final pull = await _api.pull();
      final serverTime =
          DateTime.tryParse(pull['server_time']?.toString() ?? '') ??
          DateTime.now().toUtc();
      final cursor = pull['cursor']?.toString() ?? serverTime.toIso8601String();
      await OfflineDatabase.instance.savePull(
        ownerId: userId,
        datasets: Map<String, dynamic>.from(
          pull['datasets'] as Map? ?? const {},
        ),
        cursor: cursor,
        syncedAt: serverTime,
      );
      await OfflineDatabase.instance.markSynced(userId, serverTime);
      final pending = await OfflineDatabase.instance.pendingCount(userId);
      final manualCount = await OfflineDatabase.instance.manualCount(userId);
      if (_userId != userId) return;
      completed = hadPending && pending == 0 && manualCount == 0;
      state = state.copyWith(
        status: OfflineNetworkStatus.online,
        pendingCount: pending,
        manualCount: manualCount,
        lastSyncedAt: serverTime,
        cacheStale: false,
        clearError: true,
        completionCounter: completed
            ? state.completionCounter + 1
            : state.completionCounter,
        dataVersion: state.dataVersion + 1,
      );
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadNotificationsCountProvider);
    } on ApiException catch (error) {
      await _handleSyncError(userId, error);
    } catch (error) {
      if (_userId != userId) return;
      state = state.copyWith(
        status: OfflineNetworkStatus.error,
        error: 'Ошибка синхронизации: $error',
      );
    } finally {
      _syncing = false;
    }
  }

  Future<void> _handleSyncError(String userId, ApiException error) async {
    if (_userId != userId) return;
    final status = error.statusCode;
    if (status == 401 || status == 403) {
      // Токен истёк/отозван: очередь не отправляем, локальный кэш не стираем.
      state = state.copyWith(
        status: OfflineNetworkStatus.error,
        error: 'Сессия истекла. Войдите снова, чтобы продолжить синхронизацию.',
      );
      return;
    }
    final offline = status == null || status == 0;
    state = state.copyWith(
      status: offline
          ? OfflineNetworkStatus.offline
          : OfflineNetworkStatus.error,
      error: error.message,
      cacheStale: await _isCacheStale(userId, state.lastSyncedAt),
    );
  }

  /// Возвращает false, если синхронизацию нужно остановить (401/403 или
  /// недоступность API).
  Future<bool> _pushQueue(String userId) async {
    final database = OfflineDatabase.instance;
    for (var iteration = 0; iteration < 30; iteration++) {
      final all = await database.allOperations(userId);
      final now = DateTime.now().toUtc();
      final batch = <PendingSyncOperation>[];
      final seenEntities = <String>{};
      for (final operation in all) {
        final key = '${operation.entityType}:${operation.entityId}';
        if (seenEntities.contains(key)) continue;
        seenEntities.add(key);
        final statusActive =
            operation.status == PendingSyncOperation.statusQueued ||
            operation.status == PendingSyncOperation.statusSyncing;
        if (!statusActive) continue;
        final due =
            operation.nextRetryAt == null ||
            !operation.nextRetryAt!.toUtc().isAfter(now);
        if (!due) continue;
        batch.add(operation);
      }
      if (batch.isEmpty) return true;

      Map<String, dynamic> response;
      try {
        response = await _api.push([
          for (final operation in batch) operation.toJson(),
        ]);
      } on ApiException catch (error) {
        final status = error.statusCode;
        if (status == 401 || status == 403) {
          state = state.copyWith(
            status: OfflineNetworkStatus.error,
            error:
                'Сессия истекла. Войдите снова, чтобы продолжить синхронизацию.',
          );
          return false;
        }
        if (status == null || status == 0 || status == 429 || status >= 500) {
          for (final operation in batch) {
            await _scheduleRetry(database, operation, error.message);
          }
          await _refreshCounts(userId);
          state = state.copyWith(
            status: status == null || status == 0
                ? OfflineNetworkStatus.offline
                : OfflineNetworkStatus.error,
            error: error.message,
          );
          return false;
        }
        // Ошибка валидации самого батча (4xx): не повторяем бесконечно.
        for (final operation in batch) {
          await database.putOperation(
            operation.copyWith(
              status: PendingSyncOperation.statusRejected,
              error: error.message,
              attempts: operation.attempts + 1,
            ),
          );
        }
        await _refreshCounts(userId);
        continue;
      }

      final results = <String, Map<String, dynamic>>{};
      for (final item in (response['results'] as List? ?? const [])) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          results[map['client_operation_id']?.toString() ?? ''] = map;
        }
      }
      var processedAny = false;
      for (final operation in batch) {
        final result = results[operation.id];
        if (result == null) {
          await _scheduleRetry(
            database,
            operation,
            'Сервер не вернул результат по операции',
          );
          processedAny = true;
          continue;
        }
        final status = result['status']?.toString();
        if (status == 'applied' || status == 'duplicate') {
          await _markApplied(database, userId, operation, result);
          processedAny = true;
        } else if (status == 'conflict') {
          await database.putOperation(
            operation.copyWith(
              status: PendingSyncOperation.statusConflict,
              error: result['error']?.toString() ?? 'Конфликт синхронизации',
              serverVersion: (result['server_version'] as num?)?.toInt(),
              serverPayload: result['server_payload'] is Map
                  ? Map<String, dynamic>.from(result['server_payload'] as Map)
                  : null,
              serverOperationId: result['id']?.toString(),
            ),
          );
          processedAny = true;
        } else if (status == 'rejected') {
          await database.putOperation(
            operation.copyWith(
              status: PendingSyncOperation.statusRejected,
              error: result['error']?.toString() ?? 'Операция отклонена',
              attempts: operation.attempts + 1,
            ),
          );
          processedAny = true;
        } else {
          await _scheduleRetry(
            database,
            operation,
            result['error']?.toString() ?? 'Неизвестный ответ сервера',
          );
          processedAny = true;
        }
      }
      await _refreshCounts(userId);
      if (!processedAny) break;
      if (state.status == OfflineNetworkStatus.offline ||
          state.status == OfflineNetworkStatus.error) {
        return false;
      }
    }
    return true;
  }

  Future<void> _markApplied(
    OfflineDatabase database,
    String userId,
    PendingSyncOperation operation,
    Map<String, dynamic> result,
  ) async {
    final serverVersion = (result['server_version'] as num?)?.toInt();
    final serverId = result['server_id']?.toString() ?? operation.entityId;
    if (serverVersion != null) {
      await database.advanceEntityBaseVersion(
        userId,
        operation.entityType,
        operation.entityId,
        serverVersion,
      );
      final dataset = switch (operation.entityType) {
        'lesson' => 'schedule',
        'calorie_entry' => 'calorie_entries',
        'anthropometry' => 'measurements',
        'chat_message' => 'messages',
        _ => null,
      };
      if (dataset != null) {
        await database.updateCachedEntityVersion(
          userId,
          dataset,
          operation.entityId,
          serverVersion,
        );
      }
    }
    await database.deleteOperation(operation.id);
    if (serverId != operation.entityId) {
      // Сервер мог вернуть существующий id (например, вес с той же
      // секундой). Локальная запись останется до следующего pull, который
      // заменит набор данных авторитетным снимком.
    }
  }

  Future<void> _scheduleRetry(
    OfflineDatabase database,
    PendingSyncOperation operation,
    String message,
  ) async {
    final attempts = operation.attempts + 1;
    final delaySeconds = min(30 * pow(2, attempts - 1).toInt(), 3600);
    final dead = attempts >= _maxAttempts;
    await database.putOperation(
      operation.copyWith(
        attempts: attempts,
        status: dead
            ? PendingSyncOperation.statusDeadLetter
            : PendingSyncOperation.statusQueued,
        nextRetryAt: dead
            ? null
            : DateTime.now().toUtc().add(Duration(seconds: delaySeconds)),
        error: message,
      ),
    );
  }

  Future<void> _refreshCounts(String userId) async {
    final database = OfflineDatabase.instance;
    final pending = await database.pendingCount(userId);
    final manual = await database.manualCount(userId);
    if (_userId != userId) return;
    state = state.copyWith(pendingCount: pending, manualCount: manual);
  }

  /// Ручной повтор «застрявшей»/отклонённой операции.
  Future<void> retryOperation(String id) async {
    final userId = _userId;
    if (userId == null) return;
    final all = await OfflineDatabase.instance.allOperations(userId);
    for (final operation in all) {
      if (operation.id != id) continue;
      await OfflineDatabase.instance.putOperation(
        operation.copyWith(
          status: PendingSyncOperation.statusQueued,
          attempts: 0,
          nextRetryAt: DateTime.now().toUtc(),
          clearError: true,
        ),
      );
    }
    await _refreshCounts(userId);
    await syncNow(manual: true);
  }

  Future<void> deleteOperation(String id) async {
    final userId = _userId;
    if (userId == null) return;
    await OfflineDatabase.instance.deleteOperation(id);
    await _refreshCounts(userId);
  }

  /// Разрешение локального конфликта. Для администратора/менеджера
  /// используется серверный id операции, полученный в списке конфликтов.
  Future<void> resolveConflict({
    required String conflictId,
    required String action,
    String? localOperationId,
  }) async {
    final userId = _userId;
    if (userId == null) return;
    final response = await _api.resolveConflict(conflictId, action: action);
    if (response['status'] == 'resolved' && localOperationId != null) {
      await OfflineDatabase.instance.deleteOperation(localOperationId);
    }
    await _refreshCounts(userId);
    await syncNow(manual: true);
  }

  Future<List<Map<String, dynamic>>> loadServerConflicts() {
    return _api.conflicts();
  }

  Future<void> onAppResumed() => syncNow(manual: false);

  String newOperationId() => _uuid.v4();
}

final offlineSyncProvider =
    NotifierProvider<OfflineSyncNotifier, OfflineSyncState>(
      OfflineSyncNotifier.new,
    );
