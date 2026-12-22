import 'package:fitman_backend/audit/audit_context.dart';
import 'dart:convert';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_backend/modules/schedule/models/schedule_inputs.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Бизнес-правила расписания: слоты, серия занятий, отмена и перенос.
///
/// Сервис владеет транзакцией: изменение и аудит коммитятся вместе.
/// Проверка конфликтов выполняется до вставки; внутри транзакции повторно
/// проверяются только оборудование и услуги, чтобы не занять чужой ресурс.
class TrainingSlotService {
  TrainingSlotService(
    this._repository,
    this._db, {
    AuditService auditService = const AuditService(),
    NotificationService? notifications,
  }) : _auditService = auditService,
       _notifications = notifications;

  final TrainingSlotRepository _repository;
  final Database _db;
  final AuditService _auditService;
  final NotificationService? _notifications;

  // ---------------------------------------------------------------------------
  // Слоты
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> list({
    bool includeArchived = false,
  }) async {
    final conn = await _db.connection;
    final rows = await _repository.listSlots(
      includeArchived: includeArchived,
      session: conn,
    );
    final slots = <Map<String, dynamic>>[];
    for (final row in rows) {
      final id = row['id'].toString();
      var schedule = await _repository.loadSchedule(id, session: conn);
      if (schedule.isEmpty) {
        schedule = await _repository.slotLessonSchedule(id, session: conn);
      }
      final usage = await _repository.slotUsage(id, session: conn);
      final clients = await _repository.slotClients(id, session: conn);
      slots.add(_slotJson(row, schedule, usage: usage, clients: clients));
    }
    return slots;
  }

  Future<Map<String, dynamic>> getSlot(
    String id, {
    bool includeArchived = false,
  }) async {
    final conn = await _db.connection;
    final row = await _repository.getSlot(
      id,
      includeArchived: includeArchived,
      session: conn,
    );
    if (row == null) {
      throw const NotFoundException('Слот не найден');
    }
    var schedule = await _repository.loadSchedule(id, session: conn);
    if (schedule.isEmpty) {
      schedule = await _repository.slotLessonSchedule(id, session: conn);
    }
    final usage = await _repository.slotUsage(id, session: conn);
    final clients = await _repository.slotClients(id, session: conn);
    return _slotJson(row, schedule, usage: usage, clients: clients);
  }

  Future<List<Map<String, dynamic>>> rooms() async {
    final rows = await _repository.listRooms();
    return [
      for (final row in rows) {'id': row['id'].toString(), 'name': row['name']},
    ];
  }

  Future<List<Map<String, dynamic>>> equipmentTypes() async {
    final rows = await _repository.listEquipmentTypes();
    return [
      for (final row in rows) {'id': row['id'].toString(), 'name': row['name']},
    ];
  }

  Future<Map<String, dynamic>> create(
    TrainingSlotInput input,
    AuditContext audit,
  ) async {
    await _validateSlot(input);

    return _db.runTx((session) async {
      final id = await _repository.insertSlot(
        input,
        audit.actorId ?? '',
        session: session,
      );
      await _repository.replaceSchedule(id, input.schedule, session: session);
      if (input.format == 3 && input.groupId != null) {
        await _repository.attachGroupRule(
          id,
          input.groupId!,
          input.schedule,
          input.durationMinutes,
          audit.actorId ?? '',
          session: session,
        );
      }
      final row = await _repository.getSlot(id, session: session);
      final schedule = await _repository.loadSchedule(id, session: session);
      final json = _slotJson(row!, schedule);

      await _auditService.record(
        session: session,
        tableName: 'training_slots',
        rowPk: id,
        action: 'INSERT',
        context: audit,
        newValues: json,
      );
      return json;
    });
  }

  Future<Map<String, dynamic>> update(
    String id,
    TrainingSlotInput input,
    AuditContext audit,
  ) async {
    final conn = await _db.connection;
    final oldRow = await _repository.getSlot(id, session: conn);
    if (oldRow == null) {
      throw const NotFoundException('Слот не найден');
    }
    await _validateSlot(input);

    final oldFormat = (oldRow['format'] as num).toInt();
    final usage = await _repository.slotUsage(id, session: conn);
    if (usage.future > 0) {
      if (input.format != oldFormat) {
        throw const ConflictException(
          'По слоту уже есть будущие занятия — формат менять нельзя',
        );
      }
      if (input.capacityMax < usage.maxParticipants) {
        throw ConflictException(
          'В будущих занятиях уже $usage.maxParticipants участников — '
          'вместимость нельзя уменьшить',
        );
      }
    }

    final oldTrainerId = oldRow['trainer_id']?.toString();
    final oldInstructorId = oldRow['instructor_id']?.toString();
    final staffChanged =
        input.trainerId != oldTrainerId ||
        (input.instructorId ?? '') != (oldInstructorId ?? '');
    final futureLessons = staffChanged && usage.future > 0
        ? await _repository.futureLessons(id, session: conn)
        : const <Map<String, dynamic>>[];
    if (staffChanged) {
      final slotForCheck = {
        ...oldRow,
        'trainer_id': input.trainerId,
        'instructor_id': input.instructorId,
      };
      for (final lesson in futureLessons) {
        final participants = await _repository.lessonParticipants(
          lesson['id'].toString(),
          session: conn,
        );
        final conflicts = await _repository.findConflicts(
          conn,
          slot: slotForCheck,
          start: lesson['start_plan_at'] as DateTime,
          end: lesson['finish_plan_at'] as DateTime,
          clientIds: [
            for (final participant in participants)
              participant['client_id'].toString(),
          ],
          excludeLessonId: lesson['id'].toString(),
        );
        final staffConflict = conflicts.any(
          (conflict) =>
              conflict['kind'] == 'trainer' || conflict['kind'] == 'instructor',
        );
        if (staffConflict) {
          throw const ConflictException(
            'Новый тренер или инструктор занят в одной из будущих дат',
          );
        }
      }
    }

    final oldSchedule = await _repository.loadSchedule(id, session: conn);
    final oldJson = _slotJson(oldRow, oldSchedule);

    return _db.runTx((session) async {
      await _repository.updateSlot(
        id,
        input,
        audit.actorId ?? '',
        session: session,
      );
      await _repository.replaceSchedule(id, input.schedule, session: session);
      if (staffChanged && usage.future > 0) {
        await _repository.updateFutureLessonsStaff(
          id,
          trainerId: input.trainerId,
          instructorId: input.instructorId,
          userId: audit.actorId ?? '',
          session: session,
        );
      }
      final row = await _repository.getSlot(id, session: session);
      final schedule = await _repository.loadSchedule(id, session: session);
      final json = _slotJson(row!, schedule);

      await _auditService.record(
        session: session,
        tableName: 'training_slots',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: oldJson,
        newValues: json,
      );
      return json;
    });
  }

  Future<Map<String, dynamic>> publish(String id, AuditContext audit) async {
    final conn = await _db.connection;
    final oldRow = await _repository.getSlot(id, session: conn);
    if (oldRow == null) {
      throw const NotFoundException('Слот не найден');
    }
    final oldSchedule = await _repository.loadSchedule(id, session: conn);
    final oldJson = _slotJson(oldRow, oldSchedule);
    if ((oldRow['status'] as num?)?.toInt() ==
        TrainingSlotStatus.published.value) {
      return oldJson;
    }

    return _db.runTx((session) async {
      await _repository.setSlotStatus(
        id,
        TrainingSlotStatus.published.value,
        session: session,
      );
      await _repository.publishFutureLessons(id, session: session);
      final publishedLessons = await _repository.futureLessons(
        id,
        session: session,
      );
      for (final lesson in publishedLessons) {
        final lessonRow = await _repository.getLesson(
          lesson['id'].toString(),
          session: session,
        );
        if (lessonRow == null) continue;
        final participants = await _repository.lessonParticipants(
          lesson['id'].toString(),
          session: session,
        );
        await _notifications?.notifyLesson(
          session,
          lesson: lessonRow,
          participants: participants,
          type: NotificationType.lessonScheduled,
          title: 'Занятие назначено',
          body: 'Занятие опубликовано в расписании.',
          excludeUserId: audit.actorId,
        );
      }
      final row = await _repository.getSlot(id, session: session);
      final schedule = await _repository.loadSchedule(id, session: session);
      final json = _slotJson(row!, schedule);
      await _auditService.record(
        session: session,
        tableName: 'training_slots',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: oldJson,
        newValues: json,
        reason: 'Слот опубликован',
      );
      return json;
    });
  }

  Future<Map<String, dynamic>> unpublish(String id, AuditContext audit) async {
    final conn = await _db.connection;
    final oldRow = await _repository.getSlot(id, session: conn);
    if (oldRow == null) {
      throw const NotFoundException('Слот не найден');
    }
    final futurePublished = await _repository.countFuturePublishedLessons(
      id,
      session: conn,
    );
    if (futurePublished > 0) {
      throw ConflictException(
        'В слоте есть опубликованные будущие занятия ($futurePublished). '
        'Сначала отмените или перенесите их',
      );
    }
    final oldSchedule = await _repository.loadSchedule(id, session: conn);
    final oldJson = _slotJson(oldRow, oldSchedule);

    return _db.runTx((session) async {
      await _repository.setSlotStatus(
        id,
        TrainingSlotStatus.draft.value,
        session: session,
      );
      final row = await _repository.getSlot(id, session: session);
      final schedule = await _repository.loadSchedule(id, session: session);
      final json = _slotJson(row!, schedule);
      await _auditService.record(
        session: session,
        tableName: 'training_slots',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: oldJson,
        newValues: json,
        reason: 'Слот снят с публикации',
      );
      return json;
    });
  }

  Future<Map<String, dynamic>> archive(
    String id,
    String? reason,
    AuditContext audit,
  ) async {
    final conn = await _db.connection;
    final oldRow = await _repository.getSlot(id, session: conn);
    if (oldRow == null) {
      throw const NotFoundException('Слот не найден');
    }
    final usage = await _repository.slotUsage(id, session: conn);
    if (usage.future > 0) {
      throw ConflictException(
        'У слота есть будущие занятия (${usage.future}) — сначала отмените их',
      );
    }
    final oldSchedule = await _repository.loadSchedule(id, session: conn);
    final oldJson = _slotJson(oldRow, oldSchedule);

    return _db.runTx((session) async {
      await _repository.archiveSlot(
        id,
        reason,
        audit.actorId ?? '',
        session: session,
      );
      final newRow = await _repository.getSlot(
        id,
        includeArchived: true,
        session: session,
      );
      final json = _slotJson(newRow!, const []);
      await _auditService.record(
        session: session,
        tableName: 'training_slots',
        rowPk: id,
        action: 'ARCHIVE',
        context: audit,
        oldValues: oldJson,
        newValues: json,
        reason: reason,
      );
      return json;
    });
  }

  Future<Map<String, dynamic>> restore(String id, AuditContext audit) async {
    final conn = await _db.connection;
    final oldRow = await _repository.getSlot(
      id,
      includeArchived: true,
      session: conn,
    );
    if (oldRow == null) {
      throw const NotFoundException('Слот не найден');
    }
    final oldJson = _slotJson(oldRow, const []);

    return _db.runTx((session) async {
      await _repository.restoreSlot(id, audit.actorId ?? '', session: session);
      final newRow = await _repository.getSlot(id, session: session);
      final schedule = await _repository.loadSchedule(id, session: session);
      final json = _slotJson(newRow!, schedule);
      await _auditService.record(
        session: session,
        tableName: 'training_slots',
        rowPk: id,
        action: 'RESTORE',
        context: audit,
        oldValues: oldJson,
        newValues: json,
      );
      return json;
    });
  }

  // ---------------------------------------------------------------------------
  // Занятия
  // ---------------------------------------------------------------------------

  Future<List<Map<String, dynamic>>> reschedules({
    DateTime? from,
    DateTime? to,
    String? changedBy,
  }) {
    return _repository.listReschedules(
      from: from,
      to: to,
      changedBy: changedBy,
    );
  }

  Future<List<Map<String, dynamic>>> lessons(
    String slotId, {
    DateTime? from,
    DateTime? to,
  }) async {
    final conn = await _db.connection;
    final slot = await _repository.getSlot(slotId, session: conn);
    if (slot == null) {
      throw const NotFoundException('Слот не найден');
    }
    final rows = await _repository.slotLessons(
      slotId,
      from: from,
      to: to,
      session: conn,
    );
    final result = <Map<String, dynamic>>[];
    for (final row in rows) {
      final participants = await _repository.lessonParticipants(
        row['id'].toString(),
        session: conn,
      );
      result.add(_lessonJson(row, participants));
    }
    return result;
  }

  Future<Map<String, dynamic>> lesson(String lessonId) async {
    final conn = await _db.connection;
    final row = await _repository.getLesson(lessonId, session: conn);
    if (row == null) {
      throw const NotFoundException('Занятие не найдено');
    }
    final participants = await _repository.lessonParticipants(
      lessonId,
      session: conn,
    );
    final events = await _repository.lessonEvents(lessonId, session: conn);
    final json = _lessonJson(row, participants);
    json['events'] = [
      for (final event in events)
        {
          'id': event['id'].toString(),
          'event_type': event['event_type'],
          'old_start_at': _iso(event['old_start_at']),
          'new_start_at': _iso(event['new_start_at']),
          'reason': event['reason'],
          'reason_code': event['reason_code'],
          'reason_title': event['event_type'] == 'cancel'
              ? LessonCancelReasons.label(event['reason_code']?.toString())
              : LessonRescheduleReasons.label(event['reason_code']?.toString()),
          'changed_by': event['changed_by']?.toString(),
          'changed_at': _iso(event['changed_at']),
        },
    ];
    return json;
  }

  Future<LessonSeriesResult> createLessons(
    String slotId, {
    required List<DateTime> dates,
    required List<SlotParticipantInput> participants,
    int? durationMinutes,
    List<SlotScheduleInput>? schedule,
    required AuditContext audit,
  }) async {
    if (dates.isEmpty) {
      throw const ValidationException('Передайте список дат занятий');
    }
    final conn = await _db.connection;
    final slot = await _repository.getSlot(slotId, session: conn);
    if (slot == null) {
      throw const NotFoundException('Слот не найден');
    }
    if (slot['is_active'] == false) {
      throw const ConflictException('Слот отключён');
    }
    final format = (slot['format'] as num).toInt();
    final capacityMin = (slot['capacity_min'] as num).toInt();
    final capacityMax = (slot['capacity_max'] as num).toInt();

    final effectiveParticipants = participants.isNotEmpty
        ? participants
        : await _groupParticipants(slot['group_id']?.toString(), session: conn);

    if (effectiveParticipants.isEmpty) {
      throw const ValidationException('Укажите хотя бы одного участника');
    }
    if (effectiveParticipants.length > capacityMax) {
      throw ValidationException(
        'Участников больше вместимости слота ($capacityMax)',
      );
    }
    if (format != 1 && effectiveParticipants.length < capacityMin) {
      throw ValidationException(
        'Минимум участников для этого формата — $capacityMin',
      );
    }

    final duration =
        durationMinutes ?? (slot['duration_minutes'] as num).toInt();
    if (duration < 5 || duration > 480) {
      throw const ValidationException(
        'Длительность должна быть от 5 до 480 минут',
      );
    }
    _ensureNoInternalOverlap(dates, Duration(minutes: duration));

    final warnings = <Map<String, dynamic>>[];
    final clientIds = [for (final p in effectiveParticipants) p.clientId];
    warnings.addAll(
      await _serviceWarnings(conn, effectiveParticipants, dates.first),
    );

    final userId = audit.actorId ?? '';
    final slotPublished =
        (slot['status'] as num?)?.toInt() == TrainingSlotStatus.published.value;
    final programMode = (slot['program_mode'] as num?)?.toInt() ?? 1;
    final subgroupCount = (slot['subgroup_count'] as num?)?.toInt() ?? 1;
    final commonPlanId = programMode == 2
        ? (slot['plan_id']?.toString() ??
              (effectiveParticipants.isNotEmpty
                  ? effectiveParticipants.first.planId
                  : null))
        : null;
    final participantsForLesson = [
      for (var index = 0; index < effectiveParticipants.length; index++)
        SlotParticipantInput(
          clientId: effectiveParticipants[index].clientId,
          planId: commonPlanId ?? effectiveParticipants[index].planId,
          serviceId: effectiveParticipants[index].serviceId,
          subgroup: subgroupCount > 1 ? (index % subgroupCount) + 1 : null,
        ),
    ];

    // Проверка конфликтов и вставка — в одной транзакции под advisory-замками
    // ресурсов: иначе два одновременных запроса могут занять одно и то же
    // время тренера, зала или клиента.
    return _db.runTx((session) async {
      await _repository.lockScheduleResources(
        session,
        keys: _scheduleResourceKeys(slot: slot, clientIds: clientIds),
      );

      final conflicts = <Map<String, dynamic>>[];
      final existingLessons = <Map<String, dynamic>>[];
      final datesToCreate = <DateTime>[];

      for (final start in dates) {
        final existing = await _repository.activeLessonAt(
          slotId,
          start,
          session: session,
        );
        if (existing != null) {
          final existingParticipants = await _repository.lessonParticipants(
            existing['id'].toString(),
            session: session,
          );
          if (_sameClients(existingParticipants, clientIds)) {
            // Повторный запрос с теми же участниками идемпотентен: возвращаем
            // уже созданное занятие, дубль не пишем.
            existingLessons.add(_lessonJson(existing, existingParticipants));
          } else {
            conflicts.add(
              _conflict(
                kind: 'duplicate',
                reason: 'already_exists',
                at: start,
                message: 'На это время уже создано другое занятие',
              ),
            );
          }
          continue;
        }
        final end = start.add(Duration(minutes: duration));
        conflicts.addAll(
          await _repository.findConflicts(
            session,
            slot: slot,
            start: start,
            end: end,
            clientIds: clientIds,
          ),
        );
        conflicts.addAll(
          await _serviceConflicts(
            session,
            participants: effectiveParticipants,
            at: start,
          ),
        );
        conflicts.addAll(
          await _equipmentConflicts(
            session,
            slot: slot,
            start: start,
            end: end,
          ),
        );
        datesToCreate.add(start);
      }

      if (conflicts.isNotEmpty) {
        return LessonSeriesResult(
          lessons: const [],
          conflicts: conflicts,
          warnings: warnings,
        );
      }

      final created = <Map<String, dynamic>>[];
      for (final start in datesToCreate) {
        final end = start.add(Duration(minutes: duration));
        final firstPlan =
            commonPlanId ??
            (participantsForLesson.isNotEmpty
                ? participantsForLesson.first.planId
                : null);
        final legacyClient = format == 3
            ? null
            : participantsForLesson.first.clientId;

        final lessonId = await _repository.insertLesson({
          'slotId': slotId,
          'planId': firstPlan,
          'clientId': legacyClient,
          'instructorId': slot['instructor_id']?.toString(),
          'trainerId': slot['trainer_id']?.toString(),
          'startAt': start,
          'finishAt': end,
          'format': format,
          'venueType': slot['venue_type'],
          'roomId': slot['room_id']?.toString(),
          'roomZoneId': slot['room_zone_id']?.toString(),
          'meetingPoint': slot['meeting_point'],
          'locationNote': slot['location_note'],
          'groupId': slot['group_id']?.toString(),
          'subgroupCount': subgroupCount > 1 ? subgroupCount : null,
          'publishedAt': slotPublished ? DateTime.now() : null,
          'createdBy': userId,
        }, session: session);

        for (final participant in participantsForLesson) {
          await _repository.insertParticipant(
            lessonId: lessonId,
            participant: participant,
            session: session,
          );
          if (participant.serviceId != null) {
            await _repository.insertUsage(
              purchaseId: participant.serviceId!,
              clientId: participant.clientId,
              lessonId: lessonId,
              createdBy: userId,
              session: session,
            );
          }
        }

        await _bookEquipment(
          session,
          slot: slot,
          lessonId: lessonId,
          start: start,
          end: end,
          userId: userId,
        );

        await _repository.insertEvent(
          lessonId: lessonId,
          eventType: 'created',
          newStartAt: start,
          newRoomId: slot['room_id']?.toString(),
          changedBy: userId,
          requestId: audit.requestId,
          session: session,
        );

        final row = await _repository.getLesson(lessonId, session: session);
        final participantsRows = await _repository.lessonParticipants(
          lessonId,
          session: session,
        );
        if (slotPublished) {
          await _notifications?.notifyLesson(
            session,
            lesson: row!,
            participants: participantsRows,
            type: NotificationType.lessonScheduled,
            title: 'Занятие назначено',
            body: 'Занятие опубликовано в расписании.',
            extraUserIds: _authorRecipients(audit),
          );
        }
        final json = _lessonJson(row!, participantsRows);
        await _auditService.record(
          session: session,
          tableName: 'lessons',
          rowPk: lessonId,
          action: 'INSERT',
          context: audit,
          newValues: json,
        );
        created.add(json);
      }
      if (schedule != null && schedule.isNotEmpty) {
        await _repository.replaceSchedule(slotId, schedule, session: session);
      }
      final all = [...existingLessons, ...created]
        ..sort(
          (a, b) => (a['start_plan_at']?.toString() ?? '').compareTo(
            b['start_plan_at']?.toString() ?? '',
          ),
        );
      return LessonSeriesResult(
        lessons: all,
        conflicts: const [],
        warnings: warnings,
      );
    });
  }

  Future<Map<String, dynamic>> cancelLesson(
    String lessonId, {
    required String reasonCode,
    String? comment,
    required AuditContext audit,
  }) async {
    if (!LessonCancelReasons.codes.contains(reasonCode)) {
      throw const ValidationException('Выберите причину отмены');
    }
    if (LessonReasons.requiresComment(reasonCode) &&
        (comment == null || comment.trim().isEmpty)) {
      throw const ValidationException(
        'Для причины «Другое» укажите комментарий',
      );
    }
    final normalizedComment = _normalizedComment(comment);
    final reasonLabel = LessonCancelReasons.label(reasonCode);
    final auditReason = normalizedComment == null
        ? reasonLabel
        : '$reasonLabel: $normalizedComment';
    final conn = await _db.connection;
    final row = await _repository.getLesson(lessonId, session: conn);
    if (row == null) {
      throw const NotFoundException('Занятие не найдено');
    }
    final complete = (row['complete'] as num?)?.toInt() ?? 0;
    if (complete == 2) {
      throw const ConflictException('Занятие уже отменено');
    }
    if (complete == 1) {
      throw const ConflictException('Завершённое занятие отменить нельзя');
    }

    final participants = await _repository.lessonParticipants(
      lessonId,
      session: conn,
    );
    final oldJson = _lessonJson(row, participants);
    final userId = audit.actorId ?? '';

    // Черновик — не обязательство: удаляем занятие, а не помечаем отменённым.
    if (row['published_at'] == null) {
      return _db.runTx((session) async {
        await _repository.deleteReservedUsages(lessonId, session: session);
        await _repository.releaseBookings(lessonId, session: session);
        await _repository.deleteLesson(lessonId, session: session);
        await _auditService.record(
          session: session,
          tableName: 'lessons',
          rowPk: lessonId,
          action: 'DELETE',
          context: audit,
          oldValues: oldJson,
          reason: auditReason,
        );
        return {
          ...oldJson,
          'deleted': true,
          'status': 'deleted',
          'status_title': 'Удалено из черновика',
        };
      });
    }

    return _db.runTx((session) async {
      await _repository.cancelLessonRow(
        id: lessonId,
        reason: normalizedComment,
        cancelReasonCode: reasonCode,
        userId: userId,
        session: session,
      );
      await _repository.releaseUsages(lessonId, session: session);
      await _repository.releaseBookings(lessonId, session: session);
      await _repository.insertEvent(
        lessonId: lessonId,
        eventType: 'cancel',
        oldStartAt: row['start_plan_at'] as DateTime?,
        oldRoomId: row['room_id']?.toString(),
        reason: normalizedComment,
        reasonCode: reasonCode,
        changedBy: userId,
        requestId: audit.requestId,
        session: session,
      );

      if (row['published_at'] != null) {
        final details = _lessonDetails(
          row,
          participants,
          reasonLabel,
          normalizedComment,
        );
        await _notifications?.notifyLesson(
          session,
          lesson: row,
          participants: participants,
          type: NotificationType.lessonCancelled,
          title: 'Занятие отменено',
          body: 'Занятие отменено.\n$details',
          excludeUserId: userId,
        );
      }

      final updated = await _repository.getLesson(lessonId, session: session);
      final json = _lessonJson(updated!, participants);
      await _auditService.record(
        session: session,
        tableName: 'lessons',
        rowPk: lessonId,
        action: 'UPDATE',
        context: audit,
        oldValues: oldJson,
        newValues: json,
        reason: auditReason,
      );
      return json;
    });
  }

  /// Конфликты восстановления отменённого занятия.
  ///
  /// Проверяются те же ресурсы, что и при создании: тренер, инструктор,
  /// помещение и зоны, клиенты, услуги, меддопуск, оборудование, часы работы
  /// и действующие закрытия. Пустой список — занятие можно восстанавливать.
  Future<List<Map<String, dynamic>>> restoreConflicts(
    String lessonId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final lesson = await _repository.getLesson(lessonId, session: conn);
    if (lesson == null) {
      return [
        {
          'kind': 'lesson',
          'reason': 'not_found',
          'message': 'Занятие не найдено',
        },
      ];
    }
    if ((lesson['complete'] as num?)?.toInt() != 2 ||
        lesson['restored_at'] != null) {
      return [
        {
          'kind': 'lesson',
          'reason': 'not_cancelled',
          'message': 'Занятие не отменено или уже восстановлено',
        },
      ];
    }
    final start = lesson['start_plan_at'] as DateTime;
    if (!start.isAfter(DateTime.now())) {
      return [
        {
          'kind': 'lesson',
          'reason': 'past',
          'message': 'Занятие уже прошло — создайте новую серию',
        },
      ];
    }
    final end = lesson['finish_plan_at'] as DateTime;
    final participants = await _repository.lessonParticipants(
      lessonId,
      session: conn,
    );
    final slotId = lesson['training_slot_id']?.toString();
    final storedSlot = slotId == null
        ? null
        : await _repository.getSlot(
            slotId,
            includeArchived: true,
            session: conn,
          );
    final slot =
        storedSlot ??
        {
          'trainer_id': lesson['trainer_id'],
          'instructor_id': lesson['instructor_id'],
          'room_id': lesson['room_id'],
          'room_zone_id': lesson['room_zone_id'],
          'group_id': lesson['group_id'],
          'format': lesson['format'],
          'equipment_type_ids': const <String>[],
        };
    final clientIds = <String>[
      for (final participant in participants)
        participant['client_id'].toString(),
      if (participants.isEmpty && lesson['client_id'] != null)
        lesson['client_id'].toString(),
    ];
    final conflicts = await _repository.findConflicts(
      conn,
      slot: slot,
      start: start,
      end: end,
      clientIds: clientIds,
      excludeLessonId: lessonId,
    );
    conflicts.addAll(
      await _serviceConflicts(
        conn,
        participants: [
          for (final participant in participants)
            SlotParticipantInput(
              clientId: participant['client_id'].toString(),
              serviceId: participant['service_purchase_id']?.toString(),
            ),
        ],
        at: start,
      ),
    );
    conflicts.addAll(
      await _equipmentConflicts(conn, slot: slot, start: start, end: end),
    );
    if (storedSlot != null && storedSlot['archived_at'] != null) {
      conflicts.add({
        'kind': 'slot',
        'reason': 'archived',
        'message': 'Слот расписания архивирован',
      });
    }
    return conflicts;
  }

  /// Восстанавливает отменённое занятие внутри транзакции вызывающего.
  ///
  /// Сервис закрытий владеет транзакцией и аудитом закрытия; здесь только
  /// занятие, резерв услуги, бронь оборудования, событие и аудит занятия.
  Future<Map<String, dynamic>> restoreCancelledLesson(
    String lessonId, {
    required Session session,
    required AuditContext audit,
    String? comment,
  }) async {
    final lesson = await _repository.getLesson(lessonId, session: session);
    if (lesson == null) {
      throw const NotFoundException('Занятие не найдено');
    }
    if ((lesson['complete'] as num?)?.toInt() != 2 ||
        lesson['restored_at'] != null) {
      throw const ConflictException(
        'Занятие не отменено или уже восстановлено',
      );
    }
    final participants = await _repository.lessonParticipants(
      lessonId,
      session: session,
    );
    final start = lesson['start_plan_at'] as DateTime;
    final end = lesson['finish_plan_at'] as DateTime;
    final slotId = lesson['training_slot_id']?.toString();
    final slot = slotId == null
        ? null
        : await _repository.getSlot(
            slotId,
            includeArchived: true,
            session: session,
          );
    final userId = audit.actorId ?? '';
    final oldJson = _lessonJson(lesson, participants);

    // Сначала только чтение: если оборудования нет, отменяем восстановление
    // до любых изменений, чтобы не оставить частичную бронь.
    final equipmentPlan = slot == null
        ? const <Map<String, dynamic>>[]
        : await _equipmentPlan(session, slot: slot, start: start, end: end);
    if (equipmentPlan == null) {
      throw const ConflictException(
        'Оборудование занято, восстановление невозможно',
      );
    }
    for (final item in equipmentPlan) {
      await _repository.insertBooking(
        equipmentItemId: item['id'].toString(),
        lessonId: lessonId,
        start: item['start'] as DateTime,
        end: item['end'] as DateTime,
        userId: userId,
        session: session,
      );
    }

    await _repository.restoreLessonRow(
      id: lessonId,
      userId: userId,
      session: session,
    );
    await _repository.reactivateUsages(lessonId, session: session);
    final normalizedComment = _normalizedComment(comment);
    final eventReason = normalizedComment == null
        ? 'Закрытие снято'
        : 'Закрытие снято: $normalizedComment';
    await _repository.insertEvent(
      lessonId: lessonId,
      eventType: 'restore',
      newStartAt: start,
      newRoomId: lesson['room_id']?.toString(),
      reason: eventReason,
      changedBy: userId,
      requestId: audit.requestId,
      session: session,
    );

    if (lesson['published_at'] != null) {
      await _notifications?.notifyLesson(
        session,
        lesson: lesson,
        participants: participants,
        type: NotificationType.lessonScheduled,
        title: 'Занятие восстановлено',
        body: 'Занятие снова в расписании: закрытие снято.',
        excludeUserId: userId,
      );
    }

    final updated = await _repository.getLesson(lessonId, session: session);
    final newJson = _lessonJson(updated!, participants);
    await _auditService.record(
      session: session,
      tableName: 'lessons',
      rowPk: lessonId,
      action: 'UPDATE',
      context: audit,
      oldValues: oldJson,
      newValues: newJson,
      reason: eventReason,
    );
    return newJson;
  }

  Future<List<Map<String, dynamic>>?> _equipmentPlan(
    Session session, {
    required Map<String, dynamic> slot,
    required DateTime start,
    required DateTime end,
  }) async {
    final plan = <Map<String, dynamic>>[];
    for (final window in _equipmentWindows(slot, start: start, end: end)) {
      final item = await _repository.findFreeEquipmentItem(
        window.typeId,
        window.start,
        window.end,
        session: session,
      );
      if (item == null) return null;
      plan.add({...item, 'start': window.start, 'end': window.end});
    }
    return plan;
  }

  /// Помечает созданное занятие как перенесённое с [from].
  ///
  /// Используется, когда занятие группы создаётся сразу на новой дате
  /// после разрешения конфликта: фактического старого занятия нет, но
  /// в расписании нужна отметка о переносе.
  Future<void> markRescheduled(
    String lessonId, {
    required DateTime from,
    String? reason,
    required AuditContext audit,
  }) async {
    final conn = await _db.connection;
    final row = await _repository.getLesson(lessonId, session: conn);
    if (row == null) {
      throw const NotFoundException('Занятие не найдено');
    }
    await _repository.insertEvent(
      lessonId: lessonId,
      eventType: 'reschedule',
      oldStartAt: from,
      newStartAt: row['start_plan_at'] as DateTime?,
      reason: reason,
      changedBy: audit.actorId,
      requestId: audit.requestId,
    );
  }

  /// Переносит будущие занятия слота на актуальное недельное расписание.
  Future<({int moved, List<Map<String, dynamic>> conflicts})> applySchedule(
    String slotId, {
    required AuditContext audit,
  }) async {
    final conn = await _db.connection;
    final schedule = await _repository.loadSchedule(slotId, session: conn);
    if (schedule.isEmpty) {
      throw const ValidationException('Сначала задайте дни недели в слоте');
    }
    final slot = await _repository.getSlot(slotId, session: conn);
    if (slot == null) {
      throw const NotFoundException('Слот не найден');
    }
    final duration = (slot['duration_minutes'] as num?)?.toInt() ?? 60;
    final lessons = await _repository.futureLessons(slotId, session: conn);
    final windows =
        [
          for (final item in schedule)
            (
              day: (item['day_of_week'] as num).toInt(),
              minutes: _minutesOf(item['start_time']),
            ),
        ]..sort((a, b) {
          final day = a.day.compareTo(b.day);
          return day != 0 ? day : a.minutes.compareTo(b.minutes);
        });

    var moved = 0;
    final conflicts = <Map<String, dynamic>>[];
    final now = DateTime.now();
    for (final lesson in lessons) {
      final oldStart = (lesson['start_plan_at'] as DateTime).toLocal();
      DateTime? target;
      // Сохраняем дату занятия: меняем только время, а если день убрали
      // из расписания — ищем ближайший подходящий день после занятия.
      for (var offset = 0; offset <= 14 && target == null; offset++) {
        final day = DateTime(
          oldStart.year,
          oldStart.month,
          oldStart.day + offset,
        );
        for (final window in windows) {
          if (day.weekday != window.day) continue;
          final candidate = DateTime(
            day.year,
            day.month,
            day.day,
            window.minutes ~/ 60,
            window.minutes % 60,
          );
          if (candidate.isAfter(now)) {
            target = candidate;
            break;
          }
        }
      }
      if (target == null) continue;
      if (target.isAtSameMomentAs(oldStart)) {
        continue;
      }
      try {
        final result = await rescheduleLesson(
          lesson['id'].toString(),
          startAt: target,
          durationMinutes: duration,
          reasonCode: LessonRescheduleReasons.admin,
          comment: 'Применено новое расписание слота',
          audit: audit,
        );
        if (result.conflicts.isNotEmpty) {
          conflicts.add({
            'lesson_id': lesson['id'].toString(),
            'start_at': target.toIso8601String(),
            'conflicts': result.conflicts,
          });
          continue;
        }
        moved++;
      } on AppException catch (error) {
        conflicts.add({
          'lesson_id': lesson['id'].toString(),
          'start_at': target.toIso8601String(),
          'error': error.message,
        });
      }
    }
    return (moved: moved, conflicts: conflicts);
  }

  String _formatLabel(int format) => switch (format) {
    2 => 'Мини-группа',
    3 => 'Групповое',
    _ => 'Индивидуальное',
  };

  String _lessonDetails(
    Map<String, dynamic> lesson,
    List<Map<String, dynamic>> participants,
    String reasonLabel,
    String? comment,
  ) {
    final format = (lesson['format'] as num?)?.toInt() ?? 1;
    final names = [
      for (final participant in participants)
        [
          participant['last_name']?.toString() ?? '',
          participant['first_name']?.toString() ?? '',
        ].where((part) => part.isNotEmpty).join(' '),
    ].where((name) => name.isNotEmpty).toList();
    return [
      'Формат: ${_formatLabel(format)}',
      if (lesson['room_name'] != null) 'Помещение: ${lesson['room_name']}',
      if (format == 1 && names.isNotEmpty) 'Клиент: ${names.first}',
      if (format != 1 && lesson['group_name'] != null)
        'Группа: ${lesson['group_name']}',
      'Причина: $reasonLabel${comment == null ? '' : ' ($comment)'}',
    ].join('\n');
  }

  /// Автор занятия получает уведомление, если он тренер или менеджер.
  Iterable<String> _authorRecipients(AuditContext audit) {
    final roles = (audit.actorRole ?? '')
        .split(',')
        .map((role) => role.trim())
        .toSet();
    if (!roles.contains('trainer') && !roles.contains('manager')) {
      return const [];
    }
    final actorId = audit.actorId;
    if (actorId == null || actorId.isEmpty) return const [];
    return [actorId];
  }

  int _minutesOf(Object? value) {
    if (value is Time) return value.hour * 60 + value.minute;
    final text = value?.toString() ?? '';
    final timePart = text.contains(' ') ? text.split(' ').last : text;
    final parts = timePart.split(':');
    return (int.tryParse(parts[0]) ?? 0) * 60 +
        (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0);
  }

  /// Отменяет все незавершённые занятия слота.
  Future<int> cancelAllLessons(
    String slotId, {
    required String comment,
    required AuditContext audit,
  }) async {
    final normalized = comment.trim();
    if (normalized.isEmpty) {
      throw const ValidationException('Укажите комментарий к отмене занятий');
    }
    final conn = await _db.connection;
    final slot = await _repository.getSlot(slotId, session: conn);
    if (slot == null) {
      throw const NotFoundException('Слот не найден');
    }
    if ((slot['status'] as num?)?.toInt() != TrainingSlotStatus.draft.value) {
      throw const ConflictException(
        'Отменить все занятия можно только в черновике. '
        'Сначала снимите слот с публикации',
      );
    }
    final ids = await _repository.openLessonIds(slotId, session: conn);
    for (final id in ids) {
      await cancelLesson(
        id,
        reasonCode: LessonCancelReasons.admin,
        comment: 'Удаление занятий черновика: $normalized',
        audit: audit,
      );
    }
    return ids.length;
  }

  /// Отметки посещаемости без завершения занятия.
  Future<Map<String, dynamic>> markAttendance(
    String lessonId,
    Map<String, int> statuses, {
    required AuditContext audit,
  }) async {
    _validateAttendance(statuses);
    final conn = await _db.connection;
    final row = await _repository.getLesson(lessonId, session: conn);
    if (row == null) {
      throw const NotFoundException('Занятие не найдено');
    }
    final complete = (row['complete'] as num?)?.toInt() ?? 0;
    if (complete != 0) {
      throw const ConflictException(
        'Отмечать посещаемость можно только у запланированного занятия',
      );
    }
    final participants = await _repository.lessonParticipants(
      lessonId,
      session: conn,
    );
    final byId = {
      for (final participant in participants)
        participant['id'].toString(): participant,
    };
    for (final id in statuses.keys) {
      if (!byId.containsKey(id)) {
        throw const ValidationException('Участник не относится к занятию');
      }
    }
    return _db.runTx((session) async {
      for (final entry in statuses.entries) {
        final oldStatus = (byId[entry.key]!['status'] as num?)?.toInt() ?? 0;
        await _repository.updateParticipantStatus(
          lessonId: lessonId,
          participantId: entry.key,
          status: entry.value,
          session: session,
        );
        await _auditService.record(
          session: session,
          tableName: 'lesson_participants',
          rowPk: entry.key,
          action: 'UPDATE',
          context: audit,
          oldValues: {'status': oldStatus},
          newValues: {'status': entry.value},
        );
      }
      final updated = await _repository.getLesson(lessonId, session: session);
      final updatedParticipants = await _repository.lessonParticipants(
        lessonId,
        session: session,
      );
      return _lessonJson(updated!, updatedParticipants);
    });
  }

  /// Завершает занятие: фиксирует посещаемость, списывает услуги пришедшим
  /// и освобождает резервы отсутствовавшим.
  Future<Map<String, dynamic>> completeLesson(
    String lessonId, {
    Map<String, int>? attendance,
    String? note,
    required AuditContext audit,
  }) async {
    if (attendance != null) _validateAttendance(attendance);
    final conn = await _db.connection;
    final row = await _repository.getLesson(lessonId, session: conn);
    if (row == null) {
      throw const NotFoundException('Занятие не найдено');
    }
    final complete = (row['complete'] as num?)?.toInt() ?? 0;
    if (complete == 2) {
      throw const ConflictException('Отменённое занятие нельзя завершить');
    }
    if (complete == 1) {
      throw const ConflictException('Занятие уже завершено');
    }

    final participants = await _repository.lessonParticipants(
      lessonId,
      session: conn,
    );
    if (participants.isEmpty) {
      throw const ValidationException('В занятии нет участников');
    }
    final byId = {
      for (final participant in participants)
        participant['id'].toString(): participant,
    };
    if (attendance != null) {
      for (final id in attendance.keys) {
        if (!byId.containsKey(id)) {
          throw const ValidationException('Участник не относится к занятию');
        }
      }
    }
    final finalStatus = {
      for (final participant in participants)
        participant['id'].toString():
            attendance?[participant['id'].toString()] ??
            (participant['status'] as num?)?.toInt() ??
            0,
    };
    if (finalStatus.values.any((status) => status == 0)) {
      throw const ValidationException('Отметьте посещаемость всех участников');
    }

    final oldJson = _lessonJson(row, participants);
    final userId = audit.actorId ?? '';
    return _db.runTx((session) async {
      if (attendance != null) {
        for (final entry in attendance.entries) {
          await _repository.updateParticipantStatus(
            lessonId: lessonId,
            participantId: entry.key,
            status: entry.value,
            session: session,
          );
        }
      }
      final updated = await _repository.completeLessonRow(
        lessonId: lessonId,
        userId: userId,
        note: note,
        session: session,
      );
      if (updated == null) {
        throw const ConflictException('Занятие уже завершено');
      }
      for (final entry in finalStatus.entries) {
        final participant = byId[entry.key]!;
        final clientId = participant['client_id'].toString();
        if (entry.value == 1 || entry.value == 4) {
          await _repository.writeOffUsage(
            lessonId: lessonId,
            clientId: clientId,
            userId: userId,
            session: session,
          );
        } else {
          await _repository.releaseUsageForClient(
            lessonId: lessonId,
            clientId: clientId,
            session: session,
          );
        }
      }
      await _repository.completeBookings(lessonId, session: session);
      await _repository.insertEvent(
        lessonId: lessonId,
        eventType: 'complete',
        newStartAt: updated['start_plan_at'] as DateTime?,
        newRoomId: updated['room_id']?.toString(),
        reason: note,
        changedBy: userId,
        requestId: audit.requestId,
        session: session,
      );

      final finalRow = await _repository.getLesson(lessonId, session: session);
      final finalParticipants = await _repository.lessonParticipants(
        lessonId,
        session: session,
      );
      final newJson = _lessonJson(finalRow!, finalParticipants);
      await _auditService.record(
        session: session,
        tableName: 'lessons',
        rowPk: lessonId,
        action: 'UPDATE',
        context: audit,
        oldValues: oldJson,
        newValues: newJson,
      );
      return newJson;
    });
  }

  static void _validateAttendance(Map<String, int> statuses) {
    if (statuses.isEmpty) {
      throw const ValidationException('Передайте посещаемость участников');
    }
    if (statuses.values.any((status) => ![1, 2, 3, 4].contains(status))) {
      throw const ValidationException('Недопустимый статус посещаемости');
    }
  }

  /// Перенос занятия. Возвращает занятие и список конфликтов, если новое
  /// время занято.
  Future<({Map<String, dynamic> lesson, List<Map<String, dynamic>> conflicts})>
  rescheduleLesson(
    String lessonId, {
    required DateTime startAt,
    int? durationMinutes,
    String? roomId,
    String reasonCode = LessonRescheduleReasons.admin,
    String? comment,
    required AuditContext audit,
  }) async {
    if (!LessonRescheduleReasons.codes.contains(reasonCode)) {
      throw const ValidationException('Выберите причину переноса');
    }
    if (LessonReasons.requiresComment(reasonCode) &&
        (comment == null || comment.trim().isEmpty)) {
      throw const ValidationException(
        'Для причины «Другое» укажите комментарий',
      );
    }
    final normalizedComment = _normalizedComment(comment);
    final reasonLabel = LessonRescheduleReasons.label(reasonCode);
    final auditReason = normalizedComment == null
        ? reasonLabel
        : '$reasonLabel: $normalizedComment';
    final conn = await _db.connection;
    final row = await _repository.getLesson(lessonId, session: conn);
    if (row == null) {
      throw const NotFoundException('Занятие не найдено');
    }
    final complete = (row['complete'] as num?)?.toInt() ?? 0;
    if (complete == 2) {
      throw const ConflictException('Отменённое занятие нельзя перенести');
    }
    if (complete == 1) {
      throw const ConflictException('Завершённое занятие нельзя перенести');
    }
    final slotId = row['training_slot_id']?.toString();
    if (slotId == null) {
      throw const ValidationException('Занятие не привязано к слоту');
    }
    final slot = await _repository.getSlot(slotId, session: conn);
    if (slot == null) {
      throw const NotFoundException('Слот не найден');
    }

    final duration =
        durationMinutes ??
        _durationBetween(
          row['start_plan_at'] as DateTime,
          row['finish_plan_at'] as DateTime,
        );
    if (duration < 5 || duration > 480) {
      throw const ValidationException(
        'Длительность должна быть от 5 до 480 минут',
      );
    }
    final end = startAt.add(Duration(minutes: duration));
    final participants = await _repository.lessonParticipants(
      lessonId,
      session: conn,
    );
    final clientIds = [
      for (final participant in participants)
        participant['client_id'].toString(),
    ];
    final newRoomId = roomId ?? row['room_id']?.toString();
    final newZoneId = newRoomId == row['room_id']?.toString()
        ? row['room_zone_id']?.toString()
        : null;

    final oldJson = _lessonJson(row, participants);
    final userId = audit.actorId ?? '';

    // Конфликты проверяются в транзакции под замками ресурсов: без этого
    // параллельный перенос или создание мог занять то же время между
    // проверкой и обновлением.
    final result = await _db
        .runTx<
          ({Map<String, dynamic> lesson, List<Map<String, dynamic>> conflicts})
        >((session) async {
          await _repository.lockScheduleResources(
            session,
            keys: _scheduleResourceKeys(
              slot: slot,
              clientIds: clientIds,
              lessonId: lessonId,
              roomId: newRoomId,
            ),
          );
          final conflicts = <Map<String, dynamic>>[
            ...await _repository.findConflicts(
              session,
              slot: {...slot, 'room_id': newRoomId, 'room_zone_id': newZoneId},
              start: startAt,
              end: end,
              clientIds: clientIds,
              excludeLessonId: lessonId,
            ),
            ...await _equipmentMoveConflicts(
              session,
              lessonId: lessonId,
              oldStart: row['start_plan_at'] as DateTime,
              oldEnd: row['finish_plan_at'] as DateTime,
              start: startAt,
              end: end,
            ),
          ];
          if (conflicts.isNotEmpty) {
            return (lesson: const <String, dynamic>{}, conflicts: conflicts);
          }

          await _repository.updateLessonTimes(
            id: lessonId,
            startAt: startAt,
            finishAt: end,
            roomId: newRoomId,
            roomZoneId: newZoneId,
            userId: userId,
            session: session,
          );
          await _repository.rescheduleBookings(
            lessonId: lessonId,
            oldStart: row['start_plan_at'] as DateTime,
            oldEnd: row['finish_plan_at'] as DateTime,
            start: startAt,
            end: end,
            session: session,
          );
          final roomChanged = row['room_id']?.toString() != newRoomId;
          await _repository.insertEvent(
            lessonId: lessonId,
            eventType: roomChanged ? 'room_change' : 'reschedule',
            oldStartAt: row['start_plan_at'] as DateTime?,
            newStartAt: startAt,
            oldRoomId: row['room_id']?.toString(),
            newRoomId: newRoomId,
            reason: normalizedComment,
            reasonCode: reasonCode,
            changedBy: userId,
            requestId: audit.requestId,
            session: session,
          );

          if (row['published_at'] != null) {
            final details = _lessonDetails(
              row,
              participants,
              reasonLabel,
              normalizedComment,
            );
            await _notifications?.notifyLesson(
              session,
              lesson: {...row, 'start_plan_at': startAt},
              participants: participants,
              type: roomChanged
                  ? NotificationType.lessonRoomChanged
                  : NotificationType.lessonRescheduled,
              title: roomChanged
                  ? 'Изменено помещение занятия'
                  : 'Занятие перенесено',
              body: roomChanged
                  ? 'Занятие перенесено в другое помещение.\n$details'
                  : 'Занятие перенесено на новое время.\n$details',
              excludeUserId: userId,
              oldStartAt: row['start_plan_at'] as DateTime?,
            );
          }

          final updated = await _repository.getLesson(
            lessonId,
            session: session,
          );
          final json = _lessonJson(updated!, participants);
          await _auditService.record(
            session: session,
            tableName: 'lessons',
            rowPk: lessonId,
            action: 'UPDATE',
            context: audit,
            oldValues: oldJson,
            newValues: json,
            reason: auditReason,
          );
          return (lesson: json, conflicts: const <Map<String, dynamic>>[]);
        });
    return result;
  }

  // ---------------------------------------------------------------------------
  // Проверки
  // ---------------------------------------------------------------------------

  Future<void> _validateSlot(TrainingSlotInput input) async {
    if (![1, 2, 3].contains(input.format)) {
      throw const ValidationException('Формат должен быть 1, 2 или 3');
    }
    if (input.trainerId.isEmpty) {
      throw const ValidationException('Укажите тренера');
    }
    if (![1, 2, 3, 4].contains(input.venueType)) {
      throw const ValidationException('Неверный тип места');
    }
    if (input.venueType == 1 &&
        (input.roomId == null || input.roomId!.isEmpty)) {
      throw const ValidationException('Для помещения укажите room_id');
    }
    if (input.venueType != 1 &&
        input.roomId != null &&
        input.roomId!.isNotEmpty) {
      throw const ValidationException('Для улицы или онлайна room_id не нужен');
    }
    if (input.format == 3 &&
        (input.groupId == null || input.groupId!.isEmpty)) {
      throw const ValidationException('Для группового слота укажите group_id');
    }
    if (input.format != 3 &&
        input.groupId != null &&
        input.groupId!.isNotEmpty) {
      throw const ValidationException('group_id допустим только для группы');
    }
    if (input.capacityMin < 1 || input.capacityMax < input.capacityMin) {
      throw const ValidationException('Неверная вместимость слота');
    }
    if (input.format == 1 && input.capacityMax != 1) {
      throw const ValidationException(
        'Для индивидуального занятия capacity_max = 1',
      );
    }
    if (input.format == 2 && (input.capacityMax < 2 || input.capacityMax > 6)) {
      throw const ValidationException('Для мини-группы capacity_max от 2 до 6');
    }
    if (input.format == 3 && input.capacityMax < 2) {
      throw const ValidationException(
        'Для группового занятия capacity_max не меньше 2',
      );
    }
    if (![1, 2].contains(input.programMode)) {
      throw const ValidationException('Неверный режим программы');
    }
    if (input.format != 2 && input.programMode != 1) {
      throw const ValidationException(
        'Общая программа доступна только для мини-группы',
      );
    }
    if (input.format != 2 && input.subgroupCount != 1) {
      throw const ValidationException(
        'Подгруппы доступны только для мини-группы',
      );
    }
    if (input.subgroupCount < 1 || input.subgroupCount > 3) {
      throw const ValidationException('Число подгрупп — от 1 до 3');
    }
    if (input.durationMinutes < 5 || input.durationMinutes > 480) {
      throw const ValidationException(
        'Длительность должна быть от 5 до 480 минут',
      );
    }
    final selectedEquipment = input.equipmentTypeIds.toSet();
    final seenEquipment = <String>{};
    for (final interval in input.equipmentIntervals) {
      if (!selectedEquipment.contains(interval.equipmentTypeId)) {
        throw const ValidationException(
          'Интервал задан для несвязанного типа оборудования',
        );
      }
      if (!seenEquipment.add(interval.equipmentTypeId)) {
        throw const ValidationException(
          'Для типа оборудования можно задать только один интервал',
        );
      }
      if (interval.offsetMinutes < 0 || interval.durationMinutes < 1) {
        throw const ValidationException(
          'Интервал оборудования должен начинаться не раньше занятия '
          'и длиться хотя бы минуту',
        );
      }
      if (interval.offsetMinutes + interval.durationMinutes >
          input.durationMinutes) {
        throw const ValidationException(
          'Интервал оборудования выходит за пределы занятия',
        );
      }
    }

    final conn = await _db.connection;
    if (!await _repository.userExists(input.trainerId, session: conn)) {
      throw const ValidationException('Тренер не найден');
    }
    if (input.instructorId != null &&
        input.instructorId!.isNotEmpty &&
        !await _repository.userExists(input.instructorId!, session: conn)) {
      throw const ValidationException('Инструктор не найден');
    }
    if (input.roomId != null &&
        input.roomId!.isNotEmpty &&
        !await _repository.roomExists(input.roomId!, session: conn)) {
      throw const ValidationException('Помещение не найдено');
    }
    if (input.roomZoneId != null && input.roomZoneId!.isNotEmpty) {
      if (input.roomId == null || input.roomId!.isEmpty) {
        throw const ValidationException(
          'Зона указывается только вместе с помещением',
        );
      }
      final belongs = await _repository.zoneBelongsToRoom(
        input.roomZoneId!,
        input.roomId!,
        session: conn,
      );
      if (!belongs) {
        throw const ValidationException(
          'Зона не найдена в выбранном помещении',
        );
      }
    }
    if (input.groupId != null &&
        input.groupId!.isNotEmpty &&
        !await _repository.groupExists(input.groupId!, session: conn)) {
      throw const ValidationException('Группа не найдена');
    }
    for (final typeId in input.equipmentTypeIds) {
      final type = await _repository.equipmentType(typeId, session: conn);
      if (type == null) {
        throw ValidationException('Тип оборудования не найден: $typeId');
      }
      if (type['bookable'] != true) {
        throw const ValidationException(
          'Это оборудование не предназначено для бронирования',
        );
      }
    }
  }

  Future<List<SlotParticipantInput>> _groupParticipants(
    String? groupId, {
    required Session session,
  }) async {
    if (groupId == null || groupId.isEmpty) return const [];
    final rows = await _repository.groupParticipants(groupId, session: session);
    return [
      for (final row in rows)
        SlotParticipantInput(clientId: row['user_id'].toString()),
    ];
  }

  Future<List<Map<String, dynamic>>> _serviceConflicts(
    Session session, {
    required List<SlotParticipantInput> participants,
    required DateTime at,
  }) async {
    final conflicts = <Map<String, dynamic>>[];
    for (final participant in participants) {
      final serviceId = participant.serviceId;
      if (serviceId == null || serviceId.isEmpty) continue;

      final purchase = await _repository.purchase(serviceId, session: session);
      if (purchase == null) {
        conflicts.add(
          _conflict(
            kind: 'service',
            reason: 'not_found',
            clientId: participant.clientId,
            at: at,
            message: 'Оформленная услуга не найдена',
          ),
        );
        continue;
      }
      if (purchase['client_id'].toString() != participant.clientId) {
        conflicts.add(
          _conflict(
            kind: 'service',
            reason: 'foreign',
            clientId: participant.clientId,
            at: at,
            message: 'Услуга оформлена на другого клиента',
          ),
        );
        continue;
      }
      final status = (purchase['status'] as num).toInt();
      if (status != 1) {
        conflicts.add(
          _conflict(
            kind: 'service',
            reason: 'inactive',
            clientId: participant.clientId,
            at: at,
            message: 'Услуга не действует',
          ),
        );
        continue;
      }
      final expiry = purchase['actual_expiry_date'] ?? purchase['expiry_date'];
      if (expiry is DateTime && expiry.isBefore(at)) {
        conflicts.add(
          _conflict(
            kind: 'service',
            reason: 'expired',
            clientId: participant.clientId,
            at: at,
            message: 'Срок действия услуги истёк',
          ),
        );
        continue;
      }
      final totalUses = (purchase['total_uses'] as num?)?.toInt();
      if (totalUses != null) {
        final used = (purchase['used_uses'] as num?)?.toInt() ?? 0;
        final pending = await _repository.pendingUsages(
          serviceId,
          session: session,
        );
        if (used + pending >= totalUses) {
          conflicts.add(
            _conflict(
              kind: 'service',
              reason: 'exhausted',
              clientId: participant.clientId,
              at: at,
              message: 'Занятия по услуге закончились',
            ),
          );
          continue;
        }
      }
      if (purchase['requires_medical_check'] == true) {
        final hasClearance = await _repository.hasActiveClearance(
          participant.clientId,
          at,
          session: session,
        );
        if (!hasClearance) {
          conflicts.add(
            _conflict(
              kind: 'medical',
              reason: 'no_clearance',
              clientId: participant.clientId,
              at: at,
              message: 'Требуется действующий меддопуск',
            ),
          );
        }
      }
    }
    return conflicts;
  }

  Future<List<Map<String, dynamic>>> _serviceWarnings(
    Session session,
    List<SlotParticipantInput> participants,
    DateTime at,
  ) async {
    final warnings = <Map<String, dynamic>>[];
    for (final participant in participants) {
      if (participant.serviceId != null && participant.serviceId!.isNotEmpty) {
        continue;
      }
      final has = await _repository.hasActivePurchase(
        participant.clientId,
        at,
        session: session,
      );
      if (!has) {
        warnings.add({
          'kind': 'service',
          'client_id': participant.clientId,
          'message': 'У клиента нет действующей услуги',
        });
      }
    }
    return warnings;
  }

  Future<List<Map<String, dynamic>>> _equipmentConflicts(
    Session session, {
    required Map<String, dynamic> slot,
    required DateTime start,
    required DateTime end,
  }) async {
    final conflicts = <Map<String, dynamic>>[];
    for (final window in _equipmentWindows(slot, start: start, end: end)) {
      final type = await _repository.equipmentType(
        window.typeId,
        session: session,
      );
      if (type == null) {
        conflicts.add(
          _conflict(
            kind: 'equipment',
            reason: 'not_found',
            at: window.start,
            message: 'Тип оборудования не найден',
          ),
        );
        continue;
      }
      final item = await _repository.findFreeEquipmentItem(
        window.typeId,
        window.start,
        window.end,
        session: session,
      );
      if (item == null) {
        conflicts.add(
          _conflict(
            kind: 'equipment',
            reason: 'busy',
            at: window.start,
            message: 'Оборудование занято: ${type['name']}',
            name: type['name']?.toString(),
            finishAt: window.end,
          ),
        );
      }
    }
    return conflicts;
  }

  Future<List<Map<String, dynamic>>> _equipmentMoveConflicts(
    Session session, {
    required String lessonId,
    required DateTime oldStart,
    required DateTime oldEnd,
    required DateTime start,
    required DateTime end,
  }) async {
    final conflicts = <Map<String, dynamic>>[];
    final delta = start.difference(oldStart);
    final oldLessonDuration = oldEnd.difference(oldStart);
    for (final booking in await _repository.lessonEquipmentBookings(
      lessonId,
      session: session,
    )) {
      final itemId = booking['equipment_item_id'].toString();
      final bookingStart = booking['start_time'] as DateTime;
      final bookingEnd = booking['end_time'] as DateTime;
      final isFullLesson =
          bookingEnd.difference(bookingStart) == oldLessonDuration;
      final shiftedStart = bookingStart.add(delta);
      final shiftedEnd = isFullLesson ? end : bookingEnd.add(delta);
      final busy = await _repository.hasBookingConflict(
        equipmentItemId: itemId,
        lessonId: lessonId,
        start: shiftedStart,
        end: shiftedEnd,
        session: session,
      );
      if (busy) {
        conflicts.add(
          _conflict(
            kind: 'equipment',
            reason: 'busy',
            at: shiftedStart,
            message: 'Оборудование занято в новое время',
            finishAt: shiftedEnd,
          ),
        );
      }
    }
    return conflicts;
  }

  /// Интервалы оборудования занятия: тип, начало и конец.
  ///
  /// Если для типа интервал не задан, оборудование занимается на всё
  /// занятие — это прежнее поведение.
  List<({String typeId, DateTime start, DateTime end})> _equipmentWindows(
    Map<String, dynamic> slot, {
    required DateTime start,
    required DateTime end,
  }) {
    final totalMinutes = end.difference(start).inMinutes;
    if (totalMinutes <= 0) return const [];
    final specs = <String, List<int>>{};
    var raw = slot['equipment_intervals'];
    if (raw is String && raw.isNotEmpty) {
      try {
        raw = jsonDecode(raw);
      } catch (_) {
        raw = null;
      }
    }
    if (raw is List) {
      for (final item in raw) {
        if (item is! Map) continue;
        final typeId = item['equipment_type_id']?.toString();
        final offset = (item['offset_minutes'] as num?)?.toInt();
        final duration = (item['duration_minutes'] as num?)?.toInt();
        if (typeId == null || offset == null || duration == null) continue;
        specs[typeId] = [offset, duration];
      }
    }

    return [
      for (final typeId in _equipmentIds(slot))
        () {
          final spec = specs[typeId];
          final offset = (spec?[0] ?? 0).clamp(0, totalMinutes - 1);
          final duration = (spec?[1] ?? totalMinutes).clamp(
            1,
            totalMinutes - offset,
          );
          return (
            typeId: typeId,
            start: start.add(Duration(minutes: offset)),
            end: start.add(Duration(minutes: offset + duration)),
          );
        }(),
    ];
  }

  Future<void> _bookEquipment(
    Session session, {
    required Map<String, dynamic> slot,
    required String lessonId,
    required DateTime start,
    required DateTime end,
    required String userId,
  }) async {
    for (final window in _equipmentWindows(slot, start: start, end: end)) {
      final item = await _repository.findFreeEquipmentItem(
        window.typeId,
        window.start,
        window.end,
        session: session,
      );
      if (item == null) {
        throw const ConflictException(
          'Оборудование занято, обновите список и попробуйте снова',
        );
      }
      await _repository.insertBooking(
        equipmentItemId: item['id'].toString(),
        lessonId: lessonId,
        start: window.start,
        end: window.end,
        userId: userId,
        session: session,
      );
    }
  }

  List<String> _equipmentIds(Map<String, dynamic> slot) {
    final raw = slot['equipment_type_ids'];
    if (raw is List) {
      return [for (final id in raw) id.toString()];
    }
    return const [];
  }

  /// Ключи advisory-блокировок для слота, участников и оборудования.
  List<String> _scheduleResourceKeys({
    required Map<String, dynamic> slot,
    required Iterable<String> clientIds,
    String? lessonId,
    String? roomId,
  }) {
    final oldRoom = slot['room_id']?.toString();
    final targetRoom = roomId ?? oldRoom;
    return [
      if (slot['id'] != null) 'slot:${slot['id']}',
      if (lessonId != null) 'lesson:$lessonId',
      if (slot['trainer_id'] != null) 'trainer:${slot['trainer_id']}',
      if (slot['instructor_id'] != null) 'instructor:${slot['instructor_id']}',
      if (oldRoom != null && oldRoom.isNotEmpty) 'room:$oldRoom',
      if (targetRoom != null && targetRoom.isNotEmpty && targetRoom != oldRoom)
        'room:$targetRoom',
      if (slot['group_id'] != null) 'group:${slot['group_id']}',
      for (final clientId in clientIds) 'client:$clientId',
      for (final typeId in _equipmentIds(slot)) 'equipment-type:$typeId',
    ];
  }

  static bool _sameClients(
    List<Map<String, dynamic>> participants,
    List<String> clientIds,
  ) {
    final existing = {
      for (final participant in participants)
        participant['client_id'].toString(),
    };
    final requested = clientIds.toSet();
    return existing.length == requested.length &&
        existing.containsAll(requested);
  }

  /// Блокирует ресурсы конкретного занятия для транзакции восстановления.
  ///
  /// Вызывается до проверки конфликтов: восстановление и перенос не должны
  /// разойтись с параллельным созданием занятия.
  Future<void> lockLessonResources(String lessonId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final lesson = await _repository.getLesson(lessonId, session: conn);
    if (lesson == null) return;
    final participants = await _repository.lessonParticipants(
      lessonId,
      session: conn,
    );
    final slotId = lesson['training_slot_id']?.toString();
    final storedSlot = slotId == null
        ? null
        : await _repository.getSlot(
            slotId,
            includeArchived: true,
            session: conn,
          );
    await _repository.lockScheduleResources(
      conn,
      keys: _scheduleResourceKeys(
        slot: storedSlot ?? lesson,
        clientIds: [
          for (final participant in participants)
            participant['client_id'].toString(),
        ],
        lessonId: lessonId,
      ),
    );
  }

  static String? _normalizedComment(String? value) {
    final text = value?.trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }

  static void _ensureNoInternalOverlap(
    List<DateTime> dates,
    Duration duration,
  ) {
    for (var i = 1; i < dates.length; i++) {
      if (dates[i].isBefore(dates[i - 1].add(duration))) {
        throw const ValidationException(
          'Даты занятий пересекаются или повторяются',
        );
      }
    }
  }

  static int _durationBetween(DateTime start, DateTime finish) {
    final minutes = finish.difference(start).inMinutes;
    return minutes <= 0 ? 60 : minutes;
  }

  Map<String, dynamic> _conflict({
    required String kind,
    required String reason,
    required DateTime at,
    required String message,
    String? clientId,
    String? name,
    DateTime? finishAt,
  }) {
    return {
      'kind': kind,
      'reason': reason,
      'message': message,
      'client_id': clientId,
      'name': name,
      'start_at': at.toUtc().toIso8601String(),
      'finish_at': (finishAt ?? at).toUtc().toIso8601String(),
    };
  }

  // ---------------------------------------------------------------------------
  // JSON и снимки
  // ---------------------------------------------------------------------------

  Map<String, dynamic> _slotJson(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> schedule, {
    ({
      int total,
      int future,
      int active,
      int cancelled,
      int completed,
      int maxParticipants,
    })?
    usage,
    List<Map<String, String>> clients = const [],
  }) {
    final result = Map<String, dynamic>.from(row);
    result['id'] = result['id'].toString();
    result['client_names'] = [
      for (final client in clients) client['name'] ?? '',
    ];
    result['client_ids'] = [
      for (final client in clients) client['id'] ?? '',
    ];
    for (final field in ['created_at', 'updated_at', 'archived_at']) {
      result[field] = _iso(result[field]);
    }
    for (final field in [
      'created_by',
      'updated_by',
      'archived_by',
      'group_id',
      'plan_id',
      'room_id',
      'trainer_id',
      'instructor_id',
    ]) {
      if (result[field] != null) {
        result[field] = result[field].toString();
      }
    }
    result['equipment_type_ids'] = [
      for (final id in (result['equipment_type_ids'] as List? ?? const []))
        id.toString(),
    ];
    var intervals = result['equipment_intervals'];
    if (intervals is String && intervals.isNotEmpty) {
      try {
        intervals = jsonDecode(intervals);
      } catch (_) {
        intervals = const [];
      }
    }
    result['equipment_intervals'] = [
      if (intervals is List)
        for (final item in intervals)
          if (item is Map)
            {
              'equipment_type_id': item['equipment_type_id']?.toString() ?? '',
              'offset_minutes': (item['offset_minutes'] as num?)?.toInt() ?? 0,
              'duration_minutes':
                  (item['duration_minutes'] as num?)?.toInt() ?? 0,
            },
    ];
    result['schedule'] = [
      for (final item in schedule)
        {
          'day_of_week': (item['day_of_week'] as num).toInt(),
          'start_time': _timeText(item['start_time']),
          'end_time': _timeText(item['end_time']),
          'is_active': item['is_active'] ?? true,
        },
    ];
    if (usage != null) {
      result['lessons_total'] = usage.total;
      result['lessons_active'] = usage.active;
      result['lessons_cancelled'] = usage.cancelled;
      result['lessons_completed'] = usage.completed;
      result['lessons_future'] = usage.future;
      result['max_participants_scheduled'] = usage.maxParticipants;
    }
    result['is_archived'] = result['archived_at'] != null;
    result['archived'] = result['archived_at'] != null;
    return result;
  }

  Map<String, dynamic> _lessonJson(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> participants,
  ) {
    final result = Map<String, dynamic>.from(row);
    result['id'] = result['id'].toString();
    for (final field in [
      'training_slot_id',
      'client_id',
      'client_training_plan_id',
      'service_purchase_id',
      'instructor_id',
      'trainer_id',
      'room_id',
      'group_id',
      'created_by',
      'updated_by',
      'cancelled_by',
      'restored_by',
      'schedule_id',
      'set_exercises_id',
    ]) {
      if (result[field] != null) {
        result[field] = result[field].toString();
      }
    }
    for (final field in [
      'start_plan_at',
      'finish_plan_at',
      'start_fact_at',
      'finish_fact_at',
      'cancelled_at',
      'restored_at',
      'rescheduled_from',
      'published_at',
      'created_at',
      'updated_at',
      'archived_at',
    ]) {
      result[field] = _iso(result[field]);
    }
    final complete = (result['complete'] as num?)?.toInt() ?? 0;
    result['complete'] = complete;
    result['status'] = switch (complete) {
      1 => 'completed',
      2 => 'canceled',
      _ => 'scheduled',
    };
    result['status_title'] = switch (complete) {
      1 => 'Завершено',
      2 => 'Отменено',
      _ => 'Запланировано',
    };
    result['cancel_reason_title'] = LessonCancelReasons.label(
      result['cancel_reason_code']?.toString(),
    );
    result['participants'] = [
      for (final participant in participants)
        {
          'id': participant['id'].toString(),
          'client_id': participant['client_id'].toString(),
          'client_training_plan_id': participant['client_training_plan_id']
              ?.toString(),
          'service_purchase_id': participant['service_purchase_id']?.toString(),
          'status': (participant['status'] as num?)?.toInt() ?? 0,
          'subgroup': (participant['subgroup'] as num?)?.toInt(),
          'note': participant['note'],
          'full_name': [participant['last_name'], participant['first_name']]
              .where((part) => part != null && part.toString().isNotEmpty)
              .join(' '),
        },
    ];
    return result;
  }

  static String? _iso(Object? value) {
    if (value is DateTime) return value.toUtc().toIso8601String();
    return value?.toString();
  }

  static String _timeText(Object? value) {
    if (value is Time) {
      return '${value.hour.toString().padLeft(2, '0')}:'
          '${value.minute.toString().padLeft(2, '0')}';
    }
    final text = value?.toString() ?? '';
    return text.length >= 5 ? text.substring(0, 5) : text;
  }
}
