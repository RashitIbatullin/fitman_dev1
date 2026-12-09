import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_backend/modules/schedule/models/room_closure_input.dart';
import 'package:fitman_backend/modules/schedule/repositories/room_closure_repository.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_common/fitman_common.dart';

/// Бизнес-правила разовых закрытий помещений.
///
/// Закрытие — исключение на интервал, а не правка недельного графика
/// помещения. Если в интервал попадают будущие занятия этого помещения,
/// они отменяются в той же транзакции с причиной закрытия.
class RoomClosureService {
  RoomClosureService(
    this._repository,
    this._slotRepository,
    this._db, {
    AuditService auditService = const AuditService(),
    NotificationService? notifications,
  })  : _auditService = auditService,
        _notifications = notifications;

  final RoomClosureRepository _repository;
  final TrainingSlotRepository _slotRepository;
  final Database _db;
  final AuditService _auditService;
  final NotificationService? _notifications;

  Future<List<Map<String, dynamic>>> list() async {
    final conn = await _db.connection;
    final rows = await _repository.list(session: conn);
    return [for (final row in rows) _closureJson(row)];
  }

  Future<List<Map<String, dynamic>>> preview(
    String roomId,
    DateTime startsAt,
    DateTime? endsAt,
  ) async {
    _validatePeriod(startsAt, endsAt);
    final conn = await _db.connection;
    final rows = await _repository.affectedLessons(
      roomId,
      startsAt,
      endsAt,
      session: conn,
    );
    return [for (final row in rows) _affectedJson(row)];
  }

  Future<RoomClosureResult> create(
    RoomClosureInput input,
    AuditContext audit,
  ) async {
    _validateInput(input);
    final conn = await _db.connection;
    if (!await _slotRepository.roomExists(input.roomId, session: conn)) {
      throw const ValidationException('Помещение не найдено');
    }
    final affected = await _repository.affectedLessons(
      input.roomId,
      input.startsAt,
      input.endsAt,
      session: conn,
    );

    final userId = audit.actorId ?? '';
    return _db.runTx((session) async {
      final closureId = await _repository.insert(
        input,
        userId,
        session: session,
      );
      final reason =
          'Помещение закрыто: ${input.title ?? RoomClosureKind.title(input.kind)}. '
          '${input.reason}';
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
          cancelReasonCode: LessonCancelReasons.roomClosure,
          userId: userId,
          roomClosureId: closureId,
          session: session,
        );
        await _slotRepository.releaseUsages(lessonId, session: session);
        await _slotRepository.releaseBookings(lessonId, session: session);
        await _slotRepository.insertEvent(
          lessonId: lessonId,
          eventType: 'cancel',
          oldStartAt: row['start_plan_at'] as DateTime?,
          oldRoomId: input.roomId,
          reason: reason,
          reasonCode: LessonCancelReasons.roomClosure,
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
            title: 'Занятие отменено: помещение закрыто',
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
        tableName: 'room_closures',
        rowPk: closureId,
        action: 'INSERT',
        context: audit,
        newValues: json,
      );
      return RoomClosureResult(closure: json, cancelledLessons: cancelled);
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
        tableName: 'room_closures',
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
  // Проверки и JSON
  // ---------------------------------------------------------------------------

  void _validateInput(RoomClosureInput input) {
    if (!RoomClosureKind.all.contains(input.kind)) {
      throw const ValidationException('Неверный вид закрытия помещения');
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
      'room_id': row['room_id'].toString(),
      'room_name': row['room_name'],
      'kind': kind,
      'kind_title': RoomClosureKind.title(kind),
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
      'room_closure_id': row['room_closure_id']?.toString(),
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
