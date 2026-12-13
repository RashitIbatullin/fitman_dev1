import 'dart:convert';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';

/// Запись клиента на слот к тренеру и лист ожидания.
///
/// Единица записи — слот расписания, а не отдельное занятие.
class ClientSlotBookingController {
  const ClientSlotBookingController(
    this._db, {
    NotificationService? notifications,
  }) : _notifications = notifications;

  final Database _db;
  final NotificationService? _notifications;

  Future<Response> list(Request request) async {
    try {
      final user = _user(request);
      final trainerId = request.requestedUri.queryParameters['trainerId'];
      final conn = await _db.connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT ts.id, ts.trainer_id, ts.capacity_max, ts.is_trial,
                 ts.duration_minutes,
                 u.first_name, u.last_name,
                 (SELECT COUNT(*)::int FROM training_slot_bookings b
                   WHERE b.slot_id = ts.id AND b.status = 0) AS booked_count,
                 EXISTS (
                   SELECT 1 FROM training_slot_bookings b
                    WHERE b.slot_id = ts.id
                      AND b.client_id = CAST(@userId AS uuid)
                      AND b.status = 0
                 ) AS is_booked,
                 EXISTS (
                   SELECT 1 FROM training_slot_waitlist w
                    WHERE w.slot_id = ts.id
                      AND w.client_id = CAST(@userId AS uuid)
                 ) AS is_waiting,
                 COALESCE((
                   SELECT jsonb_agg(jsonb_build_object(
                     'day_of_week', ss.day_of_week,
                     'start_time', ss.start_time,
                     'end_time', ss.end_time
                   ) ORDER BY ss.day_of_week)
                     FROM schedule_slots ss
                    WHERE ss.training_slot_id = ts.id AND ss.is_active
                 ), '[]'::jsonb) AS schedule
            FROM training_slots ts
            LEFT JOIN users u ON u.id = ts.trainer_id
           WHERE ts.format = 1
             AND ts.is_active = TRUE
             AND ts.archived_at IS NULL
             AND ts.status = 2
             AND EXISTS (
               SELECT 1 FROM lessons l
                WHERE l.training_slot_id = ts.id
                  AND l.start_plan_at > NOW()
                  AND l.published_at IS NOT NULL
                  AND l.complete = 0
             )
             ${trainerId == null ? '' : 'AND ts.trainer_id = CAST(@trainerId AS uuid)'}
           ORDER BY u.last_name, u.first_name, ts.id
        '''),
        parameters: {
          'userId': user.id,
          if (trainerId != null) 'trainerId': trainerId,
        },
      );
      final slots = <Map<String, dynamic>>[];
      for (final row in result) {
        final map = row.toColumnMap();
        slots.add({
          'id': map['id'].toString(),
          'trainer_id': map['trainer_id']?.toString(),
          'trainer_name': [
            map['first_name']?.toString(),
            map['last_name']?.toString(),
          ].whereType<String>().where((part) => part.isNotEmpty).join(' '),
          'capacity': (map['capacity_max'] as num?)?.toInt() ?? 1,
          'duration_minutes': (map['duration_minutes'] as num?)?.toInt() ?? 60,
          'is_trial': map['is_trial'] == true,
          'booked_count': (map['booked_count'] as num?)?.toInt() ?? 0,
          'my_status': map['is_booked'] == true
              ? 'booked'
              : map['is_waiting'] == true
              ? 'waitlisted'
              : 'none',
          'schedule': map['schedule'],
        });
      }
      return _json(slots);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> trainers(Request request) async {
    try {
      final conn = await _db.connection;
      final result = await conn.execute(
        Sql.named('''
          SELECT DISTINCT u.id, u.first_name, u.last_name
            FROM users u
            JOIN user_roles ur ON ur.user_id = u.id
            JOIN roles r ON r.id = ur.role_id
           WHERE r.name = 'trainer'
             AND u.archived_at IS NULL
             AND ur.archived_at IS NULL
             AND r.archived_at IS NULL
           ORDER BY u.last_name, u.first_name
        '''),
      );
      return _json([
        for (final row in result)
          {
            'id': row[0].toString(),
            'name': [
              row[1]?.toString(),
              row[2]?.toString(),
            ].whereType<String>().where((part) => part.isNotEmpty).join(' '),
          },
      ]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> book(Request request, String slotId) async {
    try {
      final user = _user(request);
      final result = await _db.runTx((session) async {
        final slot = await _slotContext(slotId, session);
        final existing = await session.execute(
          Sql.named('''
            SELECT status FROM training_slot_bookings
             WHERE slot_id = CAST(@slotId AS uuid)
               AND client_id = CAST(@userId AS uuid)
          '''),
          parameters: {'slotId': slotId, 'userId': user.id},
        );
        if (existing.isNotEmpty && (existing.first[0] as num).toInt() == 0) {
          return {'status': 'booked', 'already': true};
        }
        await _ensureCooldown(user.id, session);

        final capacity = (slot['capacity_max'] as num?)?.toInt() ?? 1;
        final booked = await _bookedCount(slotId, session);
        if (booked < capacity) {
          await _activateBooking(slotId, user.id, session);
          await _addFutureParticipants(slotId, user.id, session);
          await _notifySlot(
            slotId: slotId,
            clientId: user.id,
            action: 'записался на индивидуальное занятие',
            session: session,
          );
          await _logAction(
            clientId: user.id,
            slotId: slotId,
            action: 'book',
            session: session,
          );
          return {
            'status': 'booked',
            'booked': booked + 1,
            'capacity': capacity,
          };
        }

        await session.execute(
          Sql.named('''
            INSERT INTO training_slot_waitlist (slot_id, client_id)
            VALUES (CAST(@slotId AS uuid), CAST(@userId AS uuid))
            ON CONFLICT (slot_id, client_id) DO NOTHING
          '''),
          parameters: {'slotId': slotId, 'userId': user.id},
        );
        final position = await _waitlistPosition(slotId, user.id, session);
        await _notifySlot(
          slotId: slotId,
          clientId: user.id,
          action: 'встал в лист ожидания',
          session: session,
        );
        await _logAction(
          clientId: user.id,
          slotId: slotId,
          action: 'waitlist',
          session: session,
        );
        return {
          'status': 'waitlisted',
          'position': position,
          'capacity': capacity,
        };
      });
      return _json(result);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> cancel(Request request, String slotId) async {
    try {
      final user = _user(request);
      final result = await _db.runTx((session) async {
        await _slotContext(slotId, session);
        final booking = await session.execute(
          Sql.named('''
            UPDATE training_slot_bookings SET status = 3, updated_at = NOW()
             WHERE slot_id = CAST(@slotId AS uuid)
               AND client_id = CAST(@userId AS uuid)
               AND status = 0
             RETURNING id
          '''),
          parameters: {'slotId': slotId, 'userId': user.id},
        );
        final waitlist = await session.execute(
          Sql.named('''
            DELETE FROM training_slot_waitlist
             WHERE slot_id = CAST(@slotId AS uuid)
               AND client_id = CAST(@userId AS uuid)
             RETURNING id
          '''),
          parameters: {'slotId': slotId, 'userId': user.id},
        );
        if (booking.isEmpty && waitlist.isEmpty) {
          throw const ConflictException('Вы не записаны на этот слот');
        }

        String? promotedClientId;
        if (booking.isNotEmpty) {
          await _cancelFutureParticipants(slotId, user.id, session);
          await _notifySlot(
            slotId: slotId,
            clientId: user.id,
            action: 'отменил запись',
            session: session,
          );
          final next = await session.execute(
            Sql.named('''
              SELECT client_id FROM training_slot_waitlist
               WHERE slot_id = CAST(@slotId AS uuid)
               ORDER BY created_at
               LIMIT 1
            '''),
            parameters: {'slotId': slotId},
          );
          if (next.isNotEmpty) {
            promotedClientId = next.first[0].toString();
            await _activateBooking(slotId, promotedClientId, session);
            await _addFutureParticipants(slotId, promotedClientId, session);
            await _notifySlot(
              slotId: slotId,
              clientId: promotedClientId,
              action: 'получил слот из листа ожидания',
              session: session,
            );
            await session.execute(
              Sql.named('''
                DELETE FROM training_slot_waitlist
                 WHERE slot_id = CAST(@slotId AS uuid)
                   AND client_id = CAST(@userId AS uuid)
              '''),
              parameters: {'slotId': slotId, 'userId': promotedClientId},
            );
          }
        }
        await _logAction(
          clientId: user.id,
          slotId: slotId,
          action: 'cancel',
          session: session,
        );
        return {
          'status': 'cancelled',
          if (promotedClientId != null) 'promoted': true,
        };
      });
      return _json(result);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  User _user(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const ForbiddenException('Требуется авторизация');
    }
    return user;
  }

  Future<void> _notifySlot({
    required String slotId,
    required String clientId,
    required String action,
    required Session session,
  }) async {
    final notifications = _notifications;
    if (notifications == null) return;

    final clientRows = await session.execute(
      Sql.named('''
        SELECT first_name, last_name FROM users
         WHERE id = CAST(@clientId AS uuid)
      '''),
      parameters: {'clientId': clientId},
    );
    final clientName = clientRows.isEmpty
        ? 'Клиент'
        : [
            clientRows.first[0]?.toString(),
            clientRows.first[1]?.toString(),
          ].whereType<String>().where((part) => part.isNotEmpty).join(' ');

    final recipients = <String>{};
    String? trainerId;
    var managerCount = 0;
    final trainerRows = await session.execute(
      Sql.named('''
        SELECT trainer_id FROM training_slots
         WHERE id = CAST(@slotId AS uuid)
      '''),
      parameters: {'slotId': slotId},
    );
    if (trainerRows.isNotEmpty && trainerRows.first[0] != null) {
      trainerId = trainerRows.first[0].toString();
      recipients.add(trainerId);
    }
    final managerRows = await session.execute(
      Sql.named('''
        SELECT manager_id FROM manager_clients
         WHERE client_id = CAST(@clientId AS uuid)
           AND archived_at IS NULL
      '''),
      parameters: {'clientId': clientId},
    );
    for (final row in managerRows) {
      if (row[0] != null && recipients.add(row[0].toString())) {
        managerCount++;
      }
    }
    if (trainerId != null) {
      final trainerManagers = await session.execute(
        Sql.named('''
          SELECT manager_id FROM manager_trainers
           WHERE trainer_id = CAST(@trainerId AS uuid)
             AND archived_at IS NULL
        '''),
        parameters: {'trainerId': trainerId},
      );
      for (final row in trainerManagers) {
        if (row[0] != null && recipients.add(row[0].toString())) {
          managerCount++;
        }
      }
    }
    // Если менеджер не назначен явно — уведомляем менеджеров центра.
    if (managerCount == 0) {
      final allManagers = await session.execute(
        Sql.named('''
          SELECT ur.user_id
            FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
           WHERE r.name = 'manager'
             AND ur.archived_at IS NULL
             AND r.archived_at IS NULL
        '''),
      );
      for (final row in allManagers) {
        if (row[0] != null) recipients.add(row[0].toString());
      }
    }
    if (recipients.isEmpty) return;

    await notifications.notifyUsers(
      session,
      userIds: recipients,
      type: NotificationType.slotBooking,
      title: 'Запись к тренеру',
      body: '$clientName $action.',
      excludeUserId: clientId,
    );
  }

  /// Не чаще одного изменения записи в час по всем тренерам и слотам.
  Future<void> _ensureCooldown(String clientId, Session session) async {
    final result = await session.execute(
      Sql.named('''
        SELECT created_at FROM client_slot_action_log
         WHERE client_id = CAST(@clientId AS uuid)
           AND action IN ('book', 'waitlist')
           AND created_at > NOW() - INTERVAL '1 hour'
         ORDER BY created_at DESC
         LIMIT 1
      '''),
      parameters: {'clientId': clientId},
    );
    if (result.isNotEmpty) {
      throw const ConflictException(
        'Новую запись можно создать не чаще одного раза в час',
      );
    }
  }

  Future<void> _logAction({
    required String clientId,
    required String slotId,
    required String action,
    required Session session,
  }) async {
    await session.execute(
      Sql.named('''
        INSERT INTO client_slot_action_log (client_id, slot_id, action)
        VALUES (
          CAST(@clientId AS uuid), CAST(@slotId AS uuid), @action
        )
      '''),
      parameters: {'clientId': clientId, 'slotId': slotId, 'action': action},
    );
  }

  Future<Map<String, dynamic>> _slotContext(
    String slotId,
    Session session,
  ) async {
    final result = await session.execute(
      Sql.named('''
        SELECT id, format, capacity_max, is_active, status, archived_at
          FROM training_slots
         WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': slotId},
    );
    if (result.isEmpty) {
      throw const NotFoundException('Слот не найден');
    }
    final slot = result.first.toColumnMap();
    if ((slot['format'] as num?)?.toInt() != 1) {
      throw const ConflictException(
        'Запись доступна только на индивидуальные занятия',
      );
    }
    if (slot['is_active'] != true ||
        (slot['status'] as num?)?.toInt() != 2 ||
        slot['archived_at'] != null) {
      throw const ConflictException('Слот недоступен для записи');
    }
    return slot;
  }

  Future<int> _bookedCount(String slotId, Session session) async {
    final result = await session.execute(
      Sql.named('''
        SELECT COUNT(*)::int FROM training_slot_bookings
         WHERE slot_id = CAST(@slotId AS uuid) AND status = 0
      '''),
      parameters: {'slotId': slotId},
    );
    return (result.first[0] as num).toInt();
  }

  Future<void> _activateBooking(
    String slotId,
    String clientId,
    Session session,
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

  Future<void> _addFutureParticipants(
    String slotId,
    String clientId,
    Session session,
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

  Future<void> _cancelFutureParticipants(
    String slotId,
    String clientId,
    Session session,
  ) async {
    await session.execute(
      Sql.named('''
        UPDATE lesson_participants SET status = 3
         WHERE client_id = CAST(@clientId AS uuid)
           AND lesson_id IN (
             SELECT id FROM lessons
              WHERE training_slot_id = CAST(@slotId AS uuid)
                AND start_plan_at > NOW()
           )
           AND status IN (0, 1)
      '''),
      parameters: {'slotId': slotId, 'clientId': clientId},
    );
  }

  Future<int> _waitlistPosition(
    String slotId,
    String clientId,
    Session session,
  ) async {
    final result = await session.execute(
      Sql.named('''
        SELECT COUNT(*)::int FROM training_slot_waitlist w
         WHERE w.slot_id = CAST(@slotId AS uuid)
           AND w.created_at <= (
             SELECT created_at FROM training_slot_waitlist
              WHERE slot_id = CAST(@slotId AS uuid)
                AND client_id = CAST(@clientId AS uuid)
           )
      '''),
      parameters: {'slotId': slotId, 'clientId': clientId},
    );
    return (result.first[0] as num).toInt();
  }

  Response _json(Object? body, {int status = 200}) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
