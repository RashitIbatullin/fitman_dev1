import 'dart:convert';

/// Состояние сети и синхронизации для глобального индикатора.
enum OfflineNetworkStatus { online, offline, syncing, error }

/// Запись локального кэша набора данных.
class OfflineCacheEntry {
  const OfflineCacheEntry({
    required this.dataset,
    required this.payload,
    required this.syncedAt,
    required this.cursor,
    required this.ownerId,
  });

  final String dataset;
  final List<Map<String, dynamic>> payload;
  final DateTime? syncedAt;
  final String? cursor;
  final String ownerId;

  bool isStale(DateTime now) {
    final synced = syncedAt;
    if (synced == null) return true;
    return now.toUtc().difference(synced.toUtc()) > const Duration(hours: 24);
  }

  factory OfflineCacheEntry.fromMap(Map<String, Object?> map) {
    final rawPayload = map['payload'];
    return OfflineCacheEntry(
      dataset: map['dataset']?.toString() ?? '',
      payload: rawPayload is List
          ? [
              for (final item in rawPayload)
                if (item is Map) Map<String, dynamic>.from(item),
            ]
          : const [],
      syncedAt: DateTime.tryParse(map['syncedAt']?.toString() ?? ''),
      cursor: map['cursor']?.toString(),
      ownerId: map['ownerId']?.toString() ?? '',
    );
  }
}

/// Операция очереди синхронизации.
class PendingSyncOperation {
  const PendingSyncOperation({
    required this.id,
    required this.ownerId,
    required this.entityType,
    required this.entityId,
    required this.operation,
    required this.payload,
    required this.baseVersion,
    required this.attempts,
    required this.status,
    required this.createdAt,
    this.nextRetryAt,
    this.error,
    this.serverOperationId,
    this.serverId,
    this.serverVersion,
    this.serverPayload,
  });

  final String id;
  final String ownerId;
  final String entityType;
  final String entityId;
  final String operation;
  final Map<String, dynamic> payload;
  final int baseVersion;
  final int attempts;
  final String status;
  final DateTime createdAt;
  final DateTime? nextRetryAt;
  final String? error;
  final String? serverOperationId;
  final String? serverId;
  final int? serverVersion;
  final Map<String, dynamic>? serverPayload;

  static const String statusQueued = 'queued';
  static const String statusSyncing = 'syncing';
  static const String statusConflict = 'conflict';
  static const String statusDeadLetter = 'dead_letter';
  static const String statusRejected = 'rejected';

  bool get isTerminal => status == statusRejected;
  bool get needsManualAction =>
      status == statusConflict ||
      status == statusDeadLetter ||
      status == statusRejected;

  PendingSyncOperation copyWith({
    int? baseVersion,
    int? attempts,
    String? status,
    DateTime? nextRetryAt,
    String? error,
    String? serverOperationId,
    String? serverId,
    int? serverVersion,
    Map<String, dynamic>? serverPayload,
    bool clearError = false,
  }) {
    return PendingSyncOperation(
      id: id,
      ownerId: ownerId,
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: payload,
      baseVersion: baseVersion ?? this.baseVersion,
      attempts: attempts ?? this.attempts,
      status: status ?? this.status,
      createdAt: createdAt,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      error: clearError ? null : (error ?? this.error),
      serverOperationId: serverOperationId ?? this.serverOperationId,
      serverId: serverId ?? this.serverId,
      serverVersion: serverVersion ?? this.serverVersion,
      serverPayload: serverPayload ?? this.serverPayload,
    );
  }

  Map<String, dynamic> toJson() => {
    'client_operation_id': id,
    'entity_type': entityType,
    'entity_id': entityId,
    'operation': operation,
    'payload': payload,
    'base_version': baseVersion,
  };

  Map<String, Object?> toMap() => {
    'id': id,
    'ownerId': ownerId,
    'entityType': entityType,
    'entityId': entityId,
    'operation': operation,
    'payload': payload,
    'baseVersion': baseVersion,
    'attempts': attempts,
    'status': status,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'nextRetryAt': nextRetryAt?.toUtc().toIso8601String(),
    'error': error,
    'serverOperationId': serverOperationId,
    'serverId': serverId,
    'serverVersion': serverVersion,
    'serverPayload': serverPayload,
  };

  factory PendingSyncOperation.fromMap(Map<String, Object?> map) {
    final payload = map['payload'];
    final serverPayload = map['serverPayload'];
    return PendingSyncOperation(
      id: map['id']?.toString() ?? '',
      ownerId: map['ownerId']?.toString() ?? '',
      entityType: map['entityType']?.toString() ?? '',
      entityId: map['entityId']?.toString() ?? '',
      operation: map['operation']?.toString() ?? '',
      payload: payload is String
          ? Map<String, dynamic>.from(jsonDecode(payload) as Map)
          : payload is Map
          ? Map<String, dynamic>.from(payload)
          : const {},
      baseVersion: (map['baseVersion'] as num?)?.toInt() ?? 0,
      attempts: (map['attempts'] as num?)?.toInt() ?? 0,
      status: map['status']?.toString() ?? statusQueued,
      createdAt:
          DateTime.tryParse(map['createdAt']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      nextRetryAt: DateTime.tryParse(map['nextRetryAt']?.toString() ?? ''),
      error: map['error']?.toString(),
      serverOperationId: map['serverOperationId']?.toString(),
      serverId: map['serverId']?.toString(),
      serverVersion: (map['serverVersion'] as num?)?.toInt(),
      serverPayload: serverPayload is Map
          ? Map<String, dynamic>.from(serverPayload)
          : null,
    );
  }
}
