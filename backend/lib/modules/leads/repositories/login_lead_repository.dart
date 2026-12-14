import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Доступ к заявкам на пробное занятие, их истории и записи на занятие.
///
/// Транзакцией владеет репозиторий: изменение заявки, событие истории и
/// уведомление коммитятся или откатываются вместе. Сервис отвечает только
/// за правила доступа и валидацию — так его можно тестировать с фейковым
/// репозиторием.
abstract class LoginLeadRepository {
  Future<LoginLead> create(LoginLead lead);

  Future<List<LoginLead>> getAll({
    int? status,
    String? search,
    String? assigneeId,
  });

  Future<LoginLead?> getById(String id);

  Future<List<LoginLeadEvent>> getEvents(String id);

  Future<List<LoginLeadTrialOption>> listTrialOptions();

  /// Сохраняет статус, ответственного и дату контакта.
  ///
  /// [status], [assigneeId] и [nextContactAt] применяются только при
  /// соответствующем флаге: `null` сам по себе означает «снять значение».
  Future<LoginLead?> updateWorkflow(
    String id, {
    required User actor,
    int? status,
    bool assigneeProvided = false,
    String? assigneeId,
    bool nextContactProvided = false,
    DateTime? nextContactAt,
  });

  Future<LoginLead?> addComment(
    String id, {
    required User actor,
    required String body,
  });

  /// Записывает клиента заявки на конкретное занятие.
  Future<LoginLead?> bookTrial(
    String id, {
    required User actor,
    required String lessonId,
  });

  /// Связывает заявку с уже существующим клиентом.
  Future<LoginLead?> linkClient(
    String id, {
    required User actor,
    required String clientId,
    String? note,
  });

  /// Старый флаг «обработана»: true — «связались», false — «новая».
  Future<LoginLead?> setProcessed(
    String id, {
    required bool processed,
    required User actor,
  });
}

class LoginLeadRepositoryImpl implements LoginLeadRepository {
  LoginLeadRepositoryImpl(this._db, {NotificationService? notifications})
    : _notifications = notifications;

  final Database _db;
  final NotificationService? _notifications;

  static const _select = '''
    SELECT l.id, l.name, l.phone, l.direction, l.comment, l.consent, l.status,
           l.assignee_id, l.client_id, l.trial_slot_id, l.trial_lesson_id,
           l.next_contact_at, l.created_at, l.processed_at,
           l.status_changed_at, l.updated_at,
           NULLIF(TRIM(COALESCE(a.last_name, '') || ' ' ||
                       COALESCE(a.first_name, '')), '') AS assignee_name,
           NULLIF(TRIM(COALESCE(c.last_name, '') || ' ' ||
                       COALESCE(c.first_name, '')), '') AS client_name,
           lesson.start_plan_at AS trial_start_at
      FROM login_leads l
      LEFT JOIN users a ON a.id = l.assignee_id
      LEFT JOIN users c ON c.id = l.client_id
      LEFT JOIN lessons lesson ON lesson.id = l.trial_lesson_id
  ''';

  @override
  Future<LoginLead> create(LoginLead lead) async {
    return _db.runTx((session) async {
      final result = await session.execute(
        Sql.named('''
          INSERT INTO login_leads
            (name, phone, direction, comment, consent)
          VALUES (@name, @phone, @direction, @comment, @consent)
          RETURNING id
        '''),
        parameters: {
          'name': lead.name,
          'phone': lead.phone,
          'direction': lead.direction,
          'comment': lead.comment,
          'consent': lead.consent,
        },
      );
      final id = result.first[0].toString();

      await _insertEvent(
        session,
        leadId: id,
        type: LoginLeadEventType.created,
        body: 'Заявка получена с публичной страницы',
        newStatus: LoginLeadStatus.newLead.value,
      );

      final created = (await _getById(id, session: session))!;
      final recipients = await _recipients(session);
      if (recipients.isNotEmpty) {
        final direction = created.direction.isEmpty
            ? ''
            : ' · ${created.direction}';
        await _notifications?.notifyUsers(
          session,
          userIds: recipients,
          type: NotificationType.loginLead,
          title: 'Новая заявка на пробное занятие',
          body: '${created.name}$direction',
          leadId: created.id,
        );
      }
      return created;
    });
  }

  @override
  Future<List<LoginLead>> getAll({
    int? status,
    String? search,
    String? assigneeId,
  }) async {
    final conn = await _db.connection;
    final filters = <String>[];
    final parameters = <String, dynamic>{};
    if (status != null) {
      filters.add('l.status = CAST(@status AS smallint)');
      parameters['status'] = status;
    }
    if (search != null && search.trim().isNotEmpty) {
      filters.add('(l.name ILIKE @search OR l.phone LIKE @search)');
      parameters['search'] = '%${search.trim()}%';
    }
    if (assigneeId != null) {
      filters.add('l.assignee_id = CAST(@assigneeId AS uuid)');
      parameters['assigneeId'] = assigneeId;
    }
    final where = filters.isEmpty ? '' : 'WHERE ${filters.join(' AND ')}';
    final result = await conn.execute(
      Sql.named('$_select $where ORDER BY l.created_at DESC, l.id DESC'),
      parameters: parameters,
    );
    return [for (final row in result) _fromRow(row.toColumnMap())];
  }

  @override
  Future<LoginLead?> getById(String id) async {
    final conn = await _db.connection;
    return _getById(id, session: conn);
  }

  Future<LoginLead?> _getById(String id, {required Session session}) async {
    final result = await session.execute(
      Sql.named('$_select WHERE l.id = CAST(@id AS uuid)'),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return _fromRow(result.first.toColumnMap());
  }

  @override
  Future<List<LoginLeadEvent>> getEvents(String id) async {
    final conn = await _db.connection;
    return _getEvents(id, session: conn);
  }

  Future<List<LoginLeadEvent>> _getEvents(
    String id, {
    required Session session,
  }) async {
    final result = await session.execute(
      Sql.named('''
        SELECT e.id, e.lead_id, e.type, e.body, e.old_status, e.new_status,
               e.actor_id,
               NULLIF(TRIM(COALESCE(u.last_name, '') || ' ' ||
                           COALESCE(u.first_name, '')), '') AS actor_name,
               e.created_at
          FROM login_lead_events e
          LEFT JOIN users u ON u.id = e.actor_id
         WHERE e.lead_id = CAST(@id AS uuid)
         ORDER BY e.created_at DESC, e.id DESC
      '''),
      parameters: {'id': id},
    );
    return [
      for (final row in result)
        _eventFromRow(row.toColumnMap()),
    ];
  }

  @override
  Future<List<LoginLeadTrialOption>> listTrialOptions() async {
    final conn = await _db.connection;
    final result = await conn.execute('''
      SELECT l.id AS lesson_id, l.training_slot_id AS slot_id,
             l.start_plan_at, l.finish_plan_at,
             ts.is_trial, ts.capacity_max,
             NULLIF(TRIM(COALESCE(tr.last_name, '') || ' ' ||
                         COALESCE(tr.first_name, '')), '') AS trainer_name,
             COALESCE(r.name, '') AS room_name,
             (SELECT COUNT(*)::int FROM training_slot_bookings b
               WHERE b.slot_id = l.training_slot_id AND b.status = 0)
               AS booked_count
        FROM lessons l
        JOIN training_slots ts ON ts.id = l.training_slot_id
        LEFT JOIN users tr
          ON tr.id = COALESCE(ts.trainer_id, l.trainer_id)
        LEFT JOIN rooms r
          ON r.id = COALESCE(ts.room_id, l.room_id)
       WHERE l.start_plan_at > NOW()
         AND l.complete = 0
         AND l.published_at IS NOT NULL
         AND l.archived_at IS NULL
         AND ts.format = 1
         AND ts.status = 2
         AND ts.is_active = TRUE
         AND ts.archived_at IS NULL
       ORDER BY ts.is_trial DESC, l.start_plan_at
       LIMIT 100
    ''');
    return [
      for (final row in result) _trialOptionFromRow(row.toColumnMap()),
    ];
  }

  @override
  Future<LoginLead?> updateWorkflow(
    String id, {
    required User actor,
    int? status,
    bool assigneeProvided = false,
    String? assigneeId,
    bool nextContactProvided = false,
    DateTime? nextContactAt,
  }) async {
    return _db.runTx((session) async {
      final lead = await _getById(id, session: session);
      if (lead == null) return null;

      final statusChanged = status != null && status != lead.status;
      final assigneeChanged =
          assigneeProvided && assigneeId != lead.assigneeId;
      final contactChanged =
          nextContactProvided &&
          !_sameInstant(lead.nextContactAt, nextContactAt);

      final updated = await _updateFields(
        session,
        id,
        status: statusChanged ? status : null,
        assigneeProvided: assigneeChanged,
        assigneeId: assigneeId,
        nextContactProvided: contactChanged,
        nextContactAt: nextContactAt,
        statusChangedBy: actor.id,
      );
      if (updated == null) return null;

      if (statusChanged) {
        await _insertEvent(
          session,
          leadId: id,
          type: LoginLeadEventType.statusChanged,
          oldStatus: lead.status,
          newStatus: status,
          actorId: actor.id,
        );
        await _notifyStatusChanged(session, updated, actor);
      }
      if (assigneeChanged) {
        final assigneeName = assigneeId == null
            ? ''
            : await _userName(session, assigneeId);
        await _insertEvent(
          session,
          leadId: id,
          type: LoginLeadEventType.assigneeChanged,
          body: assigneeId == null
              ? 'Ответственный снят'
              : 'Ответственный: $assigneeName',
          actorId: actor.id,
        );
        if (assigneeId != null) {
          await _notifications?.notifyUsers(
            session,
            userIds: [assigneeId],
            type: NotificationType.loginLead,
            title: 'Заявка на пробное занятие',
            body: 'Вы назначены ответственным за заявку ${updated.name}',
            excludeUserId: actor.id,
            leadId: id,
          );
        }
      }
      if (contactChanged) {
        await _insertEvent(
          session,
          leadId: id,
          type: LoginLeadEventType.contactScheduled,
          body: nextContactAt == null
              ? 'Дата следующего контакта снята'
              : 'Следующий контакт: ${_formatDateTime(nextContactAt)}',
          actorId: actor.id,
        );
        // Напоминание без планировщика: уведомляем сразу, если дата уже
        // наступила; будущая дата видна в списке и карточке.
        if (nextContactAt != null &&
            !nextContactAt.isAfter(DateTime.now().toUtc())) {
          await _notifyContactDue(session, updated, actor);
        }
      }
      return updated;
    });
  }

  @override
  Future<LoginLead?> addComment(
    String id, {
    required User actor,
    required String body,
  }) async {
    return _db.runTx((session) async {
      final lead = await _getById(id, session: session);
      if (lead == null) return null;
      await _insertEvent(
        session,
        leadId: id,
        type: LoginLeadEventType.comment,
        body: body,
        actorId: actor.id,
      );
      return _updateFields(session, id);
    });
  }

  @override
  Future<LoginLead?> bookTrial(
    String id, {
    required User actor,
    required String lessonId,
  }) async {
    return _db.runTx((session) async {
      final lead = await _getById(id, session: session);
      if (lead == null) return null;
      final clientId = lead.clientId;
      if (clientId == null || clientId.isEmpty) {
        throw const ConflictException(
          'Сначала сконвертируйте заявку в клиента',
        );
      }
      if (LoginLeadStatus.fromValue(lead.status).isFinal) {
        throw const ConflictException('Заявка уже завершена');
      }

      final lessonResult = await session.execute(
        Sql.named('''
          SELECT l.id, l.training_slot_id, l.start_plan_at, l.finish_plan_at,
                 l.complete, l.published_at, l.archived_at,
                 ts.format, ts.status, ts.is_active, ts.capacity_max,
                 ts.archived_at AS slot_archived_at
            FROM lessons l
            JOIN training_slots ts ON ts.id = l.training_slot_id
           WHERE l.id = CAST(@id AS uuid)
        '''),
        parameters: {'id': lessonId},
      );
      if (lessonResult.isEmpty) {
        throw const NotFoundException('Занятие не найдено');
      }
      final lesson = lessonResult.first.toColumnMap();
      final startAt = lesson['start_plan_at'] as DateTime?;
      if ((lesson['format'] as num?)?.toInt() != 1) {
        throw const ConflictException(
          'Запись на пробное доступна только на индивидуальные занятия',
        );
      }
      if ((lesson['status'] as num?)?.toInt() != 2 ||
          lesson['is_active'] != true ||
          lesson['archived_at'] != null ||
          lesson['slot_archived_at'] != null ||
          lesson['published_at'] == null ||
          (lesson['complete'] as num?)?.toInt() != 0 ||
          startAt == null ||
          !startAt.isAfter(DateTime.now())) {
        throw const ConflictException('Занятие недоступно для записи');
      }

      final slotId = lesson['training_slot_id'].toString();
      final booked = await _bookedCount(session, slotId);
      final alreadyBooked = await _hasActiveBooking(session, slotId, clientId);
      final capacity = (lesson['capacity_max'] as num?)?.toInt() ?? 1;
      if (!alreadyBooked && booked >= capacity) {
        throw const ConflictException('На это занятие нет свободных мест');
      }

      await _bookSlot(session, slotId, clientId);
      await _addParticipantsForFutureLessons(session, slotId, clientId);

      final statusChanged = lead.status != LoginLeadStatus.trialBooked.value;
      final updated = await _updateFields(
        session,
        id,
        status: statusChanged ? LoginLeadStatus.trialBooked.value : null,
        statusChangedBy: actor.id,
        trialProvided: true,
        trialSlotId: slotId,
        trialLessonId: lessonId,
      );
      await _insertEvent(
        session,
        leadId: id,
        type: LoginLeadEventType.trialBooked,
        body: 'Запись на ${_formatDateTime(startAt)}',
        oldStatus: lead.status,
        newStatus: LoginLeadStatus.trialBooked.value,
        actorId: actor.id,
      );
      if (statusChanged && updated != null) {
        await _notifyStatusChanged(session, updated, actor);
      }
      return updated;
    });
  }

  @override
  Future<LoginLead?> linkClient(
    String id, {
    required User actor,
    required String clientId,
    String? note,
  }) async {
    return _db.runTx((session) async {
      final lead = await _getById(id, session: session);
      if (lead == null) return null;
      if (lead.clientId != null) {
        throw const ConflictException('Заявка уже связана с клиентом');
      }
      final clientName = await _userName(session, clientId);
      final updated = await _updateFields(
        session,
        id,
        clientProvided: true,
        clientId: clientId,
      );
      await _insertEvent(
        session,
        leadId: id,
        type: LoginLeadEventType.converted,
        body: note == null
            ? 'Связан с клиентом: $clientName'
            : 'Связан с клиентом: $clientName. $note',
        actorId: actor.id,
      );
      return updated;
    });
  }

  @override
  Future<LoginLead?> setProcessed(
    String id, {
    required bool processed,
    required User actor,
  }) async {
    return updateWorkflow(
      id,
      actor: actor,
      status: processed
          ? LoginLeadStatus.contacted.value
          : LoginLeadStatus.newLead.value,
    );
  }

  Future<LoginLead?> _updateFields(
    Session session,
    String id, {
    int? status,
    bool assigneeProvided = false,
    String? assigneeId,
    bool nextContactProvided = false,
    DateTime? nextContactAt,
    bool trialProvided = false,
    String? trialSlotId,
    String? trialLessonId,
    bool clientProvided = false,
    String? clientId,
    String? statusChangedBy,
  }) async {
    final assignments = <String>['updated_at = NOW()'];
    final parameters = <String, dynamic>{'id': id};

    if (status != null) {
      assignments.add('status = CAST(@status AS smallint)');
      assignments.add('status_changed_at = NOW()');
      assignments.add('status_changed_by = CAST(@statusChangedBy AS uuid)');
      assignments.add(
        'processed_at = CASE WHEN CAST(@status AS smallint) = 0 '
        'THEN NULL ELSE NOW() END',
      );
      assignments.add(
        'processed_by = CASE WHEN CAST(@status AS smallint) = 0 '
        'THEN NULL ELSE CAST(@statusChangedBy AS uuid) END',
      );
      parameters['status'] = status;
      parameters['statusChangedBy'] = statusChangedBy;
    }
    if (assigneeProvided) {
      assignments.add('assignee_id = CAST(@assigneeId AS uuid)');
      parameters['assigneeId'] = assigneeId;
    }
    if (nextContactProvided) {
      assignments.add('next_contact_at = CAST(@nextContactAt AS timestamptz)');
      parameters['nextContactAt'] = nextContactAt;
    }
    if (trialProvided) {
      assignments.add('trial_slot_id = CAST(@trialSlotId AS uuid)');
      assignments.add('trial_lesson_id = CAST(@trialLessonId AS uuid)');
      parameters['trialSlotId'] = trialSlotId;
      parameters['trialLessonId'] = trialLessonId;
    }
    if (clientProvided) {
      assignments.add('client_id = CAST(@clientId AS uuid)');
      parameters['clientId'] = clientId;
    }

    await session.execute(
      Sql.named('''
        UPDATE login_leads
           SET ${assignments.join(', ')}
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: parameters,
    );
    return _getById(id, session: session);
  }

  Future<void> _insertEvent(
    Session session, {
    required String leadId,
    required LoginLeadEventType type,
    String body = '',
    int? oldStatus,
    int? newStatus,
    String? actorId,
  }) async {
    await session.execute(
      Sql.named('''
        INSERT INTO login_lead_events
          (lead_id, type, body, old_status, new_status, actor_id)
        VALUES (
          CAST(@leadId AS uuid), @type, @body,
          CAST(@oldStatus AS smallint), CAST(@newStatus AS smallint),
          CAST(@actorId AS uuid)
        )
      '''),
      parameters: {
        'leadId': leadId,
        'type': type.code,
        'body': body,
        'oldStatus': oldStatus,
        'newStatus': newStatus,
        'actorId': actorId,
      },
    );
  }

  Future<void> _notifyStatusChanged(
    Session session,
    LoginLead lead,
    User actor,
  ) async {
    final recipients = await _recipients(
      session,
      assigneeId: lead.assigneeId,
    );
    await _notifications?.notifyUsers(
      session,
      userIds: recipients,
      type: NotificationType.loginLead,
      title: 'Заявка на пробное занятие',
      body: 'Заявка ${lead.name}: статус изменён',
      excludeUserId: actor.id,
      leadId: lead.id,
    );
  }

  Future<void> _notifyContactDue(
    Session session,
    LoginLead lead,
    User actor,
  ) async {
    final recipients = await _recipients(
      session,
      assigneeId: lead.assigneeId,
    );
    await _notifications?.notifyUsers(
      session,
      userIds: recipients,
      type: NotificationType.loginLead,
      title: 'Пора связаться с клиентом',
      body: 'Заявка ${lead.name}: наступила дата следующего контакта',
      excludeUserId: actor.id,
      leadId: lead.id,
    );
  }

  Future<List<String>> _recipients(
    Session session, {
    String? assigneeId,
  }) async {
    if (assigneeId != null && assigneeId.isNotEmpty) {
      return [assigneeId];
    }
    final result = await session.execute('''
      SELECT DISTINCT ur.user_id
        FROM user_roles ur
        JOIN roles r ON r.id = ur.role_id
       WHERE r.name IN ('admin', 'manager')
         AND ur.archived_at IS NULL
    ''');
    return [for (final row in result) row[0].toString()];
  }

  Future<int> _bookedCount(Session session, String slotId) async {
    final result = await session.execute(
      Sql.named('''
        SELECT COUNT(*)::int FROM training_slot_bookings
         WHERE slot_id = CAST(@slotId AS uuid) AND status = 0
      '''),
      parameters: {'slotId': slotId},
    );
    return (result.first[0] as num).toInt();
  }

  Future<bool> _hasActiveBooking(
    Session session,
    String slotId,
    String clientId,
  ) async {
    final result = await session.execute(
      Sql.named('''
        SELECT 1 FROM training_slot_bookings
         WHERE slot_id = CAST(@slotId AS uuid)
           AND client_id = CAST(@clientId AS uuid)
           AND status = 0
      '''),
      parameters: {'slotId': slotId, 'clientId': clientId},
    );
    return result.isNotEmpty;
  }

  Future<void> _bookSlot(
    Session session,
    String slotId,
    String clientId,
  ) async {
    await session.execute(
      Sql.named('''
        INSERT INTO training_slot_bookings (slot_id, client_id, status)
        VALUES (CAST(@slotId AS uuid), CAST(@clientId AS uuid), 0)
        ON CONFLICT (slot_id, client_id) DO UPDATE SET
          status = 0,
          updated_at = NOW()
      '''),
      parameters: {'slotId': slotId, 'clientId': clientId},
    );
  }

  Future<void> _addParticipantsForFutureLessons(
    Session session,
    String slotId,
    String clientId,
  ) async {
    await session.execute(
      Sql.named('''
        INSERT INTO lesson_participants (lesson_id, client_id, status)
        SELECT l.id, CAST(@clientId AS uuid), 0
          FROM lessons l
         WHERE l.training_slot_id = CAST(@slotId AS uuid)
           AND l.start_plan_at > NOW()
           AND l.complete = 0
        ON CONFLICT (lesson_id, client_id) DO UPDATE SET status = 0
      '''),
      parameters: {'slotId': slotId, 'clientId': clientId},
    );
  }

  Future<String> _userName(Session session, String userId) async {
    final result = await session.execute(
      Sql.named('''
        SELECT first_name, last_name FROM users
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': userId},
    );
    if (result.isEmpty) return '';
    return [
      result.first[1]?.toString(),
      result.first[0]?.toString(),
    ].whereType<String>().where((part) => part.isNotEmpty).join(' ');
  }

  bool _sameInstant(DateTime? a, DateTime? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null) return false;
    return a.toUtc().isAtSameMomentAs(b.toUtc());
  }

  String _formatDateTime(DateTime value) {
    final local = value.toLocal();
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(local.day)}.${two(local.month)}.${local.year} '
        '${two(local.hour)}:${two(local.minute)}';
  }

  LoginLead _fromRow(Map<String, dynamic> row) {
    return LoginLead(
      id: row['id'].toString(),
      name: row['name'] as String? ?? '',
      phone: row['phone'] as String? ?? '',
      direction: row['direction'] as String? ?? '',
      comment: row['comment'] as String? ?? '',
      consent: row['consent'] as bool? ?? false,
      status: (row['status'] as num?)?.toInt() ?? 0,
      assigneeId: row['assignee_id']?.toString(),
      assigneeName: row['assignee_name']?.toString(),
      clientId: row['client_id']?.toString(),
      clientName: row['client_name']?.toString(),
      trialSlotId: row['trial_slot_id']?.toString(),
      trialLessonId: row['trial_lesson_id']?.toString(),
      trialStartAt: row['trial_start_at'] as DateTime?,
      nextContactAt: row['next_contact_at'] as DateTime?,
      createdAt: row['created_at'] as DateTime?,
      processedAt: row['processed_at'] as DateTime?,
      statusChangedAt: row['status_changed_at'] as DateTime?,
      updatedAt: row['updated_at'] as DateTime?,
    );
  }

  LoginLeadEvent _eventFromRow(Map<String, dynamic> row) {
    return LoginLeadEvent(
      id: row['id'].toString(),
      leadId: row['lead_id'].toString(),
      type: LoginLeadEventType.fromCode(row['type'] as String? ?? 'comment'),
      body: row['body'] as String? ?? '',
      oldStatus: (row['old_status'] as num?)?.toInt(),
      newStatus: (row['new_status'] as num?)?.toInt(),
      actorId: row['actor_id']?.toString(),
      actorName: row['actor_name']?.toString(),
      createdAt: row['created_at'] as DateTime?,
    );
  }

  LoginLeadTrialOption _trialOptionFromRow(Map<String, dynamic> row) {
    return LoginLeadTrialOption(
      lessonId: row['lesson_id'].toString(),
      slotId: row['slot_id'].toString(),
      trainerName: row['trainer_name']?.toString() ?? '',
      roomName: row['room_name']?.toString() ?? '',
      isTrial: row['is_trial'] == true,
      startAt: row['start_plan_at'] as DateTime?,
      endAt: row['finish_plan_at'] as DateTime?,
      capacity: (row['capacity_max'] as num?)?.toInt() ?? 1,
      bookedCount: (row['booked_count'] as num?)?.toInt() ?? 0,
    );
  }
}
