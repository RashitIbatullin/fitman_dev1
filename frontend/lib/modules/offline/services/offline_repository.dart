import 'dart:async';

import 'package:fitman_app/modules/offline/data/offline_database.dart';
import 'package:fitman_app/modules/offline/data/offline_models.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:uuid/uuid.dart';

/// Разрешённые офлайн-действия по ролям. Используется UI, чтобы не показывать
/// кнопки, которые сервер всё равно отклонит.
class OfflineCapabilities {
  const OfflineCapabilities({
    required this.canManageLessons,
    required this.canManageClientsMetrics,
    required this.canManageOwnMetrics,
    required this.canReadOnly,
  });

  final bool canManageLessons;
  final bool canManageClientsMetrics;
  final bool canManageOwnMetrics;
  final bool canReadOnly;

  bool get canWrite =>
      canManageLessons || canManageClientsMetrics || canManageOwnMetrics;

  factory OfflineCapabilities.forRoles(Iterable<String> roles) {
    final set = roles.toSet();
    final trainer = set.contains('trainer') || set.contains('instructor');
    final client = set.contains('client');
    final staff = set.any(
      const {'admin', 'manager', 'trainer', 'instructor'}.contains,
    );
    return OfflineCapabilities(
      canManageLessons: trainer,
      canManageClientsMetrics: trainer,
      canManageOwnMetrics: client,
      canReadOnly: !trainer && !client && staff,
    );
  }
}

/// Локальные операции, доступные без сети. Каждая сразу меняет кэш
/// (оптимистичная запись) и добавляет операцию в очередь.
class OfflineRepository {
  OfflineRepository({OfflineDatabase? database, Uuid? uuid})
    : _db = database ?? OfflineDatabase.instance,
      _uuid = uuid ?? const Uuid();

  final OfflineDatabase _db;
  final Uuid _uuid;

  int _versionOf(Map<String, dynamic> item) =>
      (item['sync_version'] as num?)?.toInt() ?? 0;

  Future<PendingSyncOperation> _enqueue({
    required String userId,
    required String entityType,
    required String entityId,
    required String operation,
    required Map<String, dynamic> payload,
    required int baseVersion,
  }) async {
    final item = PendingSyncOperation(
      id: _uuid.v4(),
      ownerId: userId,
      entityType: entityType,
      entityId: entityId,
      operation: operation,
      payload: payload,
      baseVersion: baseVersion,
      attempts: 0,
      status: PendingSyncOperation.statusQueued,
      createdAt: DateTime.now().toUtc(),
      nextRetryAt: DateTime.now().toUtc(),
    );
    await _db.putOperation(item);
    return item;
  }

  Future<Map<String, dynamic>?> _findLesson(
    String userId,
    String lessonId,
  ) async {
    final entry = await _db.loadDataset(userId, 'schedule');
    for (final item in entry.payload) {
      if (item['id']?.toString() == lessonId) return item;
    }
    return null;
  }

  /// Отметка начала занятия. Время фиксируется локально, сервер проверит
  /// права, версию и отсутствие отмены.
  Future<void> startLesson({
    required String userId,
    required String lessonId,
    DateTime? at,
  }) async {
    final lesson = await _findLesson(userId, lessonId);
    if (lesson == null) throw StateError('Занятие не найдено в кэше');
    final timestamp = (at ?? DateTime.now()).toUtc();
    final baseVersion = _versionOf(lesson);
    await _db.updateDataset(userId, 'schedule', (items) {
      return [
        for (final item in items)
          if (item['id']?.toString() == lessonId)
            {...item, 'start_fact_at': timestamp.toIso8601String()}
          else
            item,
      ];
    });
    await _enqueue(
      userId: userId,
      entityType: 'lesson',
      entityId: lessonId,
      operation: 'update',
      payload: {
        'lesson_id': lessonId,
        'start_fact_at': timestamp.toIso8601String(),
      },
      baseVersion: baseVersion,
    );
  }

  /// Завершение занятия с посещаемостью (participant_id → статус 1..4).
  Future<void> finishLesson({
    required String userId,
    required String lessonId,
    required Map<String, int> attendance,
    String? note,
    DateTime? at,
  }) async {
    final lesson = await _findLesson(userId, lessonId);
    if (lesson == null) throw StateError('Занятие не найдено в кэше');
    final timestamp = (at ?? DateTime.now()).toUtc();
    final baseVersion = _versionOf(lesson);
    final startFact = DateTime.tryParse(
      lesson['start_fact_at']?.toString() ?? '',
    );
    await _db.updateDataset(userId, 'schedule', (items) {
      return [
        for (final item in items)
          if (item['id']?.toString() == lessonId)
            {
              ...item,
              'complete': 1,
              'start_fact_at': (startFact ?? timestamp)
                  .toUtc()
                  .toIso8601String(),
              'finish_fact_at': timestamp.toIso8601String(),
              'note': ?note,
              'participants': [
                for (final participant
                    in (item['participants'] as List? ?? const []))
                  if (participant is Map)
                    {
                      ...Map<String, dynamic>.from(participant),
                      if (attendance.containsKey(participant['id']?.toString()))
                        'status': attendance[participant['id'].toString()],
                    }
                  else
                    participant,
              ],
            }
          else
            item,
      ];
    });
    await _enqueue(
      userId: userId,
      entityType: 'lesson',
      entityId: lessonId,
      operation: 'update',
      payload: {
        'lesson_id': lessonId,
        'complete': true,
        'finish_fact_at': timestamp.toIso8601String(),
        'note': note,
        'attendance': attendance,
      },
      baseVersion: baseVersion,
    );
  }

  /// Изменение фактических параметров/примечания/упражнений «на лету».
  Future<void> updateLessonFacts({
    required String userId,
    required String lessonId,
    String? note,
    List<Map<String, dynamic>>? exercises,
  }) async {
    final lesson = await _findLesson(userId, lessonId);
    if (lesson == null) throw StateError('Занятие не найдено в кэше');
    final baseVersion = _versionOf(lesson);
    await _db.updateDataset(userId, 'schedule', (items) {
      return [
        for (final item in items)
          if (item['id']?.toString() == lessonId)
            {...item, 'note': ?note, 'exercise_overrides': ?exercises}
          else
            item,
      ];
    });
    await _enqueue(
      userId: userId,
      entityType: 'lesson',
      entityId: lessonId,
      operation: 'update',
      payload: {
        'lesson_id': lessonId,
        'note': ?note,
        'exercise_overrides': ?exercises,
      },
      baseVersion: baseVersion,
    );
  }

  /// Дневник калорий: create/update/delete.
  Future<PendingSyncOperation> saveCalorieEntry({
    required String userId,
    required String clientId,
    String? entryId,
    DateTime? date,
    required int consumed,
    int burned = 0,
    String training = '',
  }) async {
    final create = entryId == null;
    final id = entryId ?? _uuid.v4();
    final entry = await _db.loadDataset(userId, 'calorie_entries');
    Map<String, dynamic>? existing;
    if (!create) {
      for (final item in entry.payload) {
        if (item['id']?.toString() == id) existing = item;
      }
    }
    final timestamp = (date ?? DateTime.now()).toUtc();
    final baseVersion = existing == null ? 0 : _versionOf(existing);
    final payload = <String, dynamic>{
      'id': id,
      'user_id': clientId,
      'date': timestamp.toIso8601String(),
      'training': training,
      'consumed': consumed,
      'burned': burned,
    };
    final local = {
      ...?existing,
      ...payload,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    await _db.updateDataset(userId, 'calorie_entries', (items) {
      return [
        if (create) local,
        for (final item in items)
          if (item['id']?.toString() == id) local else item,
      ]..sort((a, b) {
        final left = a['date']?.toString() ?? '';
        final right = b['date']?.toString() ?? '';
        return right.compareTo(left);
      });
    });
    return _enqueue(
      userId: userId,
      entityType: 'calorie_entry',
      entityId: id,
      operation: create ? 'create' : 'update',
      payload: payload,
      baseVersion: baseVersion,
    );
  }

  Future<PendingSyncOperation> deleteCalorieEntry({
    required String userId,
    required String clientId,
    required String entryId,
  }) async {
    final entry = await _db.loadDataset(userId, 'calorie_entries');
    Map<String, dynamic>? existing;
    for (final item in entry.payload) {
      if (item['id']?.toString() == entryId) existing = item;
    }
    final baseVersion = existing == null ? 0 : _versionOf(existing);
    await _db.updateDataset(
      userId,
      'calorie_entries',
      (items) => [
        for (final item in items)
          if (item['id']?.toString() != entryId) item,
      ],
    );
    return _enqueue(
      userId: userId,
      entityType: 'calorie_entry',
      entityId: entryId,
      operation: 'delete',
      payload: {'id': entryId, 'user_id': clientId},
      baseVersion: baseVersion,
    );
  }

  /// Вес клиента: создание/изменение замера.
  Future<PendingSyncOperation> saveWeight({
    required String userId,
    required String clientId,
    String? measurementId,
    required double weight,
    DateTime? dateTime,
  }) async {
    final create = measurementId == null;
    final id = measurementId ?? _uuid.v4();
    final entry = await _db.loadDataset(userId, 'measurements');
    Map<String, dynamic>? existing;
    for (final item in entry.payload) {
      if (item['id']?.toString() == id) existing = item;
    }
    final timestamp = (dateTime ?? DateTime.now()).toUtc();
    final baseVersion = existing == null ? 0 : _versionOf(existing);
    final payload = {
      'id': id,
      'user_id': clientId,
      'date_time': timestamp.toIso8601String(),
      'weight': weight,
    };
    final local = {
      ...?existing,
      ...payload,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    await _db.updateDataset(userId, 'measurements', (items) {
      return [
        if (create) local,
        for (final item in items)
          if (item['id']?.toString() == id) local else item,
      ];
    });
    return _enqueue(
      userId: userId,
      entityType: 'anthropometry',
      entityId: id,
      operation: create ? 'create' : 'update',
      payload: payload,
      baseVersion: baseVersion,
    );
  }

  /// Сообщение чата: локальный id становится серверным id сообщения.
  Future<PendingSyncOperation> sendChatMessage({
    required String userId,
    required String currentUserId,
    required String chatId,
    required String content,
    required String senderName,
  }) async {
    final messageId = _uuid.v4();
    final operation = await _enqueue(
      userId: userId,
      entityType: 'chat_message',
      entityId: messageId,
      operation: 'create',
      payload: {'id': messageId, 'chat_id': chatId, 'content': content},
      baseVersion: 0,
    );
    await _db.updateDataset(userId, 'messages', (items) {
      final local = {
        'id': messageId,
        'chat_id': chatId,
        'sender_id': currentUserId,
        'content': content,
        'sender_name': senderName,
        'created_at': DateTime.now().toUtc().toIso8601String(),
        'client_operation_id': operation.id,
        'pending': true,
      };
      return [...items, local]..sort((a, b) {
        final left = a['created_at']?.toString() ?? '';
        final right = b['created_at']?.toString() ?? '';
        return left.compareTo(right);
      });
    });
    return operation;
  }

  /// Отметить push-регистрацию/устройства недоступна офлайн; только чтение.
  bool canEditLesson(User user, Map<String, dynamic> lesson) {
    final roles = user.roles.map((role) => role.name).toSet();
    if (!roles.contains('trainer') && !roles.contains('instructor')) {
      return false;
    }
    return lesson['trainer_id']?.toString() == user.id ||
        lesson['instructor_id']?.toString() == user.id;
  }
}
