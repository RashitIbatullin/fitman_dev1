import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_backend/modules/schedule/models/center_closure_input.dart';
import 'package:fitman_backend/modules/schedule/repositories/center_closure_repository.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Бизнес-правила разовых закрытий центра.
///
/// Закрытие — исключение на интервал, а не правка недельного графика.
/// Если в интервал попадают будущие занятия, сервис либо отменяет их
/// в той же транзакции, либо возвращает список, пока администратор
/// не перенесёт их вручную.
class CenterClosureService {
  CenterClosureService(
    this._repository,
    this._slotRepository,
    this._slotService,
    this._db, {
    AuditService auditService = const AuditService(),
    NotificationService? notifications,
  }) : _auditService = auditService,
       _notifications = notifications;

  final CenterClosureRepository _repository;
  final TrainingSlotRepository _slotRepository;
  final TrainingSlotService _slotService;
  final Database _db;
  final AuditService _auditService;
  final NotificationService? _notifications;

  Future<List<Map<String, dynamic>>> list() async {
    final conn = await _db.connection;
    final rows = await _repository.list(session: conn);
    return [for (final row in rows) _closureJson(row)];
  }

  Future<List<Map<String, dynamic>>> preview(
    DateTime startsAt,
    DateTime? endsAt,
  ) async {
    _validatePeriod(startsAt, endsAt);
    final conn = await _db.connection;
    final rows = await _repository.affectedLessons(
      startsAt,
      endsAt,
      session: conn,
    );
    return [for (final row in rows) _affectedJson(row)];
  }

  Future<CenterClosureResult> create(
    CenterClosureInput input,
    AuditContext audit,
  ) async {
    _validateInput(input);
    final conn = await _db.connection;
    final affected = await _repository.affectedLessons(
      input.startsAt,
      input.endsAt,
      session: conn,
    );
    return _createWithCancellation(input, affected, audit);
  }

  Future<CenterClosureResult> _createWithCancellation(
    CenterClosureInput input,
    List<Map<String, dynamic>> affected,
    AuditContext audit,
  ) async {
    final userId = audit.actorId ?? '';
    return _db.runTx((session) async {
      final closureId = await _repository.insert(
        input,
        userId,
        session: session,
      );
      final reason = 'Центр закрыт: ${input.title}. ${input.reason}'.trim();
      final cancelled = <Map<String, dynamic>>[];

      for (final row in affected) {
        final lessonId = row['id'].toString();
        final oldLesson = await _slotRepository.getLesson(
          lessonId,
          session: session,
        );
        if (oldLesson == null) continue;
        final participants = await _slotRepository.lessonParticipants(
          lessonId,
          session: session,
        );
        final oldJson = _lessonSnapshot(oldLesson, participants);

        await _slotRepository.cancelLessonRow(
          id: lessonId,
          reason: reason,
          cancelReasonCode: LessonCancelReasons.centerClosure,
          userId: userId,
          closureId: closureId,
          session: session,
        );
        await _slotRepository.releaseUsages(lessonId, session: session);
        await _slotRepository.releaseBookings(lessonId, session: session);
        await _slotRepository.insertEvent(
          lessonId: lessonId,
          eventType: 'cancel',
          oldStartAt: row['start_plan_at'] as DateTime?,
          oldRoomId: row['room_id']?.toString(),
          reason: reason,
          reasonCode: LessonCancelReasons.centerClosure,
          changedBy: userId,
          requestId: audit.requestId,
          session: session,
        );

        if (oldLesson['published_at'] != null) {
          await _notifications?.notifyLesson(
            session,
            lesson: oldLesson,
            participants: participants,
            type: NotificationType.closureCancelled,
            title: 'Занятие отменено: центр закрыт',
            body: 'Занятие отменено. $reason',
            excludeUserId: userId,
          );
        }

        final updated = await _slotRepository.getLesson(
          lessonId,
          session: session,
        );
        final newJson = _lessonSnapshot(updated!, participants);
        await _auditService.record(
          session: session,
          tableName: 'lessons',
          rowPk: lessonId,
          action: 'UPDATE',
          context: audit,
          oldValues: oldJson,
          newValues: newJson,
          reason: reason,
        );
        cancelled.add(_affectedJson(row));
      }

      final created = await _repository.get(closureId, session: session);
      final json = _closureJson(created!);
      await _auditService.record(
        session: session,
        tableName: 'center_closures',
        rowPk: closureId,
        action: 'INSERT',
        context: audit,
        newValues: json,
      );
      return CenterClosureResult(closure: json, cancelledLessons: cancelled);
    });
  }

  Future<Map<String, dynamic>> cancel(
    String id,
    String? reason,
    AuditContext audit,
  ) async {
    final normalized = reason?.trim();
    if (normalized == null || normalized.isEmpty) {
      throw const ValidationException('Укажите причину отмены закрытия');
    }
    final conn = await _db.connection;
    final old = await _repository.get(id, session: conn);
    if (old == null) {
      throw const NotFoundException('Закрытие не найдено');
    }
    if ((old['status'] as num).toInt() == 2) {
      throw const ConflictException('Закрытие уже отменено');
    }
    final oldJson = _closureJson(old);

    return _db.runTx((session) async {
      await _repository.cancel(
        id: id,
        reason: normalized,
        userId: audit.actorId ?? '',
        session: session,
      );
      final updated = await _repository.get(id, session: session);
      final newJson = _closureJson(updated!);
      await _auditService.record(
        session: session,
        tableName: 'center_closures',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: oldJson,
        newValues: newJson,
        reason: normalized,
      );
      return newJson;
    });
  }

  // ---------------------------------------------------------------------------
  // Восстановление занятий после снятия закрытия
  // ---------------------------------------------------------------------------

  /// Отменённые закрытием будущие занятия и возможность их восстановления.
  Future<List<Map<String, dynamic>>> previewRestore(String id) async {
    final conn = await _db.connection;
    final closure = await _repository.get(id, session: conn);
    if (closure == null) {
      throw const NotFoundException('Закрытие не найдено');
    }
    if ((closure['status'] as num).toInt() != 2) {
      throw const ConflictException('Сначала отмените закрытие');
    }
    final rows = await _repository.cancelledLessons(id, session: conn);
    final result = <Map<String, dynamic>>[];
    for (final row in rows) {
      result.add(await _restoreJson(row, conn));
    }
    return result;
  }

  /// Восстанавливает занятия закрытия: только те, у которых нет конфликтов.
  ///
  /// Занятие, прошедшее время, занятый тренер или помещение, истёкшая услуга
  /// и занятое оборудование попадают в `skipped` с причиной; остальные
  /// занятия возвращаются в расписание.
  Future<Map<String, dynamic>> restore(
    String id, {
    List<String>? lessonIds,
    String? comment,
    required AuditContext audit,
  }) async {
    final conn = await _db.connection;
    final closure = await _repository.get(id, session: conn);
    if (closure == null) {
      throw const NotFoundException('Закрытие не найдено');
    }
    if ((closure['status'] as num).toInt() != 2) {
      throw const ConflictException('Сначала отмените закрытие');
    }
    final candidates = await _repository.cancelledLessons(id, session: conn);
    final selected = lessonIds == null || lessonIds.isEmpty
        ? candidates
        : [
            for (final row in candidates)
              if (lessonIds.contains(row['id'].toString())) row,
          ];
    final restored = <Map<String, dynamic>>[];
    final skipped = <Map<String, dynamic>>[];

    await _db.runTx((session) async {
      for (final row in selected) {
        final lessonId = row['id'].toString();
        await _slotService.lockLessonResources(lessonId, session: session);
        final conflicts = await _slotService.restoreConflicts(
          lessonId,
          session: session,
        );
        if (conflicts.isNotEmpty) {
          skipped.add({
            ..._affectedJson(row),
            'client_name': _clientName(row),
            'group_name': row['group_name'],
            'conflicts': [
              for (final conflict in conflicts) _conflictMessage(conflict),
            ],
          });
          continue;
        }
        try {
          await _slotService.restoreCancelledLesson(
            lessonId,
            session: session,
            audit: audit,
            comment: comment,
          );
          restored.add({
            ..._affectedJson(row),
            'client_name': _clientName(row),
            'group_name': row['group_name'],
          });
        } on ConflictException catch (error) {
          skipped.add({
            ..._affectedJson(row),
            'client_name': _clientName(row),
            'group_name': row['group_name'],
            'conflicts': [error.message],
          });
        }
      }
    });

    final updated = await _repository.get(id);
    return {
      'closure': _closureJson(updated!),
      'restored': restored,
      'skipped': skipped,
    };
  }

  Future<Map<String, dynamic>> _restoreJson(
    Map<String, dynamic> row,
    Session session,
  ) async {
    final conflicts = await _slotService.restoreConflicts(
      row['id'].toString(),
      session: session,
    );
    final messages = [
      for (final conflict in conflicts) _conflictMessage(conflict),
    ];
    return {
      ..._affectedJson(row),
      'client_name': _clientName(row),
      'group_name': row['group_name'],
      'can_restore': messages.isEmpty,
      'conflicts': messages,
    };
  }

  static String? _clientName(Map<String, dynamic> row) {
    final lastName = row['client_last_name']?.toString() ?? '';
    final firstName = row['client_first_name']?.toString() ?? '';
    final name = '$lastName $firstName'.trim();
    return name.isEmpty ? null : name;
  }

  /// Понятный текст конфликта для диалога восстановления.
  static String _conflictMessage(Map<String, dynamic> conflict) {
    final message = conflict['message']?.toString();
    if (message != null && message.isNotEmpty) return message;
    final kind = conflict['kind']?.toString();
    final reason = conflict['reason']?.toString();
    return switch (kind) {
      'trainer' => 'Тренер занят в это время',
      'instructor' => 'Инструктор занят в это время',
      'client' => 'У клиента уже есть занятие в это время',
      'room' ||
      'room_limit' ||
      'room_capacity' ||
      'zone' ||
      'zone_capacity' => 'Помещение занято в это время',
      'closure' => conflict['name']?.toString() ?? 'Центр закрыт',
      'room_closure' =>
        '${conflict['name'] ?? 'Помещение'} закрыто в это время',
      'center' =>
        reason == 'day_off'
            ? 'Центр не работает в этот день'
            : 'Занятие вне часов работы центра',
      'group' => 'Пересечение с групповым занятием',
      'slot' => 'Слот расписания архивирован',
      _ => 'Конфликт расписания',
    };
  }

  // ---------------------------------------------------------------------------
  // Проверки и JSON
  // ---------------------------------------------------------------------------

  void _validateInput(CenterClosureInput input) {
    if (!CenterClosureKind.all.contains(input.kind)) {
      throw const ValidationException('Неверный вид закрытия');
    }
    if (input.reason.trim().isEmpty) {
      throw const ValidationException('Укажите причину закрытия');
    }
    _validatePeriod(input.startsAt, input.endsAt);
    if (input.endsAt != null && !input.endsAt!.isAfter(DateTime.now())) {
      throw const ValidationException('Интервал закрытия уже прошёл');
    }
  }

  void _validatePeriod(DateTime startsAt, DateTime? endsAt) {
    if (endsAt != null && !endsAt.isAfter(startsAt)) {
      throw const ValidationException('Окончание должно быть позже начала');
    }
  }

  Map<String, dynamic> _closureJson(Map<String, dynamic> row) {
    final kind = (row['kind'] as num).toInt();
    final status = (row['status'] as num).toInt();
    return {
      'id': row['id'].toString(),
      'kind': kind,
      'kind_title': CenterClosureKind.title(kind),
      'title': row['title'],
      'reason': row['reason'],
      'starts_at': _iso(row['starts_at']),
      'ends_at': _iso(row['ends_at']),
      'open_ended': row['ends_at'] == null,
      'status': status,
      'status_title': status == 1 ? 'Действует' : 'Отменено',
      'is_active': status == 1,
      'created_at': _iso(row['created_at']),
      'created_by': row['created_by']?.toString(),
      'cancelled_at': _iso(row['cancelled_at']),
      'cancel_reason': row['cancel_reason'],
      'cancelled_lessons_count':
          (row['cancelled_lessons_count'] as num?)?.toInt() ?? 0,
      'restored_lessons_count':
          (row['restored_lessons_count'] as num?)?.toInt() ?? 0,
    };
  }

  Map<String, dynamic> _affectedJson(Map<String, dynamic> row) {
    final lastName = row['trainer_last_name']?.toString() ?? '';
    final firstName = row['trainer_first_name']?.toString() ?? '';
    return {
      'id': row['id'].toString(),
      'start_plan_at': _iso(row['start_plan_at']),
      'finish_plan_at': _iso(row['finish_plan_at']),
      'room_name': row['room_name'],
      'trainer_name': '$lastName $firstName'.trim(),
      'participants_count': (row['participants_count'] as num?)?.toInt() ?? 0,
    };
  }

  Map<String, dynamic> _lessonSnapshot(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> participants,
  ) {
    return {
      'id': row['id'].toString(),
      'training_slot_id': row['training_slot_id']?.toString(),
      'complete': (row['complete'] as num?)?.toInt() ?? 0,
      'cancel_reason': row['cancel_reason'],
      'cancelled_at': _iso(row['cancelled_at']),
      'closure_id': row['closure_id']?.toString(),
      'start_plan_at': _iso(row['start_plan_at']),
      'finish_plan_at': _iso(row['finish_plan_at']),
      'room_id': row['room_id']?.toString(),
      'trainer_id': row['trainer_id']?.toString(),
      'participants': [
        for (final participant in participants)
          participant['client_id'].toString(),
      ],
    };
  }

  static String? _iso(Object? value) {
    if (value is DateTime) return value.toUtc().toIso8601String();
    return value?.toString();
  }
}
