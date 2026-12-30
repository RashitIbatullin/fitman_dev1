import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Корпоративные брони слотов под юрлицо.
///
/// MVP резервирует зал (целиком) и/или тренера/инструктора на период.
/// Занятия по брони не создаются, но время учитывается в проверке
/// конфликтов расписания в обе стороны.
class CorporateBookingService {
  CorporateBookingService(
    Database database, {
    TrainingSlotRepository? repository,
    AuditService auditService = const AuditService(),
  }) : _db = database,
       _repository = repository ?? TrainingSlotRepository(database),
       _auditService = auditService;

  final Database _db;
  final TrainingSlotRepository _repository;
  final AuditService _auditService;

  Future<List<CorporateSlotBooking>> list({
    required String partnerCompanyId,
  }) async {
    final conn = await _db.connection;
    final rows = await conn.execute(
      Sql.named('''
        $_select
        WHERE b.partner_company_id = CAST(@companyId AS uuid)
          AND b.archived_at IS NULL
        ORDER BY b.status, b.period_start DESC, b.start_time
      '''),
      parameters: {'companyId': partnerCompanyId},
    );
    return [for (final row in rows) _fromRow(row)];
  }

  Future<CorporateSlotBooking> create(
    CorporateSlotBooking booking,
    AuditContext audit,
  ) async {
    _validate(booking);
    return _db.runTx((session) async {
      await _ensureCompany(session, booking.partnerCompanyId);
      await _validateResources(session, booking);
      await _lockResources(session, booking);
      await _checkConflicts(session, booking);
      final id = await _insert(session, booking, audit.actorId);
      final created = await _load(session, id);
      await _auditService.record(
        session: session,
        tableName: 'corporate_slot_bookings',
        rowPk: id,
        action: 'INSERT',
        context: audit,
        newValues: created.toJson(),
      );
      return created;
    });
  }

  Future<CorporateSlotBooking> update(
    String id,
    CorporateSlotBooking booking,
    AuditContext audit,
  ) async {
    _validate(booking);
    return _db.runTx((session) async {
      final existing = await _load(session, id);
      if (!existing.isActive) {
        throw const ValidationException(
          'Отменённую корпоративную бронь нельзя изменить',
        );
      }
      if (existing.partnerCompanyId != booking.partnerCompanyId) {
        throw const ValidationException(
          'Нельзя перенести бронь в другую компанию',
        );
      }
      await _ensureCompany(session, booking.partnerCompanyId);
      await _validateResources(session, booking);
      await _lockResources(session, booking, previous: existing);
      await _checkConflicts(session, booking, excludeBookingId: id);
      await _update(session, id, booking, audit.actorId);
      final updated = await _load(session, id);
      await _auditService.record(
        session: session,
        tableName: 'corporate_slot_bookings',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: existing.toJson(),
        newValues: updated.toJson(),
      );
      return updated;
    });
  }

  Future<CorporateSlotBooking> cancel(String id, AuditContext audit) async {
    return _db.runTx((session) async {
      final existing = await _load(session, id);
      if (!existing.isActive) return existing;
      await session.execute(
        Sql.named('''
          UPDATE corporate_slot_bookings
          SET status = 2, updated_at = NOW(),
              updated_by = CAST(@userId AS uuid)
          WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': id, 'userId': audit.actorId},
      );
      final updated = await _load(session, id);
      await _auditService.record(
        session: session,
        tableName: 'corporate_slot_bookings',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: existing.toJson(),
        newValues: updated.toJson(),
        reason: 'Корпоративная бронь отменена',
      );
      return updated;
    });
  }

  String get _select => '''
    SELECT b.id, b.partner_company_id, pc.name AS partner_company_name,
           b.room_id, r.name AS room_name,
           b.room_zone_id, rz.name AS room_zone_name,
           b.trainer_id,
           CONCAT_WS(' ', tr.first_name, tr.last_name) AS trainer_name,
           b.instructor_id,
           CONCAT_WS(' ', ins.first_name, ins.last_name) AS instructor_name,
           b.title, b.purpose, b.period_start, b.period_end, b.weekdays,
           EXTRACT(HOUR FROM b.start_time)::int AS start_hour,
           EXTRACT(MINUTE FROM b.start_time)::int AS start_minute,
           b.duration_minutes, b.capacity,
           b.price_per_session::float8 AS price_per_session,
           b.payment_status, b.status, b.notes,
           b.created_at, b.updated_at
    FROM corporate_slot_bookings b
    JOIN partner_companies pc ON pc.id = b.partner_company_id
    LEFT JOIN rooms r ON r.id = b.room_id
    LEFT JOIN room_zones rz ON rz.id = b.room_zone_id
    LEFT JOIN users tr ON tr.id = b.trainer_id
    LEFT JOIN users ins ON ins.id = b.instructor_id
  ''';

  Future<CorporateSlotBooking> _load(Session session, String id) async {
    final rows = await session.execute(
      Sql.named('''
        $_select
        WHERE b.id = CAST(@id AS uuid) AND b.archived_at IS NULL
      '''),
      parameters: {'id': id},
    );
    if (rows.isEmpty) {
      throw const NotFoundException('Корпоративная бронь не найдена');
    }
    return _fromRow(rows.first);
  }

  CorporateSlotBooking _fromRow(ResultRow row) {
    final map = row.toColumnMap();
    return CorporateSlotBooking(
      id: map['id'].toString(),
      partnerCompanyId: map['partner_company_id'].toString(),
      partnerCompanyName: map['partner_company_name']?.toString(),
      roomId: map['room_id']?.toString(),
      roomName: map['room_name']?.toString(),
      roomZoneId: map['room_zone_id']?.toString(),
      roomZoneName: map['room_zone_name']?.toString(),
      trainerId: map['trainer_id']?.toString(),
      trainerName: map['trainer_name']?.toString(),
      instructorId: map['instructor_id']?.toString(),
      instructorName: map['instructor_name']?.toString(),
      title: map['title'].toString(),
      purpose: map['purpose']?.toString(),
      periodStart: map['period_start'] as DateTime,
      periodEnd: map['period_end'] as DateTime,
      weekdays: _parseWeekdays(map['weekdays']),
      startHour: (map['start_hour'] as num).toInt(),
      startMinute: (map['start_minute'] as num).toInt(),
      durationMinutes: (map['duration_minutes'] as num).toInt(),
      capacity: (map['capacity'] as num).toInt(),
      pricePerSession: (map['price_per_session'] as num).toDouble(),
      paymentStatus: (map['payment_status'] as num).toInt(),
      status: (map['status'] as num).toInt(),
      notes: map['notes']?.toString(),
      createdAt: map['created_at'] as DateTime?,
      updatedAt: map['updated_at'] as DateTime?,
    );
  }

  List<int> _parseWeekdays(dynamic raw) {
    if (raw is List) {
      return [
        for (final value in raw)
          if (value is num) value.toInt(),
      ];
    }
    if (raw is String) {
      final text = raw.replaceAll('{', '').replaceAll('}', '');
      return [
        for (final part in text.split(','))
          if (int.tryParse(part.trim()) != null) int.parse(part.trim()),
      ];
    }
    return const [];
  }

  void _validate(CorporateSlotBooking booking) {
    if (booking.title.trim().isEmpty) {
      throw const ValidationException('Укажите название брони');
    }
    if (booking.title.trim().length > 255) {
      throw const ValidationException(
        'Название брони не должно превышать 255 символов',
      );
    }
    if (booking.roomId == null &&
        booking.trainerId == null &&
        booking.instructorId == null) {
      throw const ValidationException(
        'Выберите помещение, тренера или инструктора',
      );
    }
    if (booking.roomZoneId != null && booking.roomId == null) {
      throw const ValidationException('Зона указывается только с помещением');
    }
    final start = DateTime(
      booking.periodStart.year,
      booking.periodStart.month,
      booking.periodStart.day,
    );
    final end = DateTime(
      booking.periodEnd.year,
      booking.periodEnd.month,
      booking.periodEnd.day,
    );
    if (end.isBefore(start)) {
      throw const ValidationException(
        'Дата окончания брони не может быть раньше даты начала',
      );
    }
    if (end.difference(start).inDays > 366) {
      throw const ValidationException(
        'Период брони не должен превышать 366 дней',
      );
    }
    final weekdays = booking.weekdays.toSet();
    if (weekdays.isEmpty || weekdays.any((day) => day < 1 || day > 7)) {
      throw const ValidationException('Выберите дни недели');
    }
    if (booking.startHour < 0 ||
        booking.startHour > 23 ||
        booking.startMinute < 0 ||
        booking.startMinute > 59) {
      throw const ValidationException('Укажите корректное время начала');
    }
    if (booking.durationMinutes < 15 ||
        booking.durationMinutes > 480 ||
        booking.startHour * 60 + booking.startMinute + booking.durationMinutes >
            1440) {
      throw const ValidationException(
        'Длительность брони должна быть от 15 минут и не выходить за сутки',
      );
    }
    if (booking.capacity < 1) {
      throw const ValidationException('Вместимость должна быть не менее 1');
    }
    if (booking.pricePerSession < 0) {
      throw const ValidationException('Стоимость не может быть отрицательной');
    }
    if (!const {
      CorporateBookingPaymentStatus.notRequired,
      CorporateBookingPaymentStatus.paid,
      CorporateBookingPaymentStatus.debt,
    }.contains(booking.paymentStatus)) {
      throw const ValidationException('Некорректный статус оплаты');
    }
    if (_occurrenceDates(booking).isEmpty) {
      throw const ValidationException(
        'В выбранном периоде нет дат по отмеченным дням недели',
      );
    }
  }

  Future<void> _ensureCompany(Session session, String id) async {
    final rows = await session.execute(
      Sql.named('''
        SELECT 1 FROM partner_companies
        WHERE id = CAST(@id AS uuid)
          AND archived_at IS NULL
      '''),
      parameters: {'id': id},
    );
    if (rows.isEmpty) {
      throw const ValidationException(
        'Компания-партнёр не найдена или архивирована',
      );
    }
  }

  Future<void> _validateResources(
    Session session,
    CorporateSlotBooking booking,
  ) async {
    if (booking.roomId != null) {
      final rows = await session.execute(
        Sql.named('''
          SELECT max_capacity, archived_at, is_active
          FROM rooms WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': booking.roomId},
      );
      if (rows.isEmpty) {
        throw const ValidationException('Помещение не найдено');
      }
      final row = rows.first;
      if (row[1] != null || row[2] == false) {
        throw const ValidationException('Помещение архивировано или отключено');
      }
      final maxCapacity = (row[0] as num?)?.toInt();
      if (maxCapacity != null && booking.capacity > maxCapacity) {
        throw ValidationException(
          'Вместимость брони больше вместимости помещения ($maxCapacity)',
        );
      }
    }
    if (booking.roomZoneId != null) {
      final rows = await session.execute(
        Sql.named('''
          SELECT room_id, capacity, archived_at
          FROM room_zones WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': booking.roomZoneId},
      );
      if (rows.isEmpty) {
        throw const ValidationException('Зона помещения не найдена');
      }
      if (rows.first[0].toString() != booking.roomId) {
        throw const ValidationException('Зона не относится к выбранному залу');
      }
      if (rows.first[2] != null) {
        throw const ValidationException('Зона помещения архивирована');
      }
      final capacity = (rows.first[1] as num?)?.toInt();
      if (capacity != null && booking.capacity > capacity) {
        throw ValidationException(
          'Вместимость брони больше вместимости зоны ($capacity)',
        );
      }
    }
    await _ensureStaff(session, booking.trainerId, 'тренер');
    await _ensureStaff(session, booking.instructorId, 'инструктор');
  }

  Future<void> _ensureStaff(
    Session session,
    String? userId,
    String label,
  ) async {
    if (userId == null) return;
    final rows = await session.execute(
      Sql.named('''
        SELECT 1
        FROM users u
        WHERE u.id = CAST(@id AS uuid)
          AND u.archived_at IS NULL
          AND EXISTS (
            SELECT 1
            FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id
              AND r.name IN ('trainer', 'instructor')
          )
      '''),
      parameters: {'id': userId},
    );
    if (rows.isEmpty) {
      throw ValidationException('Выбранный $label не найден или неактивен');
    }
  }

  Future<void> _lockResources(
    Session session,
    CorporateSlotBooking booking, {
    CorporateSlotBooking? previous,
  }) async {
    await _repository.lockScheduleResources(
      session,
      keys: [
        if (previous?.roomId != null) 'room:${previous!.roomId}',
        if (previous?.trainerId != null) 'trainer:${previous!.trainerId}',
        if (previous?.instructorId != null)
          'instructor:${previous!.instructorId}',
        if (booking.roomId != null) 'room:${booking.roomId}',
        if (booking.trainerId != null) 'trainer:${booking.trainerId}',
        if (booking.instructorId != null) 'instructor:${booking.instructorId}',
      ],
    );
  }

  Future<void> _checkConflicts(
    Session session,
    CorporateSlotBooking booking, {
    String? excludeBookingId,
  }) async {
    tzdata.initializeTimeZones();
    final timezone = await _centerTimezone(session);
    final location = tz.getLocation(timezone);
    final slot = {
      'room_id': booking.roomId,
      'room_zone_id': booking.roomZoneId,
      'trainer_id': booking.trainerId,
      'instructor_id': booking.instructorId,
    };
    for (final day in _occurrenceDates(booking)) {
      final start = tz.TZDateTime(
        location,
        day.year,
        day.month,
        day.day,
        booking.startHour,
        booking.startMinute,
      );
      final end = start.add(Duration(minutes: booking.durationMinutes));
      final conflicts = await _repository.findConflicts(
        session,
        slot: slot,
        start: start,
        end: end,
        clientIds: const [],
        excludeCorporateBookingId: excludeBookingId,
      );
      if (conflicts.isNotEmpty) {
        throw ConflictException(_conflictMessage(day, conflicts.first));
      }
    }
  }

  String _conflictMessage(DateTime day, Map<String, dynamic> conflict) {
    final date =
        '${day.day.toString().padLeft(2, '0')}.'
        '${day.month.toString().padLeft(2, '0')}.${day.year}';
    final kind = conflict['kind']?.toString() ?? '';
    switch (kind) {
      case 'corporate_booking':
        final company = conflict['company_name']?.toString();
        final title = conflict['title']?.toString();
        return 'На $date пересекается корпоративная бронь'
            '${title == null || title.isEmpty ? '' : ' «$title»'}'
            '${company == null ? '' : ' компании $company'}';
      case 'trainer':
        return 'На $date тренер уже занят';
      case 'instructor':
        return 'На $date инструктор уже занят';
      case 'room':
      case 'zone':
      case 'room_limit':
      case 'room_capacity':
      case 'zone_capacity':
        return 'На $date помещение уже занято';
      case 'closure':
      case 'room_closure':
      case 'center':
        return 'На $date центр или помещение закрыто';
      default:
        return 'На $date есть конфликт расписания';
    }
  }

  List<DateTime> _occurrenceDates(CorporateSlotBooking booking) {
    final start = DateTime(
      booking.periodStart.year,
      booking.periodStart.month,
      booking.periodStart.day,
    );
    final end = DateTime(
      booking.periodEnd.year,
      booking.periodEnd.month,
      booking.periodEnd.day,
    );
    final days = booking.weekdays.toSet();
    final result = <DateTime>[];
    var cursor = start;
    while (!cursor.isAfter(end) && result.length < 370) {
      if (days.contains(cursor.weekday)) result.add(cursor);
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  Future<String> _centerTimezone(Session session) async {
    final rows = await session.execute(
      Sql.named('''
        SELECT COALESCE(
          (SELECT timezone FROM center_settings LIMIT 1),
          'Asia/Yekaterinburg'
        )
      '''),
    );
    return rows.first[0].toString();
  }

  String _weekdaysParam(CorporateSlotBooking booking) {
    final days = booking.weekdays.toSet().toList()..sort();
    return days.isEmpty ? '{}' : '{${days.join(',')}}';
  }

  String _startTimeParam(CorporateSlotBooking booking) {
    return '${booking.startHour.toString().padLeft(2, '0')}:'
        '${booking.startMinute.toString().padLeft(2, '0')}:00';
  }

  Future<String> _insert(
    Session session,
    CorporateSlotBooking booking,
    String? actorId,
  ) async {
    final rows = await session.execute(
      Sql.named('''
        INSERT INTO corporate_slot_bookings (
          partner_company_id, room_id, room_zone_id, trainer_id,
          instructor_id, title, purpose, period_start, period_end,
          weekdays, start_time, duration_minutes, capacity,
          price_per_session, payment_status, status, notes,
          created_by, updated_by
        ) VALUES (
          CAST(@companyId AS uuid), CAST(@roomId AS uuid),
          CAST(@zoneId AS uuid), CAST(@trainerId AS uuid),
          CAST(@instructorId AS uuid), @title, @purpose,
          CAST(@periodStart AS date), CAST(@periodEnd AS date),
          CAST(@weekdays AS smallint[]), CAST(@startTime AS time),
          @durationMinutes, @capacity, @price, @paymentStatus, 1,
          @notes, CAST(@actorId AS uuid), CAST(@actorId AS uuid)
        )
        RETURNING id
      '''),
      parameters: {
        'companyId': booking.partnerCompanyId,
        'roomId': booking.roomId,
        'zoneId': booking.roomZoneId,
        'trainerId': booking.trainerId,
        'instructorId': booking.instructorId,
        'title': booking.title.trim(),
        'purpose': booking.purpose,
        'periodStart': _dateOnly(booking.periodStart),
        'periodEnd': _dateOnly(booking.periodEnd),
        'weekdays': _weekdaysParam(booking),
        'startTime': _startTimeParam(booking),
        'durationMinutes': booking.durationMinutes,
        'capacity': booking.capacity,
        'price': booking.pricePerSession,
        'paymentStatus': booking.paymentStatus,
        'notes': booking.notes,
        'actorId': actorId,
      },
    );
    return rows.first[0].toString();
  }

  Future<void> _update(
    Session session,
    String id,
    CorporateSlotBooking booking,
    String? actorId,
  ) async {
    await session.execute(
      Sql.named('''
        UPDATE corporate_slot_bookings
        SET room_id = CAST(@roomId AS uuid),
            room_zone_id = CAST(@zoneId AS uuid),
            trainer_id = CAST(@trainerId AS uuid),
            instructor_id = CAST(@instructorId AS uuid),
            title = @title,
            purpose = @purpose,
            period_start = CAST(@periodStart AS date),
            period_end = CAST(@periodEnd AS date),
            weekdays = CAST(@weekdays AS smallint[]),
            start_time = CAST(@startTime AS time),
            duration_minutes = @durationMinutes,
            capacity = @capacity,
            price_per_session = @price,
            payment_status = @paymentStatus,
            status = 1,
            notes = @notes,
            updated_at = NOW(),
            updated_by = CAST(@actorId AS uuid)
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {
        'id': id,
        'roomId': booking.roomId,
        'zoneId': booking.roomZoneId,
        'trainerId': booking.trainerId,
        'instructorId': booking.instructorId,
        'title': booking.title.trim(),
        'purpose': booking.purpose,
        'periodStart': _dateOnly(booking.periodStart),
        'periodEnd': _dateOnly(booking.periodEnd),
        'weekdays': _weekdaysParam(booking),
        'startTime': _startTimeParam(booking),
        'durationMinutes': booking.durationMinutes,
        'capacity': booking.capacity,
        'price': booking.pricePerSession,
        'paymentStatus': booking.paymentStatus,
        'notes': booking.notes,
        'actorId': actorId,
      },
    );
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
