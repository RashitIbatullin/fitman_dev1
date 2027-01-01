import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_backend/services/chat/chat_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:uuid/uuid.dart';

/// Серверная часть offline-first синхронизации.
///
/// Каждая операция применяется в отдельной транзакции. Идемпотентность
/// обеспечивается уникальностью (user_id, client_operation_id): повтор
/// возвращает сохранённый результат и не меняет бизнес-данные. Конфликт
/// фиксирует локальный и серверный варианты, ничего не перезаписывая.
class OfflineSyncService {
  OfflineSyncService({Database? database}) : _db = database ?? Database();

  final Database _db;
  static const Uuid _uuid = Uuid();
  static const AuditService _audit = AuditService();
  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static const Set<String> allowedEntityTypes = {
    'lesson',
    'calorie_entry',
    'anthropometry',
    'chat_message',
  };

  static const Map<String, List<String>> allowedOperations = {
    'lesson': ['update', 'start', 'finish', 'cancel'],
    'calorie_entry': ['create', 'update', 'delete'],
    'anthropometry': ['create', 'update'],
    'chat_message': ['create'],
  };

  AuditContext _auditContext(User user) => AuditContext(
    actorId: user.id,
    actorRole: user.roles.map((role) => role.name).join(','),
    source: 'offline_sync',
  );

  Set<String> _roles(User user) => {for (final role in user.roles) role.name};

  bool _isAdmin(User user) => _roles(user).contains('admin');

  bool _isManager(User user) => _roles(user).contains('manager');

  bool _isUuid(String value) => _uuidPattern.hasMatch(value);

  // -------------------------------------------------------------------------
  // Push
  // -------------------------------------------------------------------------

  Future<Map<String, dynamic>> push(
    User user,
    List<Map<String, dynamic>> operations,
  ) async {
    if (operations.length > 100) {
      throw const ValidationException('В одном пакете не более 100 операций');
    }
    final results = <Map<String, dynamic>>[];
    for (final operation in operations) {
      results.add(await _processOperation(user, operation));
    }
    return {
      'server_time': DateTime.now().toUtc().toIso8601String(),
      'results': results,
    };
  }

  Future<Map<String, dynamic>> _processOperation(
    User user,
    Map<String, dynamic> operation,
  ) async {
    final clientOperationId = (operation['client_operation_id'] ?? '')
        .toString()
        .trim();
    if (!_isUuid(clientOperationId)) {
      return {
        'client_operation_id': clientOperationId,
        'status': 'rejected',
        'error': 'client_operation_id должен быть UUID',
      };
    }
    final entityType = (operation['entity_type'] ?? '').toString();
    final operationType = (operation['operation'] ?? '').toString();
    if (!allowedEntityTypes.contains(entityType)) {
      return _recordRejected(
        user,
        clientOperationId,
        operation,
        'Неподдерживаемый тип сущности офлайн-синхронизации',
      );
    }
    final allowed = allowedOperations[entityType] ?? const [];
    if (!allowed.contains(operationType)) {
      return _recordRejected(
        user,
        clientOperationId,
        operation,
        'Операция $operationType недоступна для $entityType офлайн',
      );
    }
    final payload = operation['payload'] is Map
        ? Map<String, dynamic>.from(operation['payload'] as Map)
        : <String, dynamic>{};
    payload['client_operation_id'] = clientOperationId;
    final entityId = operation['entity_id']?.toString();
    final baseVersion =
        (operation['base_version'] as num?)?.toInt() ??
        (operation['baseVersion'] as num?)?.toInt() ??
        0;

    try {
      return await _db.runTx((session) async {
        await session.execute(
          Sql.named(
            "SELECT pg_advisory_xact_lock(hashtext('offline_sync_' || @userId || '_' || @clientOperationId))",
          ),
          parameters: {
            'userId': user.id,
            'clientOperationId': clientOperationId,
          },
        );
        final existing = await session.execute(
          Sql.named('''
            SELECT * FROM offline_sync_operations
             WHERE user_id = CAST(@userId AS uuid)
               AND client_operation_id = @clientOperationId
          '''),
          parameters: {
            'userId': user.id,
            'clientOperationId': clientOperationId,
          },
        );
        if (existing.isNotEmpty) {
          final row = existing.first.toColumnMap();
          return {
            ..._jsonMap(row),
            'status': 'duplicate',
            'original_status': row['status']?.toString(),
            'server_id': row['entity_id']?.toString(),
            'server_version': row['server_version'],
          };
        }

        final applied = await _apply(
          session,
          user,
          entityType: entityType,
          operation: operationType,
          entityId: entityId,
          payload: payload,
          baseVersion: baseVersion,
        );
        final resultStatus = applied['status'].toString();
        final response = applied['response'] is Map
            ? Map<String, dynamic>.from(applied['response'] as Map)
            : <String, dynamic>{};
        final inserted = await session.execute(
          Sql.named('''
            INSERT INTO offline_sync_operations (
              user_id, client_operation_id, entity_type, entity_id,
              operation, status, error_text, server_version, response,
              local_payload, server_payload
            ) VALUES (
              CAST(@userId AS uuid), @clientOperationId, @entityType,
              @entityId, @operation, @status, @errorText, @serverVersion,
              CAST(@response AS jsonb), CAST(@localPayload AS jsonb),
              CAST(@serverPayload AS jsonb)
            )
            RETURNING *
          '''),
          parameters: {
            'userId': user.id,
            'clientOperationId': clientOperationId,
            'entityType': entityType,
            'entityId': applied['entity_id']?.toString(),
            'operation': operationType,
            'status': resultStatus,
            'errorText': applied['error']?.toString(),
            'serverVersion': applied['server_version'],
            'response': jsonEncode(response),
            'localPayload': jsonEncode(payload),
            'serverPayload': applied['server_payload'] == null
                ? null
                : jsonEncode(applied['server_payload']),
          },
        );
        final saved = inserted.first.toColumnMap();
        return {
          ..._jsonMap(saved),
          'client_operation_id': clientOperationId,
          'status': saved['status'],
          'server_id': saved['entity_id']?.toString(),
          'server_version': saved['server_version'],
          'error': saved['error_text'],
          'response': response,
        };
      });
    } on AppException catch (error) {
      return _recordRejected(user, clientOperationId, operation, error.message);
    } on ServerException catch (error) {
      return _recordRejected(
        user,
        clientOperationId,
        operation,
        'Операция отклонена сервером (код ${error.code})',
      );
    } catch (_) {
      return _recordRejected(
        user,
        clientOperationId,
        operation,
        'Внутренняя ошибка применения операции',
      );
    }
  }

  Future<Map<String, dynamic>> _recordRejected(
    User user,
    String clientOperationId,
    Map<String, dynamic> operation,
    String message,
  ) async {
    try {
      return await _db.runTx((session) async {
        await session.execute(
          Sql.named(
            "SELECT pg_advisory_xact_lock(hashtext('offline_sync_' || @userId || '_' || @clientOperationId))",
          ),
          parameters: {
            'userId': user.id,
            'clientOperationId': clientOperationId,
          },
        );
        final existing = await session.execute(
          Sql.named('''
            SELECT * FROM offline_sync_operations
             WHERE user_id = CAST(@userId AS uuid)
               AND client_operation_id = @clientOperationId
          '''),
          parameters: {
            'userId': user.id,
            'clientOperationId': clientOperationId,
          },
        );
        if (existing.isNotEmpty) {
          final row = existing.first.toColumnMap();
          return {
            ..._jsonMap(row),
            'status': 'duplicate',
            'original_status': row['status']?.toString(),
          };
        }
        final payload = operation['payload'] is Map
            ? operation['payload'] as Map
            : <String, dynamic>{};
        final inserted = await session.execute(
          Sql.named('''
            INSERT INTO offline_sync_operations (
              user_id, client_operation_id, entity_type, entity_id,
              operation, status, error_text, local_payload
            ) VALUES (
              CAST(@userId AS uuid), @clientOperationId, @entityType,
              @entityId, @operation, 'rejected', @error,
              CAST(@localPayload AS jsonb)
            )
            RETURNING *
          '''),
          parameters: {
            'userId': user.id,
            'clientOperationId': clientOperationId,
            'entityType': operation['entity_type']?.toString() ?? 'unknown',
            'entityId': operation['entity_id']?.toString(),
            'operation': operation['operation']?.toString() ?? 'update',
            'error': message,
            'localPayload': jsonEncode(payload),
          },
        );
        final row = inserted.first.toColumnMap();
        return {
          ..._jsonMap(row),
          'client_operation_id': clientOperationId,
          'status': 'rejected',
          'server_id': row['entity_id']?.toString(),
          'server_version': row['server_version'],
          'error': message,
        };
      });
    } catch (_) {
      return {
        'client_operation_id': clientOperationId,
        'status': 'rejected',
        'error': message,
      };
    }
  }

  Future<Map<String, dynamic>> _apply(
    Session session,
    User user, {
    required String entityType,
    required String operation,
    required String? entityId,
    required Map<String, dynamic> payload,
    required int baseVersion,
  }) {
    return switch (entityType) {
      'lesson' => _applyLesson(
        session,
        user,
        operation: operation,
        payload: payload,
        baseVersion: baseVersion,
      ),
      'calorie_entry' => _applyCalorie(
        session,
        user,
        operation: operation,
        entityId: entityId,
        payload: payload,
        baseVersion: baseVersion,
      ),
      'anthropometry' => _applyAnthropometry(
        session,
        user,
        operation: operation,
        entityId: entityId,
        payload: payload,
        baseVersion: baseVersion,
      ),
      'chat_message' => _applyChatMessage(
        session,
        user,
        entityId: entityId,
        payload: payload,
      ),
      _ => Future.value({
        'status': 'rejected',
        'error': 'Неподдерживаемая сущность',
      }),
    };
  }

  Future<int> _version(
    Session session,
    String entityType,
    String entityId,
  ) async {
    final rows = await session.execute(
      Sql.named('''
        SELECT version FROM offline_entity_versions
         WHERE entity_type = @entityType AND entity_id = @entityId
      '''),
      parameters: {'entityType': entityType, 'entityId': entityId},
    );
    return rows.isEmpty ? 0 : (rows.first[0] as num).toInt();
  }

  Future<int> _bumpVersion(
    Session session, {
    required String entityType,
    required String entityId,
    required User user,
  }) async {
    final rows = await session.execute(
      Sql.named('''
        INSERT INTO offline_entity_versions
          (entity_type, entity_id, version, updated_at, updated_by)
        VALUES (@entityType, @entityId, 1, NOW(), CAST(@userId AS uuid))
        ON CONFLICT (entity_type, entity_id)
        DO UPDATE SET version = offline_entity_versions.version + 1,
                      updated_at = NOW(), updated_by = EXCLUDED.updated_by
        RETURNING version
      '''),
      parameters: {
        'entityType': entityType,
        'entityId': entityId,
        'userId': user.id,
      },
    );
    return (rows.first[0] as num).toInt();
  }

  Future<void> _recordChange(
    Session session, {
    required String entityType,
    required String entityId,
    required String operation,
    required int version,
    required User user,
    required Map<String, dynamic> payload,
  }) async {
    await session.execute(
      Sql.named('''
        INSERT INTO offline_sync_changes (
          entity_type, entity_id, operation, version, changed_by, changed_at, payload
        ) VALUES (
          @entityType, @entityId, @operation, @version,
          CAST(@userId AS uuid), NOW(), CAST(@payload AS jsonb)
        )
      '''),
      parameters: {
        'entityType': entityType,
        'entityId': entityId,
        'operation': operation,
        'version': version,
        'userId': user.id,
        'payload': jsonEncode(payload),
      },
    );
  }

  // -------------------------------------------------------------------------
  // Занятие: старт/финиш, фактические параметры, посещаемость, упражнения.
  // -------------------------------------------------------------------------

  Future<Map<String, dynamic>> _applyLesson(
    Session session,
    User user, {
    required String operation,
    required Map<String, dynamic> payload,
    required int baseVersion,
  }) async {
    final lessonId = (payload['lesson_id'] ?? payload['lessonId'] ?? '')
        .toString();
    if (!_isUuid(lessonId)) {
      throw const ValidationException('Некорректный идентификатор занятия');
    }
    final rows = await session.execute(
      Sql.named(
        'SELECT * FROM lessons WHERE id = CAST(@id AS uuid) FOR UPDATE',
      ),
      parameters: {'id': lessonId},
    );
    if (rows.isEmpty) throw const NotFoundException('Занятие не найдено');
    final lesson = rows.first.toColumnMap();
    final roles = _roles(user);
    final canManage =
        roles.contains('admin') ||
        (roles.contains('trainer') &&
            lesson['trainer_id']?.toString() == user.id) ||
        (roles.contains('instructor') &&
            lesson['instructor_id']?.toString() == user.id) ||
        roles.contains('manager');
    if (!canManage) {
      throw const ForbiddenException('Нет прав на изменение этого занятия');
    }
    if (lesson['archived_at'] != null) {
      throw const NotFoundException('Занятие в архиве');
    }
    final currentVersion = await _version(session, 'lesson', lessonId);
    final serverSnapshot = await _lessonSnapshot(session, lessonId);
    if (baseVersion != currentVersion) {
      return {
        'status': 'conflict',
        'entity_type': 'lesson',
        'entity_id': lessonId,
        'server_version': currentVersion,
        'error': 'Занятие уже изменено на сервере',
        'server_payload': serverSnapshot,
        'response': {
          'server_version': currentVersion,
          'server': serverSnapshot,
        },
      };
    }
    final complete = (lesson['complete'] as num?)?.toInt() ?? 0;
    if (complete == 2) {
      throw const ConflictException(
        'Отменённое занятие нельзя изменить офлайн',
      );
    }
    final now = DateTime.now().toUtc();
    DateTime? startFact = lesson['start_fact_at'] as DateTime?;
    DateTime? finishFact = lesson['finish_fact_at'] as DateTime?;
    String? note = lesson['note']?.toString();
    var newComplete = complete;
    final startRaw = payload['start_fact_at'] ?? payload['startFactAt'];
    final finishRaw = payload['finish_fact_at'] ?? payload['finishFactAt'];
    final payloadStart = _parseOfflineTime(startRaw, 'start_fact_at');
    final payloadFinish = _parseOfflineTime(finishRaw, 'finish_fact_at');
    if (operation == 'start' || payloadStart != null) {
      if (complete == 1) {
        throw const ConflictException('Занятие уже завершено');
      }
      final value = payloadStart ?? now;
      if (value.isAfter(now.add(const Duration(minutes: 5)))) {
        throw const ValidationException('Время начала не может быть в будущем');
      }
      startFact ??= value;
    }
    if (payload.containsKey('note')) {
      note = payload['note']?.toString();
      if (note != null && note.length > 255) {
        throw const ValidationException(
          'Примечание занятия не длиннее 255 символов',
        );
      }
    }
    final attendance = payload['attendance'] ?? payload['participants'];
    if (attendance != null) {
      if (attendance is! Map) {
        throw const ValidationException('attendance должен быть объектом');
      }
      await _applyLessonAttendance(
        session,
        user,
        lessonId: lessonId,
        attendance: attendance,
      );
    }
    final finish =
        operation == 'finish' ||
        payload['complete'] == true ||
        payload['finish'] == true ||
        payloadFinish != null;
    if (finish) {
      final value = payloadFinish ?? now;
      if (value.isAfter(now.add(const Duration(minutes: 5)))) {
        throw const ValidationException(
          'Время окончания не может быть в будущем',
        );
      }
      if (startFact != null && value.isBefore(startFact)) {
        throw const ValidationException('Окончание раньше начала занятия');
      }
      final unmarked = await session.execute(
        Sql.named('''
          SELECT COUNT(*)::int FROM lesson_participants
           WHERE lesson_id = CAST(@id AS uuid) AND status = 0
        '''),
        parameters: {'id': lessonId},
      );
      if ((unmarked.first[0] as num).toInt() > 0) {
        throw const ValidationException(
          'Перед завершением отметьте посещаемость всех участников',
        );
      }
      startFact ??=
          payloadStart ?? (lesson['start_plan_at'] as DateTime?) ?? now;
      finishFact = value;
      newComplete = 1;
    }
    final exercises = payload['exercise_overrides'] ?? payload['exercises'];
    if (exercises != null) {
      if (exercises is! List) {
        throw const ValidationException(
          'exercise_overrides должен быть массивом',
        );
      }
      await session.execute(
        Sql.named('''
          INSERT INTO offline_lesson_facts
            (lesson_id, exercise_overrides, updated_at, updated_by)
          VALUES (CAST(@lessonId AS uuid), CAST(@exercises AS jsonb), NOW(), CAST(@userId AS uuid))
          ON CONFLICT (lesson_id) DO UPDATE SET
            exercise_overrides = EXCLUDED.exercise_overrides,
            updated_at = NOW(), updated_by = EXCLUDED.updated_by
        '''),
        parameters: {
          'lessonId': lessonId,
          'exercises': jsonEncode(exercises),
          'userId': user.id,
        },
      );
    }
    if (operation == 'cancel') {
      throw const ValidationException(
        'Отмена занятия офлайн запрещена: требуется серверная проверка',
      );
    }
    await session.execute(
      Sql.named('''
        UPDATE lessons
           SET start_fact_at = @startFact,
               finish_fact_at = @finishFact,
               complete = @complete,
               note = @note,
               updated_at = NOW(),
               updated_by = CAST(@userId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': lessonId,
        'startFact': startFact,
        'finishFact': finishFact,
        'complete': newComplete,
        'note': note,
        'userId': user.id,
      },
    );
    final version = await _bumpVersion(
      session,
      entityType: 'lesson',
      entityId: lessonId,
      user: user,
    );
    final snapshot = await _lessonSnapshot(session, lessonId);
    await _recordChange(
      session,
      entityType: 'lesson',
      entityId: lessonId,
      operation: operation,
      version: version,
      user: user,
      payload: snapshot,
    );
    await _audit.record(
      session: session,
      tableName: 'lessons',
      rowPk: lessonId,
      action: 'UPDATE',
      context: _auditContext(user),
      oldValues: _lessonAudit(lesson),
      newValues: snapshot,
      reason: 'Офлайн-синхронизация: $operation',
    );
    return {
      'status': 'applied',
      'entity_type': 'lesson',
      'entity_id': lessonId,
      'server_version': version,
      'server_payload': snapshot,
      'response': snapshot,
    };
  }

  Future<void> _applyLessonAttendance(
    Session session,
    User user, {
    required String lessonId,
    required Map attendance,
  }) async {
    for (final entry in attendance.entries) {
      final participantId = entry.key.toString();
      final status = entry.value is num
          ? (entry.value as num).toInt()
          : int.tryParse(entry.value.toString());
      if (!_isUuid(participantId) ||
          status == null ||
          status < 0 ||
          status > 4) {
        throw const ValidationException('Некорректная отметка посещаемости');
      }
      final rows = await session.execute(
        Sql.named('''
          UPDATE lesson_participants
             SET status = @status, updated_at = NOW()
           WHERE id = CAST(@participantId AS uuid)
             AND lesson_id = CAST(@lessonId AS uuid)
          RETURNING id, client_id, status
        '''),
        parameters: {
          'participantId': participantId,
          'lessonId': lessonId,
          'status': status,
        },
      );
      if (rows.isEmpty) {
        throw const ValidationException('Участник не относится к занятию');
      }
      await _audit.record(
        session: session,
        tableName: 'lesson_participants',
        rowPk: participantId,
        action: 'UPDATE',
        context: _auditContext(user),
        newValues: {'lesson_id': lessonId, 'status': status},
        reason: 'Офлайн-отметка посещаемости',
      );
    }
  }

  Map<String, dynamic> _lessonAudit(Map<String, dynamic> row) => {
    'start_fact_at': row['start_fact_at']?.toString(),
    'finish_fact_at': row['finish_fact_at']?.toString(),
    'complete': row['complete'],
    'note': row['note'],
  };

  Future<Map<String, dynamic>> _lessonSnapshot(
    Session session,
    String lessonId,
  ) async {
    final rows = await session.execute(
      Sql.named('''
        SELECT l.*,
               COALESCE(v.version, 0) AS sync_version,
               f.exercise_overrides
          FROM lessons l
          LEFT JOIN offline_entity_versions v
                 ON v.entity_type = 'lesson' AND v.entity_id = l.id::text
          LEFT JOIN offline_lesson_facts f ON f.lesson_id = l.id
         WHERE l.id = CAST(@id AS uuid)
      '''),
      parameters: {'id': lessonId},
    );
    if (rows.isEmpty) throw const NotFoundException('Занятие не найдено');
    final result = _jsonMap(rows.first.toColumnMap());
    final participants = await session.execute(
      Sql.named('''
        SELECT lp.*, TRIM(CONCAT_WS(' ', u.last_name, u.first_name)) AS full_name
          FROM lesson_participants lp
          JOIN users u ON u.id = lp.client_id
         WHERE lp.lesson_id = CAST(@id AS uuid)
         ORDER BY lp.created_at
      '''),
      parameters: {'id': lessonId},
    );
    result['participants'] = [
      for (final row in participants) _jsonMap(row.toColumnMap()),
    ];
    return result;
  }

  // -------------------------------------------------------------------------
  // Калории и антропометрия.
  // -------------------------------------------------------------------------

  bool _isPersonalStaff(User user) => _roles(
    user,
  ).any(const {'admin', 'manager', 'trainer', 'instructor'}.contains);

  Future<void> _ensureClientAccess(
    Session session,
    User user,
    String clientId,
  ) async {
    if (clientId == user.id) return;
    if (!_isPersonalStaff(user)) {
      throw const ForbiddenException('Нельзя изменять данные другого клиента');
    }
    if (_isAdmin(user)) return;
    final rows = await session.execute(
      Sql.named('''
        SELECT 1 FROM client_profiles
         WHERE user_id = CAST(@clientId AS uuid)
           AND (
             manager_id = CAST(@actorId AS uuid)
             OR trainer_id = CAST(@actorId AS uuid)
             OR instructor_id = CAST(@actorId AS uuid)
           )
      '''),
      parameters: {'clientId': clientId, 'actorId': user.id},
    );
    if (rows.isEmpty) {
      throw const ForbiddenException('Клиент не закреплён за сотрудником');
    }
  }

  Future<Map<String, dynamic>> _applyCalorie(
    Session session,
    User user, {
    required String operation,
    required String? entityId,
    required Map<String, dynamic> payload,
    required int baseVersion,
  }) async {
    final clientId = (payload['user_id'] ?? payload['client_id'] ?? user.id)
        .toString();
    if (!_isUuid(clientId)) {
      throw const ValidationException('Некорректный клиент');
    }
    await _ensureClientAccess(session, user, clientId);
    final staff = _isPersonalStaff(user);
    if (operation == 'create') {
      final id = payload['id']?.toString();
      final targetId = id != null && _isUuid(id) ? id : _uuid.v4();
      final date = _parseTime(payload['date']) ?? DateTime.now().toUtc();
      final consumed = _intInRange(
        payload['consumed'] ?? payload['calories_in'] ?? 0,
        'consumed',
        0,
        100000,
      );
      final requestedBurned = _intInRange(
        payload['burned'] ?? 0,
        'burned',
        0,
        100000,
      );
      final burned = staff ? requestedBurned : 0;
      final training = (payload['training'] ?? '').toString().trim();
      if (training.length > 255) {
        throw const ValidationException(
          'Название тренировки длиннее 255 символов',
        );
      }
      final existing = await session.execute(
        Sql.named(
          'SELECT user_id FROM calorie_tracking_entries WHERE id = CAST(@id AS uuid)',
        ),
        parameters: {'id': targetId},
      );
      if (existing.isNotEmpty) {
        throw const ConflictException('Запись с таким id уже существует');
      }
      await session.execute(
        Sql.named('''
          INSERT INTO calorie_tracking_entries
            (id, user_id, date, training, consumed, burned,
             created_by, updated_by, created_at, updated_at)
          VALUES (
            CAST(@id AS uuid), CAST(@userId AS uuid), CAST(@date AS timestamptz),
            @training, @consumed, @burned, CAST(@actorId AS uuid),
            CAST(@actorId AS uuid), NOW(), NOW()
          )
        '''),
        parameters: {
          'id': targetId,
          'userId': clientId,
          'date': date,
          'training': training,
          'consumed': consumed,
          'burned': burned,
          'actorId': user.id,
        },
      );
      final version = await _bumpVersion(
        session,
        entityType: 'calorie_entry',
        entityId: targetId,
        user: user,
      );
      final snapshot = await _calorieSnapshot(session, targetId);
      await _recordChange(
        session,
        entityType: 'calorie_entry',
        entityId: targetId,
        operation: 'create',
        version: version,
        user: user,
        payload: snapshot,
      );
      await _audit.record(
        session: session,
        tableName: 'calorie_tracking_entries',
        rowPk: targetId,
        action: 'INSERT',
        context: _auditContext(user),
        newValues: snapshot,
        reason: 'Офлайн-синхронизация: создание записи калорий',
      );
      return {
        'status': 'applied',
        'entity_type': 'calorie_entry',
        'entity_id': targetId,
        'server_version': version,
        'server_payload': snapshot,
        'response': snapshot,
      };
    }
    final id = entityId ?? payload['id']?.toString();
    if (id == null || !_isUuid(id)) {
      throw const ValidationException('Не указан идентификатор записи калорий');
    }
    final rows = await session.execute(
      Sql.named('''
        SELECT * FROM calorie_tracking_entries
         WHERE id = CAST(@id AS uuid) FOR UPDATE
      '''),
      parameters: {'id': id},
    );
    if (rows.isEmpty || rows.first.toColumnMap()['archived_at'] != null) {
      throw const NotFoundException('Запись калорий не найдена');
    }
    final old = rows.first.toColumnMap();
    if (old['user_id'].toString() != clientId) {
      throw const ForbiddenException('Запись принадлежит другому клиенту');
    }
    final version = await _version(session, 'calorie_entry', id);
    if (baseVersion != version) {
      final snapshot = await _calorieSnapshot(session, id);
      return {
        'status': 'conflict',
        'entity_id': id,
        'server_version': version,
        'error': 'Запись калорий уже изменена на сервере',
        'server_payload': snapshot,
        'response': snapshot,
      };
    }
    if (operation == 'delete') {
      await session.execute(
        Sql.named('''
          UPDATE calorie_tracking_entries
             SET archived_at = NOW(), archived_by = CAST(@userId AS uuid),
                 updated_at = NOW(), updated_by = CAST(@userId AS uuid)
           WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': id, 'userId': user.id},
      );
      final newVersion = await _bumpVersion(
        session,
        entityType: 'calorie_entry',
        entityId: id,
        user: user,
      );
      final snapshot = {'id': id, 'deleted': true, 'sync_version': newVersion};
      await _recordChange(
        session,
        entityType: 'calorie_entry',
        entityId: id,
        operation: 'delete',
        version: newVersion,
        user: user,
        payload: snapshot,
      );
      await _audit.record(
        session: session,
        tableName: 'calorie_tracking_entries',
        rowPk: id,
        action: 'UPDATE',
        context: _auditContext(user),
        oldValues: old,
        newValues: {'archived_at': DateTime.now().toUtc().toIso8601String()},
        reason: 'Офлайн-синхронизация: удаление записи калорий',
      );
      return {
        'status': 'applied',
        'entity_type': 'calorie_entry',
        'entity_id': id,
        'server_version': newVersion,
        'server_payload': snapshot,
        'response': snapshot,
      };
    }
    final date = payload.containsKey('date')
        ? _parseTime(payload['date'])
        : old['date'];
    final consumed =
        payload['consumed'] != null || payload['calories_in'] != null
        ? _intInRange(
            payload['consumed'] ?? payload['calories_in'],
            'consumed',
            0,
            100000,
          )
        : (old['consumed'] as num).toInt();
    final burned = staff && payload.containsKey('burned')
        ? _intInRange(payload['burned'], 'burned', 0, 100000)
        : (old['burned'] as num).toInt();
    final training = payload.containsKey('training')
        ? (payload['training'] ?? '').toString().trim()
        : (old['training']?.toString() ?? '');
    if (training.length > 255) {
      throw const ValidationException(
        'Название тренировки длиннее 255 символов',
      );
    }
    await session.execute(
      Sql.named('''
        UPDATE calorie_tracking_entries
           SET date = CAST(@date AS timestamptz), training = @training,
               consumed = @consumed, burned = @burned,
               updated_at = NOW(), updated_by = CAST(@userId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'date': date ?? old['date'],
        'training': training,
        'consumed': consumed,
        'burned': burned,
        'userId': user.id,
      },
    );
    final newVersion = await _bumpVersion(
      session,
      entityType: 'calorie_entry',
      entityId: id,
      user: user,
    );
    final snapshot = await _calorieSnapshot(session, id);
    await _recordChange(
      session,
      entityType: 'calorie_entry',
      entityId: id,
      operation: 'update',
      version: newVersion,
      user: user,
      payload: snapshot,
    );
    await _audit.record(
      session: session,
      tableName: 'calorie_tracking_entries',
      rowPk: id,
      action: 'UPDATE',
      context: _auditContext(user),
      oldValues: old,
      newValues: snapshot,
      reason: 'Офлайн-синхронизация: изменение записи калорий',
    );
    return {
      'status': 'applied',
      'entity_type': 'calorie_entry',
      'entity_id': id,
      'server_version': newVersion,
      'server_payload': snapshot,
      'response': snapshot,
    };
  }

  Future<Map<String, dynamic>> _calorieSnapshot(
    Session session,
    String id,
  ) async {
    final rows = await session.execute(
      Sql.named('''
        SELECT c.*, COALESCE(v.version, 0) AS sync_version
          FROM calorie_tracking_entries c
          LEFT JOIN offline_entity_versions v
                 ON v.entity_type = 'calorie_entry' AND v.entity_id = c.id::text
         WHERE c.id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id},
    );
    return rows.isEmpty ? {'id': id} : _jsonMap(rows.first.toColumnMap());
  }

  Future<Map<String, dynamic>> _applyAnthropometry(
    Session session,
    User user, {
    required String operation,
    required String? entityId,
    required Map<String, dynamic> payload,
    required int baseVersion,
  }) async {
    final clientId = (payload['user_id'] ?? payload['client_id'] ?? user.id)
        .toString();
    if (!_isUuid(clientId))
      throw const ValidationException('Некорректный клиент');
    await _ensureClientAccess(session, user, clientId);
    final weight = payload['weight'];
    if (weight == null || weight is! num || weight < 20 || weight > 500) {
      throw const ValidationException('Вес должен быть числом от 20 до 500 кг');
    }
    final dateTime =
        _parseTime(payload['date_time'] ?? payload['date']) ??
        DateTime.now().toUtc();
    if (operation == 'create') {
      final id = payload['id']?.toString();
      final targetId = id != null && _isUuid(id) ? id : _uuid.v4();
      final existing = await session.execute(
        Sql.named('''
          SELECT id FROM anthropometry_measurements
           WHERE user_id = CAST(@userId AS uuid)
             AND date_time = CAST(@dateTime AS timestamptz)
             AND archived_at IS NULL
        '''),
        parameters: {'userId': clientId, 'dateTime': dateTime},
      );
      String savedId = targetId;
      if (existing.isNotEmpty) {
        // Для персонального веса допускается LWW по одному времени замера,
        // но версия и серверный снимок всё равно сохраняются.
        savedId = existing.first[0].toString();
        final version = await _version(session, 'anthropometry', savedId);
        if (baseVersion != 0 && baseVersion != version) {
          final snapshot = await _anthropometrySnapshot(session, savedId);
          return {
            'status': 'conflict',
            'entity_id': savedId,
            'server_version': version,
            'error': 'Замер веса уже изменён на сервере',
            'server_payload': snapshot,
            'response': snapshot,
          };
        }
        await session.execute(
          Sql.named('''
            UPDATE anthropometry_measurements
               SET weight = @weight, updated_at = NOW(),
                   updated_by = CAST(@actorId AS uuid)
             WHERE id = CAST(@id AS uuid)
          '''),
          parameters: {
            'id': savedId,
            'weight': weight.toDouble(),
            'actorId': user.id,
          },
        );
      } else {
        await session.execute(
          Sql.named('''
            INSERT INTO anthropometry_measurements
              (id, user_id, date_time, weight, created_by, updated_by,
               created_at, updated_at)
            VALUES (
              CAST(@id AS uuid), CAST(@userId AS uuid),
              CAST(@dateTime AS timestamptz), @weight,
              CAST(@actorId AS uuid), CAST(@actorId AS uuid), NOW(), NOW()
            )
          '''),
          parameters: {
            'id': savedId,
            'userId': clientId,
            'dateTime': dateTime,
            'weight': weight.toDouble(),
            'actorId': user.id,
          },
        );
      }
      final version = await _bumpVersion(
        session,
        entityType: 'anthropometry',
        entityId: savedId,
        user: user,
      );
      final snapshot = await _anthropometrySnapshot(session, savedId);
      await _recordChange(
        session,
        entityType: 'anthropometry',
        entityId: savedId,
        operation: 'create',
        version: version,
        user: user,
        payload: snapshot,
      );
      await _audit.record(
        session: session,
        tableName: 'anthropometry_measurements',
        rowPk: savedId,
        action: 'INSERT',
        context: _auditContext(user),
        newValues: snapshot,
        reason: 'Офлайн-синхронизация: замер веса',
      );
      return {
        'status': 'applied',
        'entity_type': 'anthropometry',
        'entity_id': savedId,
        'server_version': version,
        'server_payload': snapshot,
        'response': snapshot,
      };
    }
    final id = entityId ?? payload['id']?.toString();
    if (id == null || !_isUuid(id)) {
      throw const ValidationException('Не указан идентификатор замера');
    }
    final rows = await session.execute(
      Sql.named('''
        SELECT * FROM anthropometry_measurements
         WHERE id = CAST(@id AS uuid) FOR UPDATE
      '''),
      parameters: {'id': id},
    );
    if (rows.isEmpty || rows.first.toColumnMap()['archived_at'] != null) {
      throw const NotFoundException('Замер не найден');
    }
    final old = rows.first.toColumnMap();
    if (old['user_id'].toString() != clientId) {
      throw const ForbiddenException('Замер принадлежит другому клиенту');
    }
    final version = await _version(session, 'anthropometry', id);
    if (baseVersion != version) {
      final snapshot = await _anthropometrySnapshot(session, id);
      return {
        'status': 'conflict',
        'entity_id': id,
        'server_version': version,
        'error': 'Замер веса уже изменён на сервере',
        'server_payload': snapshot,
        'response': snapshot,
      };
    }
    await session.execute(
      Sql.named('''
        UPDATE anthropometry_measurements
           SET weight = @weight, date_time = CAST(@dateTime AS timestamptz),
               updated_at = NOW(), updated_by = CAST(@actorId AS uuid)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'weight': weight.toDouble(),
        'dateTime': dateTime,
        'actorId': user.id,
      },
    );
    final newVersion = await _bumpVersion(
      session,
      entityType: 'anthropometry',
      entityId: id,
      user: user,
    );
    final snapshot = await _anthropometrySnapshot(session, id);
    await _recordChange(
      session,
      entityType: 'anthropometry',
      entityId: id,
      operation: 'update',
      version: newVersion,
      user: user,
      payload: snapshot,
    );
    await _audit.record(
      session: session,
      tableName: 'anthropometry_measurements',
      rowPk: id,
      action: 'UPDATE',
      context: _auditContext(user),
      oldValues: old,
      newValues: snapshot,
      reason: 'Офлайн-синхронизация: изменение веса',
    );
    return {
      'status': 'applied',
      'entity_type': 'anthropometry',
      'entity_id': id,
      'server_version': newVersion,
      'server_payload': snapshot,
      'response': snapshot,
    };
  }

  Future<Map<String, dynamic>> _anthropometrySnapshot(
    Session session,
    String id,
  ) async {
    final rows = await session.execute(
      Sql.named('''
        SELECT m.*, COALESCE(v.version, 0) AS sync_version
          FROM anthropometry_measurements m
          LEFT JOIN offline_entity_versions v
                 ON v.entity_type = 'anthropometry' AND v.entity_id = m.id::text
         WHERE m.id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id},
    );
    return rows.isEmpty ? {'id': id} : _jsonMap(rows.first.toColumnMap());
  }

  // -------------------------------------------------------------------------
  // Чат.
  // -------------------------------------------------------------------------

  Future<Map<String, dynamic>> _applyChatMessage(
    Session session,
    User user, {
    required String? entityId,
    required Map<String, dynamic> payload,
  }) async {
    final chatId = (payload['chat_id'] ?? payload['chatId'] ?? '').toString();
    if (!_isUuid(chatId)) throw const ValidationException('Некорректный чат');
    final content = (payload['content'] ?? '').toString().trim();
    if (content.isEmpty)
      throw const ValidationException('Сообщение не может быть пустым');
    if (content.length > 4000) {
      throw const ValidationException(
        'Сообщение не должно превышать 4000 символов',
      );
    }
    if (payload['attachment_url'] != null ||
        payload['attachment_type'] != null) {
      throw const ValidationException(
        'Вложения нельзя отправить офлайн: требуется загрузка файла',
      );
    }
    final participant = await session.execute(
      Sql.named('''
        SELECT 1 FROM chat_participants
         WHERE chat_id = CAST(@chatId AS uuid) AND user_id = CAST(@userId AS uuid)
      '''),
      parameters: {'chatId': chatId, 'userId': user.id},
    );
    if (participant.isEmpty) {
      throw const ForbiddenException(
        'Пользователь не является участником чата',
      );
    }
    if (await ChatService.instance.isChatBlocked(chatId)) {
      throw const ForbiddenException('Чат с прошлым сотрудником заблокирован');
    }
    final operationId = payload['client_operation_id']?.toString();
    // client_operation_id также приходит в верхнем уровне операции; повтор
    // защищён unique-индексом по (sender_id, client_operation_id).
    final existing = await session.execute(
      Sql.named('''
        SELECT * FROM messages
         WHERE sender_id = CAST(@userId AS uuid)
           AND client_operation_id = @operationId
      '''),
      parameters: {'userId': user.id, 'operationId': operationId},
    );
    if (existing.isNotEmpty) {
      return {
        'status': 'applied',
        'entity_type': 'chat_message',
        'entity_id': existing.first.toColumnMap()['id'].toString(),
        'server_version': 1,
        'response': _jsonMap(existing.first.toColumnMap()),
      };
    }
    final desiredId = entityId ?? payload['id']?.toString();
    final messageId = desiredId != null && _isUuid(desiredId)
        ? desiredId
        : _uuid.v4();
    final rows = await session.execute(
      Sql.named('''
        INSERT INTO messages
          (id, chat_id, sender_id, content, client_operation_id, created_at)
        VALUES (
          CAST(@id AS uuid), CAST(@chatId AS uuid), CAST(@senderId AS uuid),
          @content, @operationId, NOW()
        )
        RETURNING *
      '''),
      parameters: {
        'id': messageId,
        'chatId': chatId,
        'senderId': user.id,
        'content': content,
        'operationId': operationId,
      },
    );
    final message = rows.first.toColumnMap();
    final participants = await session.execute(
      Sql.named(
        'SELECT user_id FROM chat_participants WHERE chat_id = CAST(@chatId AS uuid)',
      ),
      parameters: {'chatId': chatId},
    );
    final recipients = [
      for (final row in participants)
        if (row[0].toString() != user.id) row[0].toString(),
    ];
    if (recipients.isNotEmpty) {
      final senderName = user.fullName.trim().isEmpty
          ? 'Сообщение'
          : user.fullName.trim();
      final service = NotificationService(NotificationRepositoryImpl(_db));
      await service.notifyChatMessage(
        session,
        userIds: recipients,
        chatId: chatId,
        title: senderName,
        body: '$senderName: $content',
        eventKey: 'chat_message:$messageId',
        metadata: {
          'sender_name': senderName,
          'chat_fragment': content,
          'chat_message_id': messageId,
        },
      );
    }
    final chatName = await session.execute(
      Sql.named(
        'SELECT name, type FROM chats WHERE id = CAST(@chatId AS uuid)',
      ),
      parameters: {'chatId': chatId},
    );
    final name = chatName.isEmpty ? null : chatName.first[0]?.toString();
    final snapshot = _jsonMap(message)
      ..['first_name'] = user.firstName
      ..['last_name'] = user.lastName
      ..['chat_name'] = name
      ..['sync_version'] = 1;
    await _recordChange(
      session,
      entityType: 'chat_message',
      entityId: messageId,
      operation: 'create',
      version: 1,
      user: user,
      payload: snapshot,
    );
    await _audit.record(
      session: session,
      tableName: 'messages',
      rowPk: messageId,
      action: 'INSERT',
      context: _auditContext(user),
      newValues: {
        'chat_id': chatId,
        'sender_id': user.id,
        'created_at': message['created_at']?.toString(),
        'client_operation_id': operationId,
      },
      reason: 'Офлайн-синхронизация: сообщение чата',
    );
    return {
      'status': 'applied',
      'entity_type': 'chat_message',
      'entity_id': messageId,
      'server_version': 1,
      'response': snapshot,
    };
  }

  DateTime? _parseOfflineTime(Object? raw, String field) {
    if (raw == null || raw.toString().trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) {
      throw ValidationException('Некорректное время $field');
    }
    return parsed.toUtc();
  }

  DateTime? _parseTime(Object? raw) {
    if (raw == null) return null;
    final parsed = DateTime.tryParse(raw.toString());
    if (parsed == null) {
      throw const ValidationException('Некорректная дата или время');
    }
    return parsed.toUtc();
  }

  int _intInRange(Object? raw, String field, int min, int max) {
    final value = raw is num
        ? raw.toInt()
        : int.tryParse(raw?.toString() ?? '');
    if (value == null || value < min || value > max) {
      throw ValidationException(
        'Поле $field должно быть в диапазоне $min…$max',
      );
    }
    return value;
  }

  // -------------------------------------------------------------------------
  // Pull: снимок/дельта разрешённых пользователю данных.
  // -------------------------------------------------------------------------

  Future<Map<String, dynamic>> pull(User user, {DateTime? since}) async {
    final now = DateTime.now().toUtc();
    final conn = await _db.connection;
    final sinceUtc = since?.toUtc();
    final roles = _roles(user);
    final isAdmin = roles.contains('admin');
    final isManager = roles.contains('manager');
    final isTrainer = roles.contains('trainer');
    final isInstructor = roles.contains('instructor');
    final isClient = roles.contains('client');
    String clientCondition(String alias) {
      if (isAdmin) return 'TRUE';
      if (isManager) return '$alias.manager_id = CAST(@actorId AS uuid)';
      if (isTrainer || isInstructor) {
        return '($alias.trainer_id = CAST(@actorId AS uuid) '
            'OR $alias.instructor_id = CAST(@actorId AS uuid))';
      }
      if (isClient) return '$alias.user_id = CAST(@actorId AS uuid)';
      return 'FALSE';
    }

    // Расписание всегда отдаётся окном «вчера … +7 дней», чтобы клиент не
    // потерял ближайшие занятия при дельта-запросе.
    String scheduleCondition;
    if (isAdmin || isManager) {
      scheduleCondition = 'TRUE';
    } else if (isTrainer || isInstructor) {
      scheduleCondition =
          '(l.trainer_id = CAST(@actorId AS uuid) OR l.instructor_id = CAST(@actorId AS uuid))';
    } else if (isClient) {
      scheduleCondition =
          '(l.client_id = CAST(@actorId AS uuid) OR EXISTS ('
          'SELECT 1 FROM lesson_participants mine '
          'WHERE mine.lesson_id = l.id AND mine.client_id = CAST(@actorId AS uuid)))';
    } else {
      scheduleCondition = 'FALSE';
    }
    // PostgreSQL-клиент отклоняет параметры, не использованные в SQL.
    // Поэтому для каждого запроса передаётся только его набор параметров.
    final scheduleParams = <String, dynamic>{
      'from': now.subtract(const Duration(hours: 12)),
      'to': now.add(const Duration(days: 7)),
      if (scheduleCondition.contains('@actorId')) 'actorId': user.id,
    };
    final clientConditionSql = clientCondition('cp');
    final clientParams = <String, dynamic>{
      if (clientConditionSql.contains('@actorId')) 'actorId': user.id,
    };
    final clientSinceParams = <String, dynamic>{
      ...clientParams,
      if (sinceUtc != null) 'since': sinceUtc,
    };
    final actorSinceParams = <String, dynamic>{
      'actorId': user.id,
      if (sinceUtc != null) 'since': sinceUtc,
    };
    final lessonRows = await conn.execute(
      Sql.named('''
        SELECT l.*,
               COALESCE(v.version, 0) AS sync_version,
               f.exercise_overrides,
               t.name AS training_plan_name,
               tr.last_name || ' ' || tr.first_name AS trainer_name,
               ins.last_name || ' ' || ins.first_name AS instructor_name
          FROM lessons l
          LEFT JOIN offline_entity_versions v
                 ON v.entity_type = 'lesson' AND v.entity_id = l.id::text
          LEFT JOIN offline_lesson_facts f ON f.lesson_id = l.id
          LEFT JOIN client_training_plans ctp ON ctp.id = l.client_training_plan_id
          LEFT JOIN training_plan_templates t ON t.id = ctp.training_plan_template_id
          LEFT JOIN users tr ON tr.id = l.trainer_id
          LEFT JOIN users ins ON ins.id = l.instructor_id
         WHERE l.archived_at IS NULL
           AND l.start_plan_at >= CAST(@from AS timestamptz)
           AND l.start_plan_at < CAST(@to AS timestamptz)
           AND $scheduleCondition
         ORDER BY l.start_plan_at
      '''),
      parameters: scheduleParams,
    );
    final lessons = [for (final row in lessonRows) _jsonMap(row.toColumnMap())];
    final lessonIds = [
      for (final lesson in lessons)
        if (lesson['id'] != null) lesson['id'].toString(),
    ];
    final participantsByLesson = <String, List<Map<String, dynamic>>>{};
    if (lessonIds.isNotEmpty) {
      final participantRows = await conn.execute(
        Sql.named('''
          SELECT lp.*, TRIM(CONCAT_WS(' ', u.last_name, u.first_name)) AS full_name
            FROM lesson_participants lp
            JOIN users u ON u.id = lp.client_id
           WHERE lp.lesson_id = ANY(CAST(@ids AS uuid[]))
           ORDER BY lp.created_at
        '''),
        parameters: {'ids': lessonIds},
      );
      for (final row in participantRows) {
        final map = _jsonMap(row.toColumnMap());
        final id = map['lesson_id']?.toString();
        if (id == null) continue;
        participantsByLesson.putIfAbsent(id, () => []).add(map);
      }
    }
    for (final lesson in lessons) {
      lesson['participants'] =
          participantsByLesson[lesson['id']?.toString()] ?? const [];
    }

    final clientRows = await conn.execute(
      Sql.named('''
        SELECT u.id, TRIM(CONCAT_WS(' ', u.last_name, u.first_name, u.middle_name)) AS full_name,
               cp.manager_id, cp.trainer_id, cp.instructor_id,
               u.updated_at
          FROM client_profiles cp
          JOIN users u ON u.id = cp.user_id
         WHERE $clientConditionSql
         ORDER BY full_name
      '''),
      parameters: clientParams,
    );
    final clients = [
      for (final row in clientRows)
        {
          ..._jsonMap(row.toColumnMap()),
          'manager_id': row[2]?.toString(),
          'trainer_id': row[3]?.toString(),
          'instructor_id': row[4]?.toString(),
        },
    ];

    final planRows = await conn.execute(
      Sql.named('''
        SELECT p.id, p.user_id, p.training_plan_template_id, p.goal, p.notes,
               p.is_active, p.assigned_at, p.updated_at,
               t.name AS plan_name,
               COALESCE(v.version, 0) AS sync_version
          FROM client_training_plans p
          JOIN client_profiles cp ON cp.user_id = p.user_id
          LEFT JOIN training_plan_templates t ON t.id = p.training_plan_template_id
          LEFT JOIN offline_entity_versions v
                 ON v.entity_type = 'training_plan' AND v.entity_id = p.id::text
         WHERE p.is_active AND p.archived_at IS NULL AND $clientConditionSql
           ${sinceUtc == null ? '' : 'AND p.updated_at > CAST(@since AS timestamptz)'}
         ORDER BY p.updated_at DESC
      '''),
      parameters: clientSinceParams,
    );

    final measurementRows = await conn.execute(
      Sql.named('''
        SELECT * FROM (
          SELECT m.id, m.user_id, m.date_time, m.weight, m.updated_at,
                 COALESCE(v.version, 0) AS sync_version,
                 ROW_NUMBER() OVER (PARTITION BY m.user_id ORDER BY m.date_time DESC) AS rn
            FROM anthropometry_measurements m
            JOIN client_profiles cp ON cp.user_id = m.user_id
            LEFT JOIN offline_entity_versions v
                   ON v.entity_type = 'anthropometry' AND v.entity_id = m.id::text
           WHERE m.archived_at IS NULL AND $clientConditionSql
             ${sinceUtc == null ? '' : 'AND m.updated_at > CAST(@since AS timestamptz)'}
        ) ranked
        WHERE rn <= 10
        ORDER BY user_id, date_time DESC
      '''),
      parameters: clientSinceParams,
    );

    final calorieRows = await conn.execute(
      Sql.named('''
        SELECT c.id, c.user_id, c.date, c.training, c.consumed, c.burned,
               c.updated_at, COALESCE(v.version, 0) AS sync_version
          FROM calorie_tracking_entries c
          JOIN client_profiles cp ON cp.user_id = c.user_id
          LEFT JOIN offline_entity_versions v
                 ON v.entity_type = 'calorie_entry' AND v.entity_id = c.id::text
         WHERE c.archived_at IS NULL AND $clientConditionSql
           ${sinceUtc == null ? '' : 'AND c.updated_at > CAST(@since AS timestamptz)'}
         ORDER BY c.date DESC
         LIMIT 200
      '''),
      parameters: clientSinceParams,
    );

    final chatRows = await conn.execute(
      Sql.named('''
        SELECT c.id, c.name, c.type, c.updated_at,
               (SELECT m.content FROM messages m WHERE m.chat_id = c.id
                 ORDER BY m.created_at DESC LIMIT 1) AS last_message
          FROM chats c
          JOIN chat_participants mine ON mine.chat_id = c.id
         WHERE mine.user_id = CAST(@actorId AS uuid)
           ${sinceUtc == null ? '' : 'AND c.updated_at > CAST(@since AS timestamptz)'}
         ORDER BY c.updated_at DESC
      '''),
      parameters: actorSinceParams,
    );
    final messageRows = await conn.execute(
      Sql.named('''
        SELECT * FROM (
          SELECT m.id, m.chat_id, m.sender_id, m.content, m.attachment_url,
                 m.attachment_type, m.created_at, m.client_operation_id,
                 TRIM(CONCAT_WS(' ', u.last_name, u.first_name)) AS sender_name,
                 ROW_NUMBER() OVER (PARTITION BY m.chat_id ORDER BY m.created_at DESC) AS rn
            FROM messages m
            JOIN users u ON u.id = m.sender_id
            JOIN chat_participants mine ON mine.chat_id = m.chat_id
           WHERE mine.user_id = CAST(@actorId AS uuid)
             ${sinceUtc == null ? '' : 'AND m.created_at > CAST(@since AS timestamptz)'}
        ) ranked
        WHERE rn <= 100
        ORDER BY chat_id, created_at ASC
      '''),
      parameters: actorSinceParams,
    );

    final notificationRows = await conn.execute(
      Sql.named('''
        SELECT id, type, title, body, lesson_id, lesson_start_at, old_start_at,
               lead_id, chat_id, read_at, created_at
          FROM notifications
         WHERE user_id = CAST(@actorId AS uuid)
           ${sinceUtc == null ? '' : 'AND created_at > CAST(@since AS timestamptz)'}
         ORDER BY created_at DESC
         LIMIT 100
      '''),
      parameters: actorSinceParams,
    );

    return {
      'server_time': now.toIso8601String(),
      'cursor': now.toIso8601String(),
      'since': sinceUtc?.toIso8601String(),
      'roles': roles.toList(),
      'datasets': {
        'schedule': lessons,
        'clients': clients,
        'training_plans': [
          for (final row in planRows) _jsonMap(row.toColumnMap()),
        ],
        'measurements': [
          for (final row in measurementRows) _jsonMap(row.toColumnMap()),
        ],
        'calorie_entries': [
          for (final row in calorieRows) _jsonMap(row.toColumnMap()),
        ],
        'chats': [for (final row in chatRows) _jsonMap(row.toColumnMap())],
        'messages': [
          for (final row in messageRows) _jsonMap(row.toColumnMap()),
        ],
        'notifications': [
          for (final row in notificationRows) _jsonMap(row.toColumnMap()),
        ],
      },
    };
  }

  // -------------------------------------------------------------------------
  // Конфликты.
  // -------------------------------------------------------------------------

  Future<Map<String, dynamic>> status(User user) async {
    final conn = await _db.connection;
    final admin = _isAdmin(user) || _isManager(user);
    final rows = await conn.execute(
      Sql.named('''
        SELECT COUNT(*)::int FROM offline_sync_operations
         WHERE status = 'conflict' ${admin ? '' : 'AND user_id = CAST(@userId AS uuid)'}
      '''),
      parameters: admin ? <String, dynamic>{} : {'userId': user.id},
    );
    return {
      'server_time': DateTime.now().toUtc().toIso8601String(),
      'conflicts': (rows.first[0] as num).toInt(),
      'allowed_operations': allowedOperations,
    };
  }

  Future<List<Map<String, dynamic>>> listConflicts(User user) async {
    final conn = await _db.connection;
    final canSeeAll = _isAdmin(user) || _isManager(user);
    final rows = await conn.execute(
      Sql.named('''
        SELECT o.*, o.id AS conflict_id,
               TRIM(CONCAT_WS(' ', u.last_name, u.first_name)) AS owner_name
          FROM offline_sync_operations o
          JOIN users u ON u.id = o.user_id
         WHERE o.status = 'conflict'
           ${canSeeAll ? '' : 'AND o.user_id = CAST(@userId AS uuid)'}
         ORDER BY o.created_at DESC
         LIMIT 200
      '''),
      parameters: canSeeAll ? <String, dynamic>{} : {'userId': user.id},
    );
    return [for (final row in rows) _jsonMap(row.toColumnMap())];
  }

  Future<Map<String, dynamic>> resolveConflict(
    User user, {
    required String conflictId,
    required String action,
    required AuditContext audit,
  }) async {
    if (!_isUuid(conflictId))
      throw const ValidationException('Некорректный конфликт');
    if (!const {
      'accept_server',
      'accept_local',
      'retry',
      'delete_local',
    }.contains(action)) {
      throw const ValidationException(
        'Неизвестное действие разрешения конфликта',
      );
    }
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named(
        '''
        SELECT o.*, o.id AS conflict_id, u.roles_cache
          FROM offline_sync_operations o
          JOIN users u ON u.id = o.user_id
         WHERE o.id = CAST(@id AS uuid)
      '''
            .replaceFirst(
              'SELECT o.*, o.id AS conflict_id, u.roles_cache',
              'SELECT o.*, o.id AS conflict_id, NULL::text AS roles_cache',
            ),
      ),
      parameters: {'id': conflictId},
    );
    // Приведённый выше запрос намеренно не зависит от несуществующих колонок:
    // владелец операции определяется отдельно.
    if (rows.isEmpty) throw const NotFoundException('Конфликт не найден');
    final conflict = rows.first.toColumnMap();
    if (conflict['status'] != 'conflict') {
      throw const ConflictException(
        'Конфликт уже разрешён или не является конфликтом',
      );
    }
    final ownerId = conflict['user_id'].toString();
    final isOwner = ownerId == user.id;
    final canResolveShared = _isAdmin(user) || _isManager(user);
    if (!isOwner && !canResolveShared) {
      throw const ForbiddenException('Нет прав на разрешение чужого конфликта');
    }
    final ownerRows = await conn.execute(
      Sql.named('''
        SELECT u.id, u.first_name, u.last_name, u.middle_name, u.email, u.phone,
          u.date_of_birth, u.gender, u.photo_url,
               COALESCE(json_agg(DISTINCT jsonb_build_object(
                 'id', r.id, 'name', r.name, 'title', r.title, 'icon', r.icon))
                 FILTER (WHERE r.id IS NOT NULL), '[]'::json) AS roles
          FROM users u
          LEFT JOIN user_roles ur ON ur.user_id = u.id AND ur.archived_at IS NULL
          LEFT JOIN roles r ON r.id = ur.role_id
         WHERE u.id = CAST(@id AS uuid)
         GROUP BY u.id
      '''),
      parameters: {'id': ownerId},
    );
    if (ownerRows.isEmpty)
      throw const NotFoundException('Владелец операции не найден');
    final ownerRow = ownerRows.first.toColumnMap();
    final owner = _userFromRow(ownerRow);
    final localPayload = conflict['local_payload'] is String
        ? jsonDecode(conflict['local_payload'] as String)
        : conflict['local_payload'];
    final serverVersion = (conflict['server_version'] as num?)?.toInt() ?? 0;
    final entityType = conflict['entity_type'].toString();
    final operation = conflict['operation'].toString();
    final entityId = conflict['entity_id']?.toString();

    if (action == 'accept_server' || action == 'delete_local') {
      return _db.runTx((session) async {
        await _markResolved(
          session,
          conflictId,
          user.id,
          action,
          action == 'accept_server'
              ? 'Принят серверный вариант'
              : 'Локальная операция удалена',
        );
        await _audit.record(
          session: session,
          tableName: 'offline_sync_operations',
          rowPk: conflictId,
          action: 'UPDATE',
          context: audit,
          newValues: {'status': 'resolved', 'resolution': action},
          reason: 'Разрешение конфликта офлайн-синхронизации: $action',
        );
        return {'id': conflictId, 'status': 'resolved', 'resolution': action};
      });
    }

    // accept_local и retry применяют локальный payload поверх актуальной
    // серверной версии. Для общих данных это осознанное решение пользователя.
    final payload = localPayload is Map
        ? Map<String, dynamic>.from(localPayload)
        : <String, dynamic>{};
    try {
      return await _db.runTx((session) async {
        await session.execute(
          Sql.named(
            "SELECT pg_advisory_xact_lock(hashtext('offline_sync_' || @userId || '_' || @op))",
          ),
          parameters: {'userId': user.id, 'op': conflictId},
        );
        final applied = await _apply(
          session,
          owner,
          entityType: entityType,
          operation: operation,
          entityId: entityId,
          payload: payload,
          baseVersion: serverVersion,
        );
        final appliedStatus = applied['status'].toString();
        final newVersion = (applied['server_version'] as num?)?.toInt();
        final response = applied['response'];
        await session.execute(
          Sql.named('''
            UPDATE offline_sync_operations
               SET status = CASE WHEN @appliedStatus = 'applied' THEN 'resolved' ELSE 'conflict' END,
                   resolution = @resolution,
                   resolved_by = CAST(@resolverId AS uuid),
                   resolved_at = CASE WHEN @appliedStatus = 'applied' THEN NOW() ELSE NULL END,
                   server_version = COALESCE(@serverVersion, server_version),
                   server_payload = CAST(@serverPayload AS jsonb),
                   response = COALESCE(CAST(@response AS jsonb), response),
                   error_text = CASE WHEN @appliedStatus = 'applied' THEN NULL ELSE @error END
             WHERE id = CAST(@id AS uuid)
          '''),
          parameters: {
            'id': conflictId,
            'appliedStatus': appliedStatus,
            'resolution': action,
            'resolverId': user.id,
            'serverVersion': newVersion,
            'serverPayload': applied['server_payload'] == null
                ? null
                : jsonEncode(applied['server_payload']),
            'response': response is Map ? jsonEncode(response) : null,
            'error': appliedStatus == 'applied'
                ? null
                : applied['error']?.toString(),
          },
        );
        if (appliedStatus != 'applied') {
          throw ConflictException(
            applied['error']?.toString() ??
                'Повторное применение снова дало конфликт',
          );
        }
        await _audit.record(
          session: session,
          tableName: 'offline_sync_operations',
          rowPk: conflictId,
          action: 'UPDATE',
          context: audit,
          oldValues: {'status': 'conflict', 'server_version': serverVersion},
          newValues: {
            'status': 'resolved',
            'resolution': action,
            'server_version': newVersion,
          },
          reason: 'Разрешение конфликта офлайн-синхронизации: $action',
        );
        return {
          'id': conflictId,
          'status': 'resolved',
          'resolution': action,
          'server_version': newVersion,
          'response': response,
        };
      });
    } on AppException catch (error) {
      throw ConflictException(error.message);
    }
  }

  Future<void> _markResolved(
    Session session,
    String id,
    String userId,
    String resolution,
    String? error,
  ) async {
    await session.execute(
      Sql.named('''
        UPDATE offline_sync_operations
           SET status = 'resolved', resolution = @resolution,
               resolved_by = CAST(@userId AS uuid), resolved_at = NOW(),
               error_text = COALESCE(@error, error_text)
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'userId': userId,
        'resolution': resolution,
        'error': error,
      },
    );
  }

  User _userFromRow(Map<String, dynamic> row) {
    final rolesRaw = row['roles'];
    final roles = <Role>[];
    if (rolesRaw is List) {
      for (final item in rolesRaw) {
        if (item is Map) {
          roles.add(
            Role(
              id: item['id']?.toString() ?? '',
              name: item['name']?.toString() ?? '',
              title:
                  item['title']?.toString() ?? item['name']?.toString() ?? '',
            ),
          );
        }
      }
    } else if (rolesRaw is String) {
      try {
        final decoded = jsonDecode(rolesRaw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              roles.add(
                Role(
                  id: item['id']?.toString() ?? '',
                  name: item['name']?.toString() ?? '',
                  title:
                      item['title']?.toString() ??
                      item['name']?.toString() ??
                      '',
                ),
              );
            }
          }
        }
      } catch (_) {
        // Роли отсутствуют: операция будет отклонена проверкой прав.
      }
    }
    final now = DateTime.now().toUtc();
    return User(
      id: ownerId(row),
      passwordHash: '',
      firstName: row['first_name']?.toString() ?? '',
      lastName: row['last_name']?.toString() ?? '',
      middleName: row['middle_name']?.toString(),
      email: row['email']?.toString(),
      phone: row['phone']?.toString(),
      dateOfBirth: row['date_of_birth'] is DateTime
          ? row['date_of_birth'] as DateTime
          : DateTime.tryParse(row['date_of_birth']?.toString() ?? ''),
      gender: row['gender']?.toString(),
      photoUrl: row['photo_url']?.toString(),
      roles: roles,
      createdAt: now,
      updatedAt: now,
    );
  }

  String ownerId(Map<String, dynamic> row) => row['id'].toString();

  Map<String, dynamic> _jsonMap(Map<String, dynamic> row) {
    return {
      for (final entry in row.entries) entry.key: _jsonValue(entry.value),
    };
  }

  Object? _jsonValue(Object? value) {
    if (value is DateTime) return value.toUtc().toIso8601String();
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _jsonValue(entry.value),
      };
    }
    if (value is Iterable) {
      return [for (final item in value) _jsonValue(item)];
    }
    if (value is BigInt) return value.toInt();
    return value;
  }
}
