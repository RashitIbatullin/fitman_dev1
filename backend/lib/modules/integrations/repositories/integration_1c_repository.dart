import 'dart:convert';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:uuid/uuid.dart';

/// Настройки вместе с шифротекстом секрета. Наружу не сериализуется.
class Integration1CStoredSettings {
  const Integration1CStoredSettings({
    required this.settings,
    this.credentialsEncrypted,
  });

  final Integration1CSettings settings;
  final String? credentialsEncrypted;
}

/// Фильтры очереди обмена.
class Integration1CQueueFilter {
  const Integration1CQueueFilter({
    this.profileId,
    this.status,
    this.entityType,
    this.direction,
    this.from,
    this.to,
    this.includeArchived = false,
    this.limit = 50,
    this.offset = 0,
  });

  final String? profileId;
  final Integration1CQueueStatus? status;
  final Integration1CEntityType? entityType;
  final Integration1CDirection? direction;
  final DateTime? from;
  final DateTime? to;
  final bool includeArchived;
  final int limit;
  final int offset;
}

/// Фильтры журнала синхронизации.
class Integration1CLogFilter {
  const Integration1CLogFilter({
    this.profileId,
    this.level,
    this.event,
    this.entityType,
    this.from,
    this.to,
    this.limit = 50,
    this.offset = 0,
  });

  final String? profileId;
  final String? level;
  final String? event;
  final String? entityType;
  final DateTime? from;
  final DateTime? to;
  final int limit;
  final int offset;
}

/// Страница очереди/журнала.
class Integration1CPage<T> {
  const Integration1CPage({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  final List<T> items;
  final int total;
  final int limit;
  final int offset;
}

/// Доступ к таблицам интеграции с 1С.
class Integration1CRepository {
  Integration1CRepository(this._db);

  final Database _db;
  static const Uuid _uuid = Uuid();

  // -------------------------------------------------------------------------
  // Настройки
  // -------------------------------------------------------------------------

  Future<List<Integration1CSettings>> listSettings() async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      'SELECT * FROM integration_1c_settings ORDER BY is_active DESC, created_at',
    );
    return rows.map((row) => _settings(row.toColumnMap())).toList();
  }

  Future<Integration1CStoredSettings?> getStoredSettings(String id) async {
    final conn = await _db.connection;
    return _getStoredSettings(id, session: conn);
  }

  Future<Integration1CStoredSettings?> getActiveStoredSettings() async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      'SELECT * FROM integration_1c_settings WHERE is_active LIMIT 1',
    );
    if (rows.isEmpty) return null;
    final row = rows.first.toColumnMap();
    return Integration1CStoredSettings(
      settings: _settings(row),
      credentialsEncrypted: row['credentials_encrypted'] as String?,
    );
  }

  Future<Integration1CStoredSettings?> _getStoredSettings(
    String id, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named(
        'SELECT * FROM integration_1c_settings WHERE id = CAST(@id AS uuid)',
      ),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    final row = rows.first.toColumnMap();
    return Integration1CStoredSettings(
      settings: _settings(row),
      credentialsEncrypted: row['credentials_encrypted'] as String?,
    );
  }

  /// Создаёт или обновляет профиль. Если профиль активен, остальные
  /// деактивируются в той же транзакции.
  Future<Integration1CSettings> saveSettings({
    required Integration1CSettings settings,
    required String? credentialsEncrypted,
    required String? actorId,
  }) async {
    final id = settings.id.isEmpty ? _uuid.v4() : settings.id;
    final saved = await _db.runTx((session) async {
      if (settings.isActive) {
        await session.execute(
          Sql.named('''
            UPDATE integration_1c_settings
               SET is_active = false, updated_at = now()
             WHERE is_active AND id <> CAST(@id AS uuid)
          '''),
          parameters: {'id': id},
        );
      }

      final exists = await _getStoredSettings(id, session: session);
      if (exists == null) {
        await session.execute(
          Sql.named('''
            INSERT INTO integration_1c_settings (
              id, name, base_url, auth_type, username, credential_env_var,
              credentials_encrypted, verify_tls, timeout_seconds, is_active,
              auto_sync_enabled, sync_interval_minutes, batch_size,
              max_attempts, retry_base_delay_seconds, retry_max_delay_seconds,
              dry_run, sync_clients, sync_payments, sync_subscriptions,
              sync_services, sync_corporate_clients, sync_employees,
              sync_equipment, allow_client_updates_from_1c,
              allow_subscription_updates_from_1c,
              allow_employee_updates_from_1c, allow_equipment_updates_from_1c,
              service_payload_mode, payment_document_type,
              payment_incoming_document_type, subscription_document_type,
              service_document_type, queue_retention_days, log_retention_days,
              async_poll_enabled, poll_interval_seconds, max_poll_attempts, config,
              created_by, updated_by
            ) VALUES (
              CAST(@id AS uuid), @name, @baseUrl, @authType, @username,
              @credentialEnvVar, @credentials, @verifyTls, @timeoutSeconds,
              @isActive, @autoSyncEnabled, @syncIntervalMinutes, @batchSize,
              @maxAttempts, @retryBaseDelaySeconds, @retryMaxDelaySeconds,
              @dryRun, @syncClients, @syncPayments, @syncSubscriptions,
              @syncServices, @syncCorporateClients, @syncEmployees,
              @syncEquipment, @allowClientUpdates, @allowSubscriptionUpdates,
              @allowEmployeeUpdates, @allowEquipmentUpdates,
              @servicePayloadMode, @paymentDocumentType,
              @paymentIncomingDocumentType, @subscriptionDocumentType,
              @serviceDocumentType, @queueRetentionDays, @logRetentionDays,
              @asyncPollEnabled, @pollIntervalSeconds, @maxPollAttempts,
              CAST(@config AS jsonb),
              CAST(@actorId AS uuid), CAST(@actorId AS uuid)
            )
          '''),
          parameters: _settingsParameters(
            settings,
            id: id,
            credentialsEncrypted: credentialsEncrypted,
            actorId: actorId,
          ),
        );
      } else {
        await session.execute(
          Sql.named('''
            UPDATE integration_1c_settings SET
              name = @name,
              base_url = @baseUrl,
              auth_type = @authType,
              username = @username,
              credential_env_var = @credentialEnvVar,
              credentials_encrypted = @credentials,
              verify_tls = @verifyTls,
              timeout_seconds = @timeoutSeconds,
              is_active = @isActive,
              auto_sync_enabled = @autoSyncEnabled,
              sync_interval_minutes = @syncIntervalMinutes,
              batch_size = @batchSize,
              max_attempts = @maxAttempts,
              retry_base_delay_seconds = @retryBaseDelaySeconds,
              retry_max_delay_seconds = @retryMaxDelaySeconds,
              dry_run = @dryRun,
              sync_clients = @syncClients,
              sync_payments = @syncPayments,
              sync_subscriptions = @syncSubscriptions,
              sync_services = @syncServices,
              sync_corporate_clients = @syncCorporateClients,
              sync_employees = @syncEmployees,
              sync_equipment = @syncEquipment,
              allow_client_updates_from_1c = @allowClientUpdates,
              allow_subscription_updates_from_1c = @allowSubscriptionUpdates,
              allow_employee_updates_from_1c = @allowEmployeeUpdates,
              allow_equipment_updates_from_1c = @allowEquipmentUpdates,
              service_payload_mode = @servicePayloadMode,
              payment_document_type = @paymentDocumentType,
              payment_incoming_document_type = @paymentIncomingDocumentType,
              subscription_document_type = @subscriptionDocumentType,
              service_document_type = @serviceDocumentType,
              queue_retention_days = @queueRetentionDays,
              log_retention_days = @logRetentionDays,
              async_poll_enabled = @asyncPollEnabled,
              poll_interval_seconds = @pollIntervalSeconds,
              max_poll_attempts = @maxPollAttempts,
              config = CAST(@config AS jsonb),
              updated_by = CAST(@actorId AS uuid),
              updated_at = now()
            WHERE id = CAST(@id AS uuid)
          '''),
          parameters: _settingsParameters(
            settings,
            id: id,
            credentialsEncrypted: credentialsEncrypted,
            actorId: actorId,
          ),
        );
      }
      final saved = await _getStoredSettings(id, session: session);
      if (saved == null) {
        throw const NotFoundException('Профиль интеграции не сохранён');
      }
      return saved.settings.copyWith(id: id);
    });
    return saved;
  }

  Map<String, dynamic> _settingsParameters(
    Integration1CSettings s, {
    required String id,
    required String? credentialsEncrypted,
    required String? actorId,
  }) {
    return {
      'id': id,
      'name': s.name,
      'baseUrl': s.baseUrl,
      'authType': s.authType.wire,
      'username': s.username,
      'credentialEnvVar': s.credentialEnvVar,
      'credentials': credentialsEncrypted,
      'verifyTls': s.verifyTls,
      'timeoutSeconds': s.timeoutSeconds,
      'isActive': s.isActive,
      'autoSyncEnabled': s.autoSyncEnabled,
      'syncIntervalMinutes': s.syncIntervalMinutes,
      'batchSize': s.batchSize,
      'maxAttempts': s.maxAttempts,
      'retryBaseDelaySeconds': s.retryBaseDelaySeconds,
      'retryMaxDelaySeconds': s.retryMaxDelaySeconds,
      'dryRun': s.dryRun,
      'syncClients': s.syncClients,
      'syncPayments': s.syncPayments,
      'syncSubscriptions': s.syncSubscriptions,
      'syncServices': s.syncServices,
      'syncCorporateClients': s.syncCorporateClients,
      'syncEmployees': s.syncEmployees,
      'syncEquipment': s.syncEquipment,
      'allowClientUpdates': s.allowClientUpdatesFrom1c,
      'allowSubscriptionUpdates': s.allowSubscriptionUpdatesFrom1c,
      'allowEmployeeUpdates': s.allowEmployeeUpdatesFrom1c,
      'allowEquipmentUpdates': s.allowEquipmentUpdatesFrom1c,
      'servicePayloadMode': s.servicePayloadMode,
      'paymentDocumentType': s.paymentDocumentType,
      'paymentIncomingDocumentType': s.paymentIncomingDocumentType,
      'subscriptionDocumentType': s.subscriptionDocumentType,
      'serviceDocumentType': s.serviceDocumentType,
      'queueRetentionDays': s.queueRetentionDays,
      'logRetentionDays': s.logRetentionDays,
      'asyncPollEnabled': s.asyncPollEnabled,
      'pollIntervalSeconds': s.pollIntervalSeconds,
      'maxPollAttempts': s.maxPollAttempts,
      'config': jsonEncode(s.config),
      'actorId': actorId,
    };
  }

  Future<void> saveConnectionTest({
    required String id,
    required bool ok,
    required String message,
    String? error,
  }) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE integration_1c_settings
           SET last_test_at = now(), last_test_ok = @ok,
               last_test_message = @message, last_error = @error,
               updated_at = now()
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'ok': ok,
        'message': message,
        'error': error,
      },
    );
  }

  Future<void> markRun({
    required String profileId,
    required bool success,
    String? error,
    bool auto = false,
  }) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE integration_1c_settings
           SET last_attempt_at = now(),
               last_success_at = CASE WHEN @success THEN now() ELSE last_success_at END,
               last_error = @error,
               last_auto_run_at = CASE WHEN @auto THEN now() ELSE last_auto_run_at END,
               updated_at = now()
         WHERE id = CAST(@profileId AS uuid)
      '''),
      parameters: {
        'profileId': profileId,
        'success': success,
        'error': error,
        'auto': auto,
      },
    );
  }

  Future<void> touchAutoRun(String profileId) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE integration_1c_settings
           SET last_auto_run_at = now(), updated_at = now()
         WHERE id = CAST(@profileId AS uuid)
      '''),
      parameters: {'profileId': profileId},
    );
  }

  Future<List<String>> autoProfilesDue() async {
    final conn = await _db.connection;
    final rows = await conn.execute('''
      SELECT id
        FROM integration_1c_settings
       WHERE is_active
         AND auto_sync_enabled
         AND (
           last_auto_run_at IS NULL
           OR last_auto_run_at <= now() - make_interval(mins => sync_interval_minutes)
         )
       ORDER BY created_at
    ''');
    return rows.map((row) => row[0].toString()).toList();
  }

  // -------------------------------------------------------------------------
  // Очередь
  // -------------------------------------------------------------------------

  Future<Integration1CPage<Integration1CQueueItem>> listQueue(
    Integration1CQueueFilter filter,
  ) async {
    final conn = await _db.connection;
    final where = <String>[];
    final parameters = <String, dynamic>{
      'limit': filter.limit,
      'offset': filter.offset,
    };
    if (filter.profileId != null) {
      where.add('profile_id = CAST(@profileId AS uuid)');
      parameters['profileId'] = filter.profileId;
    }
    if (filter.status != null) {
      where.add('status = @status');
      parameters['status'] = filter.status!.wire;
    }
    if (filter.entityType != null) {
      where.add('entity_type = @entityType');
      parameters['entityType'] = filter.entityType!.wire;
    }
    if (filter.direction != null) {
      where.add('direction = @direction');
      parameters['direction'] = filter.direction!.name;
    }
    if (filter.from != null) {
      where.add('created_at >= @from');
      parameters['from'] = filter.from;
    }
    if (filter.to != null) {
      where.add('created_at < @to');
      parameters['to'] = filter.to;
    }
    if (!filter.includeArchived) {
      where.add('archived_at IS NULL');
    }
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    final countParameters = Map<String, dynamic>.from(parameters)
      ..remove('limit')
      ..remove('offset');
    final count = await conn.execute(
      Sql.named('SELECT COUNT(*) FROM integration_1c_queue $whereClause'),
      parameters: countParameters,
    );
    final rows = await conn.execute(
      Sql.named('''
        SELECT * FROM integration_1c_queue
        $whereClause
        ORDER BY created_at DESC, id DESC
        LIMIT @limit OFFSET @offset
      '''),
      parameters: parameters,
    );
    return Integration1CPage(
      items: rows.map((row) => _queue(row.toColumnMap())).toList(),
      total: (count.first[0] as num).toInt(),
      limit: filter.limit,
      offset: filter.offset,
    );
  }

  Future<Integration1CQueueItem?> getQueueItem(
    String id, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final rows = await conn.execute(
      Sql.named(
        'SELECT * FROM integration_1c_queue WHERE id = CAST(@id AS uuid)',
      ),
      parameters: {'id': id},
    );
    if (rows.isEmpty) return null;
    return _queue(rows.first.toColumnMap());
  }

  Future<Integration1CQueueItem?> getQueueByEventId({
    required String profileId,
    required String eventId,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT * FROM integration_1c_queue
         WHERE profile_id = CAST(@profileId AS uuid)
           AND idempotency_key = @key
      '''),
      parameters: {
        'profileId': profileId,
        'key': 'incoming:$eventId',
      },
    );
    if (rows.isEmpty) return null;
    return _queue(rows.first.toColumnMap());
  }

  /// Атомарно захватывает пачку исходящих задач с сохранением порядка
  /// по одной сущности. Просроченные lease возвращаются в работу.
  Future<List<Integration1CQueueItem>> claimOutgoing({
    required String profileId,
    required int limit,
    required int leaseSeconds,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        WITH candidates AS (
          SELECT q.id
            FROM integration_1c_queue q
           WHERE q.profile_id = CAST(@profileId AS uuid)
             AND q.direction = 'outgoing'
             AND q.archived_at IS NULL
             AND (
               (
                 q.status IN ('pending', 'failed')
                 AND q.next_retry_at <= now()
               )
               OR (
                 q.status = 'processing'
                 AND (q.lease_until IS NULL OR q.lease_until < now())
               )
             )
             AND NOT EXISTS (
               SELECT 1
                 FROM integration_1c_queue earlier
                WHERE earlier.profile_id = q.profile_id
                  AND earlier.direction = 'outgoing'
                  AND earlier.entity_type = q.entity_type
                  AND earlier.entity_id = q.entity_id
                  AND (
                    earlier.created_at < q.created_at
                    OR (earlier.created_at = q.created_at AND earlier.id < q.id)
                  )
                  AND earlier.status NOT IN ('confirmed', 'cancelled', 'skipped')
             )
           ORDER BY q.created_at, q.id
           LIMIT @limit
           FOR UPDATE SKIP LOCKED
        )
        UPDATE integration_1c_queue q
           SET status = 'processing',
               attempt_count = q.attempt_count + 1,
               processing_started_at = now(),
               lease_until = now() + make_interval(secs => @leaseSeconds),
               updated_at = now()
          FROM candidates c
         WHERE q.id = c.id
        RETURNING q.*
      '''),
      parameters: {
        'profileId': profileId,
        'limit': limit,
        'leaseSeconds': leaseSeconds,
      },
    );
    final items = rows.map((row) => _queue(row.toColumnMap())).toList()
      ..sort((a, b) {
        final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final byDate = left.compareTo(right);
        return byDate != 0 ? byDate : a.id.compareTo(b.id);
      });
    return items;
  }

  /// Захватывает входящие события для обработки.
  Future<List<Integration1CQueueItem>> claimIncoming({
    required String profileId,
    required int limit,
    required int leaseSeconds,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        WITH candidates AS (
          SELECT q.id
            FROM integration_1c_queue q
           WHERE q.profile_id = CAST(@profileId AS uuid)
             AND q.direction = 'incoming'
             AND q.archived_at IS NULL
             AND (
               (
                 q.status IN ('pending', 'failed')
                 AND q.next_retry_at <= now()
               )
               OR (
                 q.status = 'processing'
                 AND (q.lease_until IS NULL OR q.lease_until < now())
               )
             )
           ORDER BY q.created_at, q.id
           LIMIT @limit
           FOR UPDATE SKIP LOCKED
        )
        UPDATE integration_1c_queue q
           SET status = 'processing',
               attempt_count = q.attempt_count + 1,
               processing_started_at = now(),
               lease_until = now() + make_interval(secs => @leaseSeconds),
               updated_at = now()
          FROM candidates c
         WHERE q.id = c.id
        RETURNING q.*
      '''),
      parameters: {
        'profileId': profileId,
        'limit': limit,
        'leaseSeconds': leaseSeconds,
      },
    );
    return rows.map((row) => _queue(row.toColumnMap())).toList();
  }

  /// Захватывает отправленные задачи для опроса статуса асинхронной операции.
  Future<List<Integration1CQueueItem>> claimSentForPoll({
    required String profileId,
    required int limit,
    required int leaseSeconds,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        WITH candidates AS (
          SELECT q.id
            FROM integration_1c_queue q
           WHERE q.profile_id = CAST(@profileId AS uuid)
             AND q.direction = 'outgoing'
             AND q.status = 'sent'
             AND q.external_operation_id IS NOT NULL
             AND q.next_retry_at <= now()
             AND (q.lease_until IS NULL OR q.lease_until < now())
             AND q.correlation_id IN (
               SELECT DISTINCT q2.correlation_id
                 FROM integration_1c_queue q2
                WHERE q2.profile_id = CAST(@profileId AS uuid)
                  AND q2.status = 'sent'
                  AND q2.external_operation_id IS NOT NULL
                  AND q2.next_retry_at <= now()
                  AND (q2.lease_until IS NULL OR q2.lease_until < now())
             )
           ORDER BY q.created_at, q.id
           LIMIT @limit
           FOR UPDATE SKIP LOCKED
        )
        UPDATE integration_1c_queue q
           SET lease_until = now() + make_interval(secs => @leaseSeconds),
               poll_attempt_count = q.poll_attempt_count + 1,
               updated_at = now()
          FROM candidates c
         WHERE q.id = c.id
        RETURNING q.*
      '''),
      parameters: {
        'profileId': profileId,
        'limit': limit,
        'leaseSeconds': leaseSeconds,
      },
    );
    return rows.map((row) => _queue(row.toColumnMap())).toList();
  }

  Future<void> assignCorrelation({
    required List<String> ids,
    required String correlationId,
  }) async {
    if (ids.isEmpty) return;
    final conn = await _db.connection;
    for (final id in ids) {
      await conn.execute(
        Sql.named('''
          UPDATE integration_1c_queue
             SET correlation_id = CAST(@correlationId AS uuid), updated_at = now()
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': id, 'correlationId': correlationId},
      );
    }
  }

  Future<void> markRetry({
    required String id,
    required String error,
    int? httpStatus,
    Map<String, dynamic>? response,
    required DateTime nextRetryAt,
  }) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE integration_1c_queue
           SET status = 'failed', last_error = @error,
               last_http_status = @httpStatus,
               response = CAST(@response AS jsonb),
               next_retry_at = @nextRetryAt,
               lease_until = NULL, updated_at = now()
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'error': error,
        'httpStatus': httpStatus,
        'response': response == null ? null : jsonEncode(response),
        'nextRetryAt': nextRetryAt,
      },
    );
  }

  Future<void> markTerminal({
    required String id,
    required Integration1CQueueStatus status,
    String? error,
    int? httpStatus,
    Map<String, dynamic>? response,
    bool confirmed = false,
    bool skipped = false,
  }) async {
    final conn = await _db.connection;
    final values = <String>[
      'status = @status',
      'last_error = @error',
      'last_http_status = @httpStatus',
      'response = CAST(@response AS jsonb)',
      'lease_until = NULL',
      'updated_at = now()',
      'next_retry_at = NULL',
    ];
    if (confirmed) {
      values.add('confirmed_at = now()');
    }
    if (skipped) {
      values.add('sent_at = COALESCE(sent_at, now())');
    }
    await conn.execute(
      Sql.named('''
        UPDATE integration_1c_queue
           SET ${values.join(', ')}
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'status': status.wire,
        'error': error,
        'httpStatus': httpStatus,
        'response': response == null ? null : jsonEncode(response),
      },
    );
  }

  Future<void> markSentAsync({
    required List<String> ids,
    required String operationId,
    required int httpStatus,
    Map<String, dynamic>? response,
    required DateTime nextPollAt,
  }) async {
    final conn = await _db.connection;
    for (final id in ids) {
      await conn.execute(
        Sql.named('''
          UPDATE integration_1c_queue
             SET status = 'sent', external_operation_id = @operationId,
                 sent_at = now(), last_http_status = @httpStatus,
                 response = CAST(@response AS jsonb),
                 last_error = NULL, next_retry_at = @nextPollAt,
                 poll_attempt_count = 0,
                 lease_until = NULL, updated_at = now()
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {
          'id': id,
          'operationId': operationId,
          'httpStatus': httpStatus,
          'response': response == null ? null : jsonEncode(response),
          'nextPollAt': nextPollAt,
        },
      );
    }
  }

  Future<void> markPollPending({
    required String id,
    required DateTime nextPollAt,
  }) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE integration_1c_queue
           SET next_retry_at = @nextPollAt, lease_until = NULL, updated_at = now()
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'nextPollAt': nextPollAt},
    );
  }

  /// Ручной повтор: сохраняет idempotency key, сбрасывает счётчик попыток.
  Future<Integration1CQueueItem> retryQueueItem(
    String id, {
    String? actorId,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        UPDATE integration_1c_queue
           SET status = 'pending', attempt_count = 0, poll_attempt_count = 0,
               next_retry_at = now(),
               last_error = NULL, last_http_status = NULL,
               external_operation_id = NULL, lease_until = NULL,
               processing_started_at = NULL, sent_at = NULL, confirmed_at = NULL,
               archived_at = NULL, updated_at = now()
         WHERE id = CAST(@id AS uuid)
           AND status IN ('dead_letter', 'conflict', 'failed', 'cancelled')
        RETURNING *
      '''),
      parameters: {'id': id},
    );
    if (rows.isEmpty) {
      final existing = await getQueueItem(id);
      if (existing == null) {
        throw const NotFoundException('Задача очереди не найдена');
      }
      throw ConflictException(
        'Задачу в статусе «${existing.status.wire}» нельзя повторить',
      );
    }
    return _queue(rows.first.toColumnMap());
  }

  Future<Integration1CQueueItem> cancelQueueItem(
    String id, {
    String? actorId,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        UPDATE integration_1c_queue
           SET status = 'cancelled', next_retry_at = NULL, lease_until = NULL,
               updated_at = now()
         WHERE id = CAST(@id AS uuid)
           AND status IN ('pending', 'failed', 'dead_letter', 'conflict')
        RETURNING *
      '''),
      parameters: {'id': id},
    );
    if (rows.isEmpty) {
      final existing = await getQueueItem(id);
      if (existing == null) {
        throw const NotFoundException('Задача очереди не найдена');
      }
      throw ConflictException(
        'Задачу в статусе «${existing.status.wire}» нельзя отменить',
      );
    }
    return _queue(rows.first.toColumnMap());
  }

  /// Идемпотентно принимает входящее событие. Тот же eventId с другим
  /// payload отклоняется как конфликт.
  Future<({String queueId, bool duplicate, String status})> insertInbound({
    required String profileId,
    required String eventId,
    required String entityType,
    required String operation,
    required String? externalId,
    required String payloadHash,
    required Map<String, dynamic> payload,
  }) async {
    final conn = await _db.connection;
    return conn.runTx((session) async {
      final inserted = await session.execute(
        Sql.named('''
          INSERT INTO integration_1c_queue (
            profile_id, direction, entity_type, entity_id, external_id,
            operation, entity_version, idempotency_key, payload_hash, payload,
            status, next_retry_at, origin
          ) VALUES (
            CAST(@profileId AS uuid), 'incoming', @entityType, NULL, @externalId,
            @operation, @entityVersion, @key, @payloadHash,
            CAST(@payload AS jsonb), 'pending', now(), '1c'
          )
          ON CONFLICT (profile_id, idempotency_key) DO NOTHING
          RETURNING id, status
        '''),
        parameters: {
          'profileId': profileId,
          'entityType': entityType,
          'externalId': externalId,
          'operation': operation,
          'entityVersion': DateTime.now().microsecondsSinceEpoch,
          'key': 'incoming:$eventId',
          'payloadHash': payloadHash,
          'payload': jsonEncode(payload),
        },
      );
      if (inserted.isNotEmpty) {
        return (
          queueId: inserted.first[0].toString(),
          duplicate: false,
          status: inserted.first[1].toString(),
        );
      }
      final existing = await session.execute(
        Sql.named('''
          SELECT id, payload_hash, status
            FROM integration_1c_queue
           WHERE profile_id = CAST(@profileId AS uuid)
             AND idempotency_key = @key
        '''),
        parameters: {'profileId': profileId, 'key': 'incoming:$eventId'},
      );
      if (existing.isEmpty) {
        throw StateError('Входящее событие не найдено после конфликта вставки');
      }
      if (existing.first[1]?.toString() != payloadHash) {
        throw const ConflictException(
          'Событие с таким eventId уже принято с другим содержимым',
        );
      }
      return (
        queueId: existing.first[0].toString(),
        duplicate: true,
        status: existing.first[2].toString(),
      );
    });
  }

  // -------------------------------------------------------------------------
  // Журнал
  // -------------------------------------------------------------------------

  Future<void> addLog({
    String? profileId,
    String? queueId,
    required String level,
    required String event,
    String? entityType,
    String? entityId,
    required String message,
    Map<String, dynamic>? details,
    String? correlationId,
  }) async {
    final conn = await _db.connection;
    await conn.execute(
      Sql.named('''
        INSERT INTO integration_1c_logs (
          profile_id, queue_id, level, event, entity_type, entity_id,
          message, details, correlation_id
        ) VALUES (
          CAST(@profileId AS uuid), CAST(@queueId AS uuid), @level, @event,
          @entityType, CAST(@entityId AS uuid), @message,
          CAST(@details AS jsonb), CAST(@correlationId AS uuid)
        )
      '''),
      parameters: {
        'profileId': profileId,
        'queueId': queueId,
        'level': level,
        'event': event,
        'entityType': entityType,
        'entityId': entityId,
        'message': message,
        'details': details == null ? null : jsonEncode(details),
        'correlationId': correlationId,
      },
    );
  }

  Future<Integration1CPage<Integration1CLogRecord>> listLogs(
    Integration1CLogFilter filter,
  ) async {
    final conn = await _db.connection;
    final where = <String>[];
    final parameters = <String, dynamic>{
      'limit': filter.limit,
      'offset': filter.offset,
    };
    if (filter.profileId != null) {
      where.add('profile_id = CAST(@profileId AS uuid)');
      parameters['profileId'] = filter.profileId;
    }
    if (filter.level != null) {
      where.add('level = @level');
      parameters['level'] = filter.level;
    }
    if (filter.event != null) {
      where.add('event = @event');
      parameters['event'] = filter.event;
    }
    if (filter.entityType != null) {
      where.add('entity_type = @entityType');
      parameters['entityType'] = filter.entityType;
    }
    if (filter.from != null) {
      where.add('created_at >= @from');
      parameters['from'] = filter.from;
    }
    if (filter.to != null) {
      where.add('created_at < @to');
      parameters['to'] = filter.to;
    }
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final countParameters = Map<String, dynamic>.from(parameters)
      ..remove('limit')
      ..remove('offset');
    final count = await conn.execute(
      Sql.named('SELECT COUNT(*) FROM integration_1c_logs $whereClause'),
      parameters: countParameters,
    );
    final rows = await conn.execute(
      Sql.named('''
        SELECT * FROM integration_1c_logs
        $whereClause
        ORDER BY created_at DESC, id DESC
        LIMIT @limit OFFSET @offset
      '''),
      parameters: parameters,
    );
    return Integration1CPage(
      items: rows.map((row) => _log(row.toColumnMap())).toList(),
      total: (count.first[0] as num).toInt(),
      limit: filter.limit,
      offset: filter.offset,
    );
  }

  // -------------------------------------------------------------------------
  // Сопоставления
  // -------------------------------------------------------------------------

  Future<List<Integration1CMapping>> listMappings({
    String? profileId,
    Integration1CMappingEntityType? entityType,
  }) async {
    final conn = await _db.connection;
    final where = <String>[];
    final parameters = <String, dynamic>{};
    if (profileId != null) {
      where.add('profile_id = CAST(@profileId AS uuid)');
      parameters['profileId'] = profileId;
    }
    if (entityType != null) {
      where.add('entity_type = @entityType');
      parameters['entityType'] = entityType.wire;
    }
    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await conn.execute(
      Sql.named('''
        SELECT * FROM integration_1c_mappings
        $whereClause
        ORDER BY entity_type, COALESCE(external_title, external_code, external_id, local_id)
      '''),
      parameters: parameters,
    );
    return rows.map((row) => _mapping(row.toColumnMap())).toList();
  }

  Future<Integration1CMapping> upsertMapping({
    required String profileId,
    required Integration1CMappingEntityType entityType,
    required String localId,
    required String externalId,
    String? externalCode,
    String? externalTitle,
    String? externalVersion,
    String lastSource = 'manual',
  }) async {
    final conn = await _db.connection;
    if (entityType != Integration1CMappingEntityType.paymentMethod &&
        entityType != Integration1CMappingEntityType.documentType) {
      final existing = await conn.execute(
        Sql.named('''
          SELECT id FROM integration_1c_mappings
           WHERE profile_id = CAST(@profileId AS uuid)
             AND entity_type = @entityType
             AND external_id = @externalId
             AND local_id <> @localId
           LIMIT 1
        '''),
        parameters: {
          'profileId': profileId,
          'entityType': entityType.wire,
          'externalId': externalId,
          'localId': localId,
        },
      );
      if (existing.isNotEmpty) {
        throw const ConflictException(
          'Внешний идентификатор уже сопоставлен с другой локальной записью',
        );
      }
    }
    final rows = await conn.execute(
      Sql.named('''
        INSERT INTO integration_1c_mappings (
          profile_id, entity_type, local_id, external_id, external_code,
          external_title, external_version, sync_status, last_source,
          last_synced_at
        ) VALUES (
          CAST(@profileId AS uuid), @entityType, @localId, @externalId,
          @externalCode, @externalTitle, @externalVersion, 'synced',
          @lastSource, now()
        )
        ON CONFLICT (profile_id, entity_type, local_id) DO UPDATE SET
          external_id = EXCLUDED.external_id,
          external_code = EXCLUDED.external_code,
          external_title = EXCLUDED.external_title,
          external_version = EXCLUDED.external_version,
          sync_status = 'synced',
          last_source = EXCLUDED.last_source,
          last_synced_at = now(),
          updated_at = now()
        RETURNING *
      '''),
      parameters: {
        'profileId': profileId,
        'entityType': entityType.wire,
        'localId': localId,
        'externalId': externalId,
        'externalCode': externalCode,
        'externalTitle': externalTitle,
        'externalVersion': externalVersion,
        'lastSource': lastSource,
      },
    );
    return _mapping(rows.first.toColumnMap());
  }

  Future<Integration1CMapping?> findMapping({
    required String profileId,
    required Integration1CMappingEntityType entityType,
    String? localId,
    String? externalId,
  }) async {
    final conn = await _db.connection;
    final byLocal = localId != null && localId.isNotEmpty;
    final rows = await conn.execute(
      Sql.named('''
        SELECT * FROM integration_1c_mappings
         WHERE profile_id = CAST(@profileId AS uuid)
           AND entity_type = @entityType
           AND ${byLocal ? 'local_id = @localId' : 'external_id = @externalId'}
         LIMIT 1
      '''),
      parameters: {
        'profileId': profileId,
        'entityType': entityType.wire,
        if (byLocal) 'localId': localId else 'externalId': externalId,
      },
    );
    if (rows.isEmpty) return null;
    return _mapping(rows.first.toColumnMap());
  }

  // -------------------------------------------------------------------------
  // Статус и подтверждения
  // -------------------------------------------------------------------------

  Future<Integration1CStatus> getStatus(String? profileId) async {
    final stored = profileId != null
        ? await getStoredSettings(profileId)
        : await getActiveStoredSettings();
    if (stored == null) return const Integration1CStatus();
    final settings = stored.settings;
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        SELECT
          COUNT(*) AS total_count,
          COUNT(*) FILTER (WHERE status = 'pending') AS pending_count,
          COUNT(*) FILTER (WHERE status = 'processing') AS processing_count,
          COUNT(*) FILTER (WHERE status = 'sent') AS sent_count,
          COUNT(*) FILTER (WHERE status = 'confirmed') AS confirmed_count,
          COUNT(*) FILTER (WHERE status = 'failed') AS failed_count,
          COUNT(*) FILTER (WHERE status = 'dead_letter') AS dead_letter_count,
          COUNT(*) FILTER (WHERE status = 'cancelled') AS cancelled_count,
          COUNT(*) FILTER (WHERE status = 'skipped') AS skipped_count,
          COUNT(*) FILTER (WHERE status = 'conflict') AS conflict_count,
          COUNT(*) FILTER (WHERE direction = 'outgoing') AS outgoing_count,
          COUNT(*) FILTER (WHERE direction = 'incoming') AS incoming_count,
          MIN(created_at) FILTER (
            WHERE status IN ('pending', 'failed', 'dead_letter', 'conflict')
          ) AS oldest_pending_at
        FROM integration_1c_queue
        WHERE profile_id = CAST(@profileId AS uuid)
          AND archived_at IS NULL
      '''),
      parameters: {'profileId': settings.id},
    );
    final row = rows.first.toColumnMap();
    return Integration1CStatus(
      activeProfileId: settings.id,
      profileName: settings.name,
      isActive: settings.isActive,
      autoSyncEnabled: settings.autoSyncEnabled,
      dryRun: settings.dryRun,
      connectionOk: settings.lastTestOk,
      lastConnectionTestAt: settings.lastTestAt,
      lastConnectionTestMessage: settings.lastTestMessage,
      lastSuccessfulSyncAt: settings.lastSuccessAt,
      lastAttemptAt: settings.lastAttemptAt,
      lastError: settings.lastError,
      totalCount: _int(row['total_count']),
      pendingCount: _int(row['pending_count']),
      processingCount: _int(row['processing_count']),
      sentCount: _int(row['sent_count']),
      confirmedCount: _int(row['confirmed_count']),
      failedCount: _int(row['failed_count']),
      deadLetterCount: _int(row['dead_letter_count']),
      cancelledCount: _int(row['cancelled_count']),
      skippedCount: _int(row['skipped_count']),
      conflictCount: _int(row['conflict_count']),
      outgoingCount: _int(row['outgoing_count']),
      incomingCount: _int(row['incoming_count']),
      oldestPendingAt: _date(row['oldest_pending_at']),
    );
  }

  /// Фиксирует подтверждение 1С: mapping + реквизиты документа у сущности.
  Future<void> applyConfirmation({
    required Integration1CQueueItem item,
    String? externalId,
    String? externalCode,
    String? externalTitle,
    String? documentNumber,
    DateTime? documentDate,
  }) async {
    final conn = await _db.connection;
    await conn.runTx((session) async {
      final entityId = item.entityId;
      if (entityId != null) {
        await session.execute(
          Sql.named('''
            INSERT INTO integration_1c_mappings (
              profile_id, entity_type, local_id, external_id, external_code,
              external_title, sync_status, last_source, last_synced_at
            ) VALUES (
              CAST(@profileId AS uuid), @entityType, @localId, @externalId,
              @externalCode, @externalTitle, 'synced', 'fitman', now()
            )
            ON CONFLICT (profile_id, entity_type, local_id) DO UPDATE SET
              external_id = COALESCE(EXCLUDED.external_id, integration_1c_mappings.external_id),
              external_code = COALESCE(EXCLUDED.external_code, integration_1c_mappings.external_code),
              external_title = COALESCE(EXCLUDED.external_title, integration_1c_mappings.external_title),
              sync_status = 'synced',
              last_source = 'fitman',
              last_synced_at = now(),
              updated_at = now()
          '''),
          parameters: {
            'profileId': item.profileId,
            'entityType': item.entityType.wire,
            'localId': entityId,
            'externalId': externalId,
            'externalCode': externalCode ?? documentNumber,
            'externalTitle': externalTitle,
          },
        );
      }

      final docNumber = documentNumber ?? externalCode;
      if (entityId == null) return;
      switch (item.entityType) {
        case Integration1CEntityType.payment:
          await session.execute(
            Sql.named('''
              UPDATE payments SET
                external_id = COALESCE(external_id, @externalId),
                external_document_number = COALESCE(@docNumber, external_document_number),
                external_document_date = COALESCE(@docDate, external_document_date),
                external_posted_at = now(),
                updated_at = now()
              WHERE id = CAST(@id AS uuid)
                AND (external_id IS NULL OR external_id = @externalId)
            '''),
            parameters: {
              'id': entityId,
              'externalId': externalId,
              'docNumber': docNumber,
              'docDate': documentDate,
            },
          );
        case Integration1CEntityType.subscription:
          await session.execute(
            Sql.named('''
              UPDATE service_purchases SET
                invoice_number = COALESCE(invoice_number, @docNumber),
                external_document_number = COALESCE(@docNumber, external_document_number),
                external_document_date = COALESCE(@docDate, external_document_date),
                external_posted_at = now(),
                updated_at = now()
              WHERE id = CAST(@id AS uuid)
            '''),
            parameters: {
              'id': entityId,
              'docNumber': docNumber,
              'docDate': documentDate,
            },
          );
          await session.execute(
            Sql.named('''
              UPDATE client_club_cards SET
                external_document_number = COALESCE(@docNumber, external_document_number),
                external_document_date = COALESCE(@docDate, external_document_date),
                external_posted_at = now(),
                updated_at = now()
              WHERE id = CAST(@id AS uuid)
            '''),
            parameters: {
              'id': entityId,
              'docNumber': docNumber,
              'docDate': documentDate,
            },
          );
        case Integration1CEntityType.refund:
          await session.execute(
            Sql.named('''
              UPDATE service_refunds SET
                external_id = COALESCE(external_id, @externalId),
                external_document_number = COALESCE(@docNumber, external_document_number),
                external_document_date = COALESCE(@docDate, external_document_date),
                external_posted_at = now(),
                updated_at = now()
              WHERE id = CAST(@id AS uuid)
            '''),
            parameters: {
              'id': entityId,
              'externalId': externalId,
              'docNumber': docNumber,
              'docDate': documentDate,
            },
          );
        case Integration1CEntityType.client:
        case Integration1CEntityType.employee:
        case Integration1CEntityType.equipment:
        case Integration1CEntityType.serviceRendered:
        case Integration1CEntityType.corporateClient:
          break;
      }
    });
  }

  // -------------------------------------------------------------------------
  // Ручная загрузка отсутствующих сопоставлений (backfill)
  // -------------------------------------------------------------------------

  Future<int> enqueueBackfill({
    required Integration1CSettings settings,
    required Set<Integration1CEntityType> entityTypes,
    DateTime? from,
    DateTime? to,
    int limitPerType = 1000,
  }) async {
    final profileId = settings.id;
    return _db.runTx((session) async {
      var total = 0;
      for (final type in entityTypes) {
        final sql = _backfillSql(type);
        if (sql == null) continue;
        final conditions = StringBuffer()
          ..writeln('''
            AND NOT EXISTS (
              SELECT 1 FROM integration_1c_mappings m
               WHERE m.profile_id = CAST(@profileId AS uuid)
                 AND m.entity_type = @entityType
                 AND m.local_id = source.entity_id::text
            )
          ''')
          ..writeln('''
            AND NOT EXISTS (
              SELECT 1 FROM integration_1c_queue q
               WHERE q.profile_id = CAST(@profileId AS uuid)
                 AND q.direction = 'outgoing'
                 AND q.entity_type = @entityType
                 AND q.entity_id = source.entity_id
                 AND q.archived_at IS NULL
                 AND q.status NOT IN ('confirmed', 'cancelled', 'skipped')
            )
          ''');
        final parameters = <String, dynamic>{
          'profileId': profileId,
          'limit': limitPerType,
        };
        if (from != null) {
          conditions.writeln('AND source.date_value >= @from');
          parameters['from'] = from;
        }
        if (to != null) {
          conditions.writeln('AND source.date_value < @to');
          parameters['to'] = to;
        }
        final rows = await session.execute(
          Sql.named('''
            WITH source AS (
              SELECT *
                FROM (
                  $sql
                ) AS source
               WHERE true
               $conditions
               ORDER BY source.date_value
               LIMIT @limit
            ), inserted AS (
              SELECT integration_1c_enqueue(
                CAST(@profileId AS uuid), 'outgoing', @entityType,
                source.entity_id, NULL, 'create', txid_current(),
                source.payload, 'manual'
              ) AS queue_id
              FROM source
            )
            SELECT COUNT(*) FROM inserted WHERE queue_id IS NOT NULL
          '''),
          parameters: {
            ...parameters,
            'entityType': type.wire,
          },
        );
        total += _int(rows.first[0]);
      }
      return total;
    });
  }

  String? _backfillSql(Integration1CEntityType type) {
    return switch (type) {
      Integration1CEntityType.client => '''
        SELECT u.id AS entity_id, integration_1c_client_payload(u.id) AS payload,
               u.id AS source_id, u.created_at AS date_value
          FROM users u
         WHERE EXISTS (
           SELECT 1 FROM user_roles ur JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id AND r.name = 'client'
         )
        ''',
      Integration1CEntityType.payment => '''
        SELECT p.id AS entity_id,
               integration_1c_payment_payload(p.id, CAST(@profileId AS uuid)) AS payload,
               p.id AS source_id, p.created_at AS date_value
          FROM payments p
         WHERE p.status = 1 AND p.source_system <> 4
        ''',
      Integration1CEntityType.refund => '''
        SELECT r.id AS entity_id,
               integration_1c_refund_payload(r.id, CAST(@profileId AS uuid)) AS payload,
               r.id AS source_id,
               COALESCE(r.approved_at, r.updated_at, r.created_at) AS date_value
          FROM service_refunds r
         WHERE r.status = 2
        ''',
      Integration1CEntityType.subscription => '''
        SELECT p.id AS entity_id,
               integration_1c_subscription_payload(p.id, CAST(@profileId AS uuid)) AS payload,
               p.id AS source_id, p.purchase_date AS date_value
          FROM service_purchases p
        UNION ALL
        SELECT c.id AS entity_id,
               integration_1c_card_payload(c.id, CAST(@profileId AS uuid)) AS payload,
               c.id AS source_id, c.purchase_date AS date_value
          FROM client_club_cards c
        ''',
      Integration1CEntityType.serviceRendered => '''
        SELECT su.id AS entity_id,
               integration_1c_service_rendered_payload(su.id, CAST(@profileId AS uuid)) AS payload,
               su.id AS source_id, COALESCE(su.consumed_at, su.created_at) AS date_value
          FROM service_usages su
         WHERE su.status = 1
        ''',
      Integration1CEntityType.corporateClient => '''
        SELECT pc.id AS entity_id,
               jsonb_build_object(
                 'id', pc.id, 'name', pc.name, 'description', pc.description,
                 'isActive', pc.is_active, 'archived', pc.archived_at IS NOT NULL
               ) AS payload,
               pc.id AS source_id, pc.created_at AS date_value
          FROM partner_companies pc
        ''',
      Integration1CEntityType.employee => '''
        SELECT u.id AS entity_id, integration_1c_employee_payload(u.id) AS payload,
               u.id AS source_id, u.created_at AS date_value
          FROM users u
         WHERE EXISTS (
           SELECT 1 FROM user_roles ur JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id
              AND r.name IN ('admin', 'manager', 'trainer', 'instructor', 'executor')
         )
        ''',
      Integration1CEntityType.equipment => '''
        SELECT ei.id AS entity_id,
               integration_1c_equipment_payload(ei.id, CAST(@profileId AS uuid)) AS payload,
               ei.id AS source_id, COALESCE(ei.updated_at, ei.created_at) AS date_value
          FROM equipment_items ei
        ''',
    };
  }

  // -------------------------------------------------------------------------
  // Очистка
  // -------------------------------------------------------------------------

  Future<({int archived, int deletedLogs})> cleanup({
    required Integration1CSettings settings,
  }) async {
    final conn = await _db.connection;
    final archived = await conn.execute(
      Sql.named('''
        UPDATE integration_1c_queue
           SET archived_at = now(), updated_at = now()
         WHERE profile_id = CAST(@profileId AS uuid)
           AND archived_at IS NULL
           AND status IN ('confirmed', 'cancelled', 'skipped', 'dead_letter', 'conflict')
           AND updated_at < now() - make_interval(days => @queueDays)
        RETURNING id
      '''),
      parameters: {
        'profileId': settings.id,
        'queueDays': settings.queueRetentionDays,
      },
    );
    final logs = await conn.execute(
      Sql.named('''
        DELETE FROM integration_1c_logs
         WHERE profile_id = CAST(@profileId AS uuid)
           AND created_at < now() - make_interval(days => @logDays)
        RETURNING id
      '''),
      parameters: {
        'profileId': settings.id,
        'logDays': settings.logRetentionDays,
      },
    );
    return (archived: archived.length, deletedLogs: logs.length);
  }

  // -------------------------------------------------------------------------
  // Преобразование строк
  // -------------------------------------------------------------------------

  Integration1CSettings _settings(Map<String, dynamic> row) {
    return Integration1CSettings(
      id: row['id'].toString(),
      name: row['name'] as String,
      baseUrl: row['base_url'] as String,
      authType: _authType(row['auth_type']?.toString()),
      username: row['username'] as String?,
      credentialEnvVar: row['credential_env_var'] as String?,
      hasCredentials:
          row['credentials_encrypted'] != null ||
          row['credential_env_var'] != null,
      verifyTls: row['verify_tls'] as bool? ?? true,
      timeoutSeconds: _int(row['timeout_seconds']),
      isActive: row['is_active'] as bool? ?? false,
      autoSyncEnabled: row['auto_sync_enabled'] as bool? ?? false,
      syncIntervalMinutes: _int(row['sync_interval_minutes']),
      batchSize: _int(row['batch_size']),
      maxAttempts: _int(row['max_attempts']),
      retryBaseDelaySeconds: _int(row['retry_base_delay_seconds']),
      retryMaxDelaySeconds: _int(row['retry_max_delay_seconds']),
      dryRun: row['dry_run'] as bool? ?? false,
      syncClients: row['sync_clients'] as bool? ?? true,
      syncPayments: row['sync_payments'] as bool? ?? true,
      syncSubscriptions: row['sync_subscriptions'] as bool? ?? true,
      syncServices: row['sync_services'] as bool? ?? true,
      syncCorporateClients: row['sync_corporate_clients'] as bool? ?? false,
      syncEmployees: row['sync_employees'] as bool? ?? false,
      syncEquipment: row['sync_equipment'] as bool? ?? false,
      allowClientUpdatesFrom1c:
          row['allow_client_updates_from_1c'] as bool? ?? false,
      allowSubscriptionUpdatesFrom1c:
          row['allow_subscription_updates_from_1c'] as bool? ?? false,
      allowEmployeeUpdatesFrom1c:
          row['allow_employee_updates_from_1c'] as bool? ?? false,
      allowEquipmentUpdatesFrom1c:
          row['allow_equipment_updates_from_1c'] as bool? ?? false,
      servicePayloadMode:
          row['service_payload_mode'] as String? ?? 'visit',
      paymentDocumentType:
          row['payment_document_type'] as String? ?? 'ПоступлениеНаличных',
      paymentIncomingDocumentType:
          row['payment_incoming_document_type'] as String? ??
              'ПоступлениеНаРасчетныйСчет',
      subscriptionDocumentType:
          row['subscription_document_type'] as String? ?? 'РеализацияТоваровУслуг',
      serviceDocumentType:
          row['service_document_type'] as String? ?? 'РеализацияТоваровУслуг',
      queueRetentionDays: _int(row['queue_retention_days']),
      logRetentionDays: _int(row['log_retention_days']),
      asyncPollEnabled: row['async_poll_enabled'] as bool? ?? true,
      pollIntervalSeconds: _int(row['poll_interval_seconds']),
      maxPollAttempts: _int(row['max_poll_attempts']),
      config: _jsonMap(row['config']) ?? const {},
      lastAutoRunAt: _date(row['last_auto_run_at']),
      lastAttemptAt: _date(row['last_attempt_at']),
      lastSuccessAt: _date(row['last_success_at']),
      lastError: row['last_error'] as String?,
      lastTestAt: _date(row['last_test_at']),
      lastTestOk: row['last_test_ok'] as bool?,
      lastTestMessage: row['last_test_message'] as String?,
      createdAt: _date(row['created_at']),
      updatedAt: _date(row['updated_at']),
    );
  }

  Integration1CQueueItem _queue(Map<String, dynamic> row) {
    return Integration1CQueueItem(
      id: row['id'].toString(),
      profileId: row['profile_id'].toString(),
      direction: row['direction'] == 'incoming'
          ? Integration1CDirection.incoming
          : Integration1CDirection.outgoing,
      entityType: _entityType(row['entity_type']?.toString()),
      entityId: row['entity_id']?.toString(),
      externalId: row['external_id'] as String?,
      operation: _operation(row['operation']?.toString()),
      entityVersion: _int(row['entity_version']),
      idempotencyKey: row['idempotency_key'] as String,
      payload: _jsonMap(row['payload']) ?? const {},
      status: _queueStatus(row['status']?.toString()),
      attemptCount: _int(row['attempt_count']),
      pollAttemptCount: _int(row['poll_attempt_count']),
      nextRetryAt: _date(row['next_retry_at']),
      lastError: row['last_error'] as String?,
      lastHttpStatus: (row['last_http_status'] as num?)?.toInt(),
      response: _jsonMap(row['response']),
      correlationId: row['correlation_id']?.toString(),
      externalOperationId: row['external_operation_id'] as String?,
      origin: row['origin']?.toString() ?? 'fitman',
      leaseUntil: _date(row['lease_until']),
      processingStartedAt: _date(row['processing_started_at']),
      sentAt: _date(row['sent_at']),
      confirmedAt: _date(row['confirmed_at']),
      createdAt: _date(row['created_at']),
      updatedAt: _date(row['updated_at']),
      archivedAt: _date(row['archived_at']),
    );
  }

  Integration1CLogRecord _log(Map<String, dynamic> row) {
    return Integration1CLogRecord(
      id: row['id'].toString(),
      profileId: row['profile_id']?.toString(),
      queueId: row['queue_id']?.toString(),
      level: row['level']?.toString() ?? 'info',
      event: row['event']?.toString() ?? 'event',
      entityType: row['entity_type']?.toString(),
      entityId: row['entity_id']?.toString(),
      message: row['message']?.toString() ?? '',
      details: _jsonMap(row['details']),
      correlationId: row['correlation_id']?.toString(),
      createdAt: _date(row['created_at']),
    );
  }

  Integration1CMapping _mapping(Map<String, dynamic> row) {
    return Integration1CMapping(
      id: row['id'].toString(),
      profileId: row['profile_id'].toString(),
      entityType: _mappingType(row['entity_type']?.toString()),
      localId: row['local_id'].toString(),
      externalId: row['external_id'] as String?,
      externalCode: row['external_code'] as String?,
      externalTitle: row['external_title'] as String?,
      externalVersion: row['external_version'] as String?,
      syncStatus: row['sync_status']?.toString() ?? 'synced',
      lastSource: row['last_source'] as String?,
      lastSyncedAt: _date(row['last_synced_at']),
      createdAt: _date(row['created_at']),
      updatedAt: _date(row['updated_at']),
    );
  }

  static Integration1CAuthType _authType(String? value) {
    return switch (value) {
      'basic' => Integration1CAuthType.basic,
      'none' => Integration1CAuthType.none,
      _ => Integration1CAuthType.apiKey,
    };
  }

  static Integration1CQueueStatus _queueStatus(String? value) {
    return switch (value) {
      'processing' => Integration1CQueueStatus.processing,
      'sent' => Integration1CQueueStatus.sent,
      'confirmed' => Integration1CQueueStatus.confirmed,
      'failed' => Integration1CQueueStatus.failed,
      'dead_letter' => Integration1CQueueStatus.deadLetter,
      'cancelled' => Integration1CQueueStatus.cancelled,
      'skipped' => Integration1CQueueStatus.skipped,
      'conflict' => Integration1CQueueStatus.conflict,
      _ => Integration1CQueueStatus.pending,
    };
  }

  static Integration1CEntityType _entityType(String? value) {
    return switch (value) {
      'payment' => Integration1CEntityType.payment,
      'refund' => Integration1CEntityType.refund,
      'subscription' => Integration1CEntityType.subscription,
      'service_rendered' => Integration1CEntityType.serviceRendered,
      'corporate_client' => Integration1CEntityType.corporateClient,
      'employee' => Integration1CEntityType.employee,
      'equipment' => Integration1CEntityType.equipment,
      _ => Integration1CEntityType.client,
    };
  }

  static Integration1COperation _operation(String? value) {
    return switch (value) {
      'update' => Integration1COperation.update,
      'delete' => Integration1COperation.delete,
      'cancel' => Integration1COperation.cancel,
      'refund' => Integration1COperation.refund,
      _ => Integration1COperation.create,
    };
  }

  static Integration1CMappingEntityType _mappingType(String? value) {
    return switch (value) {
      'payment' => Integration1CMappingEntityType.payment,
      'refund' => Integration1CMappingEntityType.refund,
      'subscription' => Integration1CMappingEntityType.subscription,
      'service_rendered' => Integration1CMappingEntityType.serviceRendered,
      'corporate_client' => Integration1CMappingEntityType.corporateClient,
      'service' => Integration1CMappingEntityType.service,
      'club_card_tariff' => Integration1CMappingEntityType.clubCardTariff,
      'payment_method' => Integration1CMappingEntityType.paymentMethod,
      'document_type' => Integration1CMappingEntityType.documentType,
      'employee' => Integration1CMappingEntityType.employee,
      'equipment' => Integration1CMappingEntityType.equipment,
      'equipment_type' => Integration1CMappingEntityType.equipmentType,
      'room' => Integration1CMappingEntityType.room,
      'training_group' => Integration1CMappingEntityType.trainingGroup,
      _ => Integration1CMappingEntityType.client,
    };
  }

  static int _int(Object? value) => (value as num?)?.toInt() ?? 0;

  static DateTime? _date(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  static Map<String, dynamic>? _jsonMap(Object? value) {
    if (value == null) return null;
    if (value is Map) {
      return value.map((key, value) => MapEntry(key.toString(), value));
    }
    if (value is String && value.isNotEmpty) {
      try {
        final decoded = jsonDecode(value);
        if (decoded is Map) {
          return decoded.map((key, value) => MapEntry(key.toString(), value));
        }
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}
