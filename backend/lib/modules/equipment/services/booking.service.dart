import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/equipment/repositories/equipment_booking.repository.dart';
import 'package:fitman_common/modules/equipment/booking/booking_status.enum.dart';
import 'package:fitman_common/modules/equipment/booking/equipment_booking.model.dart';
import 'package:postgres/postgres.dart';

/// Бронирование оборудования: доступность, очередь и блокировка на ТО.
abstract class BookingService {
  Future<List<EquipmentBooking>> getAll({String? equipmentItemId});
  Future<EquipmentBooking> getById(String id);

  Future<EquipmentBookingAvailability> checkAvailability({
    required String equipmentItemId,
    required DateTime startTime,
    required DateTime endTime,
    String? excludeBookingId,
  });

  Future<EquipmentBooking> create(
    EquipmentBooking booking, {
    bool allowQueue = false,
    required AuditContext audit,
  });

  Future<EquipmentBooking> update(
    EquipmentBooking booking, {
    bool allowQueue = false,
    required AuditContext audit,
  });

  Future<EquipmentBooking> cancel(String id, {required AuditContext audit});

  Future<EquipmentBooking> complete(String id, {required AuditContext audit});
}

class BookingServiceImpl implements BookingService {
  BookingServiceImpl(
    this._bookingRepository,
    this._db, {
    AuditService auditService = const AuditService(),
  }) : _auditService = auditService;

  final EquipmentBookingRepository _bookingRepository;
  final Database _db;
  final AuditService _auditService;

  @override
  Future<List<EquipmentBooking>> getAll({String? equipmentItemId}) {
    return _bookingRepository.getAll(equipmentItemId: equipmentItemId);
  }

  @override
  Future<EquipmentBooking> getById(String id) async {
    final booking = await _bookingRepository.getById(id);
    if (booking == null) {
      throw const NotFoundException('Бронь оборудования не найдена');
    }
    return booking;
  }

  @override
  Future<EquipmentBookingAvailability> checkAvailability({
    required String equipmentItemId,
    required DateTime startTime,
    required DateTime endTime,
    String? excludeBookingId,
  }) async {
    _validatePeriod(startTime, endTime);
    final conn = await _db.connection;
    return _checkAvailability(
      conn,
      equipmentItemId: equipmentItemId,
      startTime: startTime,
      endTime: endTime,
      excludeBookingId: excludeBookingId,
    );
  }

  Future<EquipmentBookingAvailability> _checkAvailability(
    Session session, {
    required String equipmentItemId,
    required DateTime startTime,
    required DateTime endTime,
    String? excludeBookingId,
  }) async {
    final reasons = <String>[];
    final item = await _bookingRepository.getItem(
      equipmentItemId,
      session: session,
    );
    if (item == null) {
      return EquipmentBookingAvailability(
        available: false,
        canQueue: false,
        reasons: const ['Оборудование не найдено'],
      );
    }
    if (item['archived_at'] != null) {
      reasons.add('Оборудование архивировано');
    }
    if (item['bookable'] != true) {
      reasons.add('Оборудование не предназначено для бронирования');
    }
    final itemStatus = (item['status'] as num?)?.toInt() ?? 0;
    if (itemStatus == 3) {
      reasons.add('Оборудование находится на техническом обслуживании');
    } else if (itemStatus == 4) {
      reasons.add('Оборудование неисправно');
    } else if (itemStatus == 5) {
      reasons.add('Оборудование находится на складе');
    }

    final maintenance = await _bookingRepository.findMaintenanceConflicts(
      equipmentItemId: equipmentItemId,
      start: startTime,
      end: endTime,
      session: session,
    );
    if (maintenance.isNotEmpty) {
      reasons.add('На выбранный период действует техническое обслуживание');
    }

    final conflicts = await _bookingRepository.findActiveConflicts(
      equipmentItemId: equipmentItemId,
      start: startTime,
      end: endTime,
      excludeBookingId: excludeBookingId,
      session: session,
    );
    return EquipmentBookingAvailability(
      available: reasons.isEmpty && conflicts.isEmpty,
      canQueue: reasons.isEmpty && conflicts.isNotEmpty,
      reasons: reasons,
      conflicts: conflicts,
    );
  }

  @override
  Future<EquipmentBooking> create(
    EquipmentBooking booking, {
    bool allowQueue = false,
    required AuditContext audit,
  }) async {
    _validateBooking(booking);
    return _db.runTx((session) async {
      final availability = await _checkAvailability(
        session,
        equipmentItemId: booking.equipmentItemId,
        startTime: booking.startTime,
        endTime: booking.endTime,
      );
      final status = _statusForCreate(availability, allowQueue);
      final toCreate = booking.copyWith(
        status: status,
        bookedById: booking.bookedById.isEmpty
            ? (audit.actorId ?? '')
            : booking.bookedById,
      );
      final created = await _bookingRepository.create(
        toCreate,
        actorId: audit.actorId,
        session: session,
      );
      await _auditService.record(
        session: session,
        tableName: 'equipment_bookings',
        rowPk: created.id,
        action: 'INSERT',
        context: audit,
        newValues: created.toJson(),
      );
      if (status == BookingStatus.confirmed) {
        await _promoteQueue(
          session,
          equipmentItemId: booking.equipmentItemId,
          audit: audit,
        );
      }
      return created;
    });
  }

  BookingStatus _statusForCreate(
    EquipmentBookingAvailability availability,
    bool allowQueue,
  ) {
    if (availability.available) return BookingStatus.confirmed;
    if (allowQueue && availability.canQueue) return BookingStatus.queued;
    throw ConflictException(_availabilityMessage(availability));
  }

  @override
  Future<EquipmentBooking> update(
    EquipmentBooking booking, {
    bool allowQueue = false,
    required AuditContext audit,
  }) async {
    _validateBooking(booking);
    return _db.runTx((session) async {
      final existing = await _bookingRepository.getById(
        booking.id,
        session: session,
      );
      if (existing == null) {
        throw const NotFoundException('Бронь оборудования не найдена');
      }
      if (existing.status == BookingStatus.cancelled ||
          existing.status == BookingStatus.completed) {
        throw const ValidationException(
          'Завершённую или отменённую бронь нельзя изменить',
        );
      }
      if (existing.equipmentItemId != booking.equipmentItemId) {
        throw const ValidationException(
          'Нельзя перенести бронь на другой экземпляр оборудования',
        );
      }
      final availability = await _checkAvailability(
        session,
        equipmentItemId: booking.equipmentItemId,
        startTime: booking.startTime,
        endTime: booking.endTime,
        excludeBookingId: booking.id,
      );
      final BookingStatus status;
      if (availability.available) {
        status = existing.status == BookingStatus.queued
            ? BookingStatus.confirmed
            : existing.status;
      } else if (availability.canQueue &&
          (existing.status == BookingStatus.queued || allowQueue)) {
        status = BookingStatus.queued;
      } else {
        throw ConflictException(_availabilityMessage(availability));
      }
      final updated = await _bookingRepository.update(
        booking.copyWith(status: status, bookedById: existing.bookedById),
        actorId: audit.actorId,
        session: session,
      );
      await _auditService.record(
        session: session,
        tableName: 'equipment_bookings',
        rowPk: updated.id,
        action: 'UPDATE',
        context: audit,
        oldValues: existing.toJson(),
        newValues: updated.toJson(),
      );
      if (status == BookingStatus.confirmed) {
        await _promoteQueue(
          session,
          equipmentItemId: booking.equipmentItemId,
          audit: audit,
        );
      }
      return updated;
    });
  }

  @override
  Future<EquipmentBooking> cancel(
    String id, {
    required AuditContext audit,
  }) async {
    return _changeStatus(
      id,
      target: BookingStatus.cancelled,
      audit: audit,
      reason: 'Бронь оборудования отменена',
    );
  }

  @override
  Future<EquipmentBooking> complete(
    String id, {
    required AuditContext audit,
  }) async {
    return _changeStatus(
      id,
      target: BookingStatus.completed,
      audit: audit,
      reason: 'Бронь оборудования завершена',
    );
  }

  Future<EquipmentBooking> _changeStatus(
    String id, {
    required BookingStatus target,
    required AuditContext audit,
    required String reason,
  }) async {
    return _db.runTx((session) async {
      final existing = await _bookingRepository.getById(id, session: session);
      if (existing == null) {
        throw const NotFoundException('Бронь оборудования не найдена');
      }
      if (existing.status == target) return existing;
      if (existing.status == BookingStatus.completed ||
          existing.status == BookingStatus.cancelled) {
        throw const ValidationException(
          'Завершённую или отменённую бронь нельзя изменить',
        );
      }
      await _bookingRepository.setStatus(
        id,
        target,
        actorId: audit.actorId,
        session: session,
      );
      final updated = await _bookingRepository.getById(id, session: session);
      if (updated == null) {
        throw const NotFoundException('Бронь оборудования не найдена');
      }
      await _auditService.record(
        session: session,
        tableName: 'equipment_bookings',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: existing.toJson(),
        newValues: updated.toJson(),
        reason: reason,
      );
      await _promoteQueue(
        session,
        equipmentItemId: existing.equipmentItemId,
        audit: audit,
      );
      return updated;
    });
  }

  /// После освобождения времени проверяет очередь и подтверждает
  /// первые брони, для которых период снова свободен.
  Future<void> _promoteQueue(
    Session session, {
    required String equipmentItemId,
    required AuditContext audit,
  }) async {
    final queued = await _bookingRepository.getQueued(
      equipmentItemId: equipmentItemId,
      session: session,
    );
    if (queued.isEmpty) return;
    final now = DateTime.now();
    for (final booking in queued) {
      if (booking.endTime.isBefore(now)) continue;
      final availability = await _checkAvailability(
        session,
        equipmentItemId: equipmentItemId,
        startTime: booking.startTime,
        endTime: booking.endTime,
        excludeBookingId: booking.id,
      );
      if (availability.available) {
        await _bookingRepository.setStatus(
          booking.id,
          BookingStatus.confirmed,
          actorId: audit.actorId,
          session: session,
        );
        final promoted = await _bookingRepository.getById(
          booking.id,
          session: session,
        );
        if (promoted != null) {
          await _auditService.record(
            session: session,
            tableName: 'equipment_bookings',
            rowPk: booking.id,
            action: 'UPDATE',
            context: audit,
            oldValues: booking.toJson(),
            newValues: promoted.toJson(),
            reason: 'Бронь переведена из очереди',
          );
        }
      } else if (availability.reasons.isNotEmpty) {
        // Оборудование закрыто для брони целиком (ТО, архив, неисправность):
        // остальные ожидающие тоже подтвердить нельзя.
        break;
      }
    }
  }

  void _validateBooking(EquipmentBooking booking) {
    _validatePeriod(booking.startTime, booking.endTime);
    if (booking.equipmentItemId.trim().isEmpty) {
      throw const ValidationException('Не выбрано оборудование');
    }
    if (booking.bookedById.trim().isEmpty) {
      throw const ValidationException('Не указан автор брони');
    }
    if (booking.purpose.trim().isEmpty) {
      throw const ValidationException('Укажите цель бронирования');
    }
    if (booking.purpose.trim().length > 255) {
      throw const ValidationException(
        'Цель бронирования не должна превышать 255 символов',
      );
    }
  }

  void _validatePeriod(DateTime startTime, DateTime endTime) {
    if (!endTime.isAfter(startTime)) {
      throw const ValidationException(
        'Окончание брони должно быть позже начала',
      );
    }
    if (!endTime.isAfter(DateTime.now())) {
      throw const ValidationException('Нельзя бронировать прошедшее время');
    }
  }

  String _availabilityMessage(EquipmentBookingAvailability availability) {
    if (availability.reasons.isNotEmpty) {
      return availability.reasons.join('; ');
    }
    return 'Выбранное время уже занято. Можно встать в очередь.';
  }
}
