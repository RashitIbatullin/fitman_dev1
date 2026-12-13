import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/equipment/repositories/equipment_item.repository.dart';
import 'package:fitman_backend/modules/rooms/repositories/room_repository.dart';
import 'package:fitman_backend/modules/rooms/repositories/room_zone_repository.dart';
import 'package:fitman_backend/modules/rooms/repositories/room_zone_inventory_repository.dart';
import 'package:fitman_common/modules/rooms/room_model.dart';
import 'package:fitman_common/modules/rooms/room_zone.model.dart';
import 'package:fitman_common/modules/rooms/room_zone_inventory.model.dart';
import 'package:fitman_common/modules/rooms/room_zone_inventory_check.model.dart';

import 'package:fitman_backend/services/photo_service.dart';
import 'package:postgres/postgres.dart';

class RoomService {
  RoomService(
    this._roomRepository,
    this._roomZoneRepository,
    this._equipmentItemRepository,
    this._auditService,
    Database database, {
    RoomZoneInventoryRepository? inventoryRepository,
  }) : _database = database,
       _inventoryRepository =
           inventoryRepository ?? RoomZoneInventoryRepositoryImpl(database);

  final RoomRepository _roomRepository;
  final RoomZoneRepository _roomZoneRepository;
  final EquipmentItemRepository _equipmentItemRepository;
  final RoomZoneInventoryRepository _inventoryRepository;
  final AuditService _auditService;
  final Database _database;
  final PhotoService _photoService = PhotoService();

  Future<List<Room>> getRooms({bool? isArchived, bool? isActive}) {
    return _roomRepository.getAll(isArchived: isArchived, isActive: isActive);
  }

  Future<Room?> getById(String id) {
    return _roomRepository.getById(id);
  }

  /// Загрузка всех залов центра за период.
  Future<Map<String, dynamic>> getCenterTimeline(
    DateTime from,
    int days,
  ) async {
    final rooms = (await _roomRepository.getAll(
      isArchived: false,
    )).where((room) => room.isActive && room.isLoadTracked).toList();
    final conn = await _database.connection;
    final fromText = from.toIso8601String().substring(0, 10);
    final lessons = await conn.execute(
      Sql.named('''
        SELECT l.room_id, l.start_plan_at, l.finish_plan_at,
               (SELECT COUNT(*)::int FROM lesson_participants lp
                 WHERE lp.lesson_id = l.id AND lp.status <> 3) AS participants
        FROM lessons l
        WHERE l.room_id IS NOT NULL
          AND l.archived_at IS NULL AND COALESCE(l.complete, 0) <> 2
          AND (l.start_plan_at AT TIME ZONE
                COALESCE((SELECT timezone FROM center_settings LIMIT 1),
                         'Asia/Yekaterinburg'))::date
              >= CAST(@from AS date)
          AND (l.start_plan_at AT TIME ZONE
                COALESCE((SELECT timezone FROM center_settings LIMIT 1),
                         'Asia/Yekaterinburg'))::date
              < CAST(@from AS date) + CAST(@days AS integer)
        ORDER BY l.start_plan_at
      '''),
      parameters: {'from': fromText, 'days': days},
    );
    return {
      'from': fromText,
      'days': days,
      'rooms': [
        for (final room in rooms)
          {
            'id': room.id,
            'name': room.name,
            'capacity': room.maxCapacity,
            'max_occupancy_percent': room.maxOccupancyPercent,
          },
      ],
      'lessons': [
        for (final row in lessons)
          {
            'room_id': row[0].toString(),
            'start_at': (row[1] as DateTime).toUtc().toIso8601String(),
            'finish_at': (row[2] as DateTime).toUtc().toIso8601String(),
            'participants': (row[3] as num?)?.toInt() ?? 0,
          },
      ],
    };
  }

  /// Загрузка зала на один день: занятия, зоны и часы работы.
  Future<Map<String, dynamic>> getTimeline(String roomId, DateTime date) async {
    final room = await _roomRepository.getById(roomId);
    if (room == null) {
      throw const NotFoundException('Помещение не найдено');
    }
    final zones = await _roomZoneRepository.getByRoom(roomId);
    final conn = await _database.connection;
    final day = date.weekday;
    final schedule = await conn.execute(
      Sql.named('''
        SELECT is_working_day,
               substring(open_time::text, 1, 5) AS open_time,
               substring(close_time::text, 1, 5) AS close_time
        FROM room_schedules
        WHERE room_id = CAST(@roomId AS uuid) AND day_of_week = @day
        LIMIT 1
      '''),
      parameters: {'roomId': roomId, 'day': day},
    );
    final lessons = await conn.execute(
      Sql.named('''
        SELECT l.id, l.start_plan_at, l.finish_plan_at, l.format,
               l.room_zone_id, rz.name AS zone_name,
               COALESCE(tpt.name, g.name, 'Занятие') AS title,
               NULLIF(TRIM(COALESCE(tr.first_name, '') || ' ' ||
                           COALESCE(tr.last_name, '')), '') AS trainer_name,
               NULLIF(TRIM(COALESCE(cl.first_name, '') || ' ' ||
                           COALESCE(cl.last_name, '')), '') AS client_name,
               g.name AS group_name,
               (SELECT COUNT(*)::int FROM lesson_participants lp
                 WHERE lp.lesson_id = l.id AND lp.status <> 3) AS participants
        FROM lessons l
        LEFT JOIN client_training_plans ctp ON ctp.id = l.client_training_plan_id
        LEFT JOIN training_plan_templates tpt ON tpt.id = ctp.training_plan_template_id
        LEFT JOIN training_groups g ON g.id = l.group_id
        LEFT JOIN room_zones rz ON rz.id = l.room_zone_id
        LEFT JOIN users tr ON tr.id = l.trainer_id
        LEFT JOIN users cl ON cl.id = l.client_id
        WHERE l.room_id = CAST(@roomId AS uuid)
          AND l.archived_at IS NULL AND COALESCE(l.complete, 0) <> 2
          AND (l.start_plan_at AT TIME ZONE
                COALESCE((SELECT timezone FROM center_settings LIMIT 1),
                         'Asia/Yekaterinburg'))::date
              = CAST(@date AS date)
        ORDER BY l.start_plan_at
      '''),
      parameters: {
        'roomId': roomId,
        'date': date.toIso8601String().substring(0, 10),
      },
    );
    final scheduleRow = schedule.isEmpty ? null : schedule.first.toColumnMap();
    return {
      'room_id': roomId,
      'room_name': room.name,
      'date': date.toIso8601String().substring(0, 10),
      'max_capacity': room.maxCapacity,
      'max_occupancy_percent': room.maxOccupancyPercent,
      'is_working_day': scheduleRow?['is_working_day'] ?? true,
      'open_time': scheduleRow?['open_time']?.toString() ?? '08:00',
      'close_time': scheduleRow?['close_time']?.toString() ?? '22:00',
      'zones': [
        for (final zone in zones)
          {'id': zone.id, 'name': zone.name, 'capacity': zone.capacity},
      ],
      'lessons': [
        for (final row in lessons)
          {
            'id': row[0].toString(),
            'start_at': (row[1] as DateTime).toUtc().toIso8601String(),
            'finish_at': (row[2] as DateTime).toUtc().toIso8601String(),
            'format': (row[3] as num?)?.toInt() ?? 1,
            'zone_id': row[4]?.toString(),
            'zone_name': row[5]?.toString(),
            'title': row[6]?.toString() ?? 'Занятие',
            'trainer_name': row[7]?.toString(),
            'client_name': row[8]?.toString(),
            'group_name': row[9]?.toString(),
            'participants': (row[10] as num?)?.toInt() ?? 0,
          },
      ],
    };
  }

  Future<Room> createRoom(Room room, {required AuditContext audit}) {
    _validateRoom(room);
    return _database.runTx((session) async {
      final created = await _roomRepository.create(
        room,
        createdBy: audit.actorId,
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'rooms',
        rowPk: created.id,
        action: 'INSERT',
        context: audit,
        newValues: created.toJson(),
      );

      return created;
    });
  }

  Future<Room> updateRoom(String id, Room room, {required AuditContext audit}) {
    _validateRoom(room);
    return _database.runTx((session) async {
      final oldRoom = await _roomRepository.getById(id, session: session);
      if (oldRoom == null) {
        throw const NotFoundException('Помещение не найдено');
      }

      // При архивации проверяем, что в помещении нет активного оборудования.
      if (room.archivedAt != null) {
        final equipmentInRoom = await _equipmentItemRepository.getByRoomId(
          id,
          includeArchived: false,
          session: session,
        );
        if (equipmentInRoom.isNotEmpty) {
          throw const ConflictException(
            'Нельзя архивировать помещение, в котором есть активное оборудование.',
          );
        }
      }

      final updated = await _roomRepository.update(id, room, session: session);

      final action = _updateAction(oldRoom, updated);
      await _auditService.record(
        session: session,
        tableName: 'rooms',
        rowPk: id,
        action: action,
        context: audit,
        oldValues: oldRoom.toJson(),
        newValues: updated.toJson(),
        reason: action == 'ARCHIVE' ? updated.archivedReason : null,
      );

      return updated;
    });
  }

  Future<void> archiveRoom(
    String id,
    String userId, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final oldRoom = await _roomRepository.getById(id, session: session);
      if (oldRoom == null) {
        throw const NotFoundException('Помещение не найдено');
      }

      await _roomRepository.archive(id, userId, session: session);
      final updated = await _roomRepository.getById(id, session: session);

      await _auditService.record(
        session: session,
        tableName: 'rooms',
        rowPk: id,
        action: 'ARCHIVE',
        context: audit,
        oldValues: oldRoom.toJson(),
        newValues: updated?.toJson(),
        reason: updated?.archivedReason,
      );
    });
  }

  Future<String> uploadPhoto({
    required String roomId,
    required String fileName,
    required List<int> fileBytes,
    required AuditContext audit,
  }) async {
    late String publicUrl;

    await _database.runTx((session) async {
      final oldRoom = await _roomRepository.getById(roomId, session: session);
      if (oldRoom == null) {
        throw const NotFoundException('Помещение не найдено');
      }

      publicUrl = await _photoService.savePhoto(
        subDirectory: 'room_photos',
        fileName: fileName,
        fileBytes: fileBytes,
      );
      await _roomRepository.addPhotoUrl(roomId, publicUrl, session: session);

      final updated = await _roomRepository.getById(roomId, session: session);
      await _auditService.record(
        session: session,
        tableName: 'rooms',
        rowPk: roomId,
        action: 'UPDATE',
        context: audit,
        oldValues: oldRoom.toJson(),
        newValues: updated?.toJson(),
      );
    });

    return publicUrl;
  }

  Future<void> removeRoomPhoto(
    String roomId,
    String photoUrl, {
    required AuditContext audit,
  }) async {
    await _database.runTx((session) async {
      final oldRoom = await _roomRepository.getById(roomId, session: session);
      if (oldRoom == null) {
        throw const NotFoundException('Помещение не найдено');
      }

      await _roomRepository.removePhotoUrl(roomId, photoUrl, session: session);

      final updated = await _roomRepository.getById(roomId, session: session);
      await _auditService.record(
        session: session,
        tableName: 'rooms',
        rowPk: roomId,
        action: 'UPDATE',
        context: audit,
        oldValues: oldRoom.toJson(),
        newValues: updated?.toJson(),
      );
    });

    await _photoService.deletePhotoFile(photoUrl);
  }

  // ---------------------------------------------------------------------------
  // Зоны зала
  // ---------------------------------------------------------------------------

  Future<List<RoomZone>> getZones(
    String roomId, {
    bool includeArchived = false,
  }) {
    return _roomZoneRepository.getByRoom(
      roomId,
      includeArchived: includeArchived,
    );
  }

  Future<RoomZone> createZone(
    String roomId,
    RoomZone zone, {
    required AuditContext audit,
  }) {
    _validateZone(zone);
    return _database.runTx((session) async {
      final room = await _roomRepository.getById(roomId, session: session);
      if (room == null) {
        throw const NotFoundException('Помещение не найдено');
      }

      final created = await _roomZoneRepository.create(
        zone.copyWith(roomId: roomId),
        createdBy: audit.actorId,
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'room_zones',
        rowPk: created.id,
        action: 'INSERT',
        context: audit,
        newValues: created.toJson(),
      );

      return created;
    });
  }

  Future<RoomZone> updateZone(
    String roomId,
    String zoneId,
    RoomZone zone, {
    required AuditContext audit,
  }) {
    _validateZone(zone);
    return _database.runTx((session) async {
      final oldZone = await _roomZoneRepository.getById(
        zoneId,
        session: session,
      );
      if (oldZone == null || oldZone.roomId != roomId) {
        throw const NotFoundException('Зона не найдена');
      }

      final updated = await _roomZoneRepository.update(
        zoneId,
        zone.copyWith(roomId: roomId),
        updatedBy: audit.actorId,
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'room_zones',
        rowPk: zoneId,
        action: 'UPDATE',
        context: audit,
        oldValues: oldZone.toJson(),
        newValues: updated.toJson(),
      );

      return updated;
    });
  }

  /// Инвентарь зала целиком (для помещений без зон).
  Future<List<RoomZoneInventory>> getRoomInventory(String roomId) async {
    await _requireRoom(roomId);
    return _inventoryRepository.getByRoom(roomId);
  }

  Future<RoomZoneInventory> saveRoomInventory(
    String roomId,
    String equipmentTypeId,
    int quantity,
    String? notes, {
    required AuditContext audit,
  }) {
    if (quantity < 0 || quantity > 100000) {
      throw const ValidationException('Количество должно быть от 0 до 100000');
    }
    return _database.runTx((session) async {
      await _requireRoom(roomId, session: session);
      final old = await _inventoryRepository.findByRoomType(
        roomId,
        equipmentTypeId,
        session: session,
      );
      final saved = await _inventoryRepository.upsert(
        roomId: roomId,
        equipmentTypeId: equipmentTypeId,
        quantity: quantity,
        notes: notes,
        userId: audit.actorId,
        session: session,
      );
      await _auditService.record(
        session: session,
        tableName: 'room_zone_inventory',
        rowPk: saved.id,
        action: old == null ? 'INSERT' : 'UPDATE',
        context: audit,
        oldValues: old?.toJson(),
        newValues: saved.toJson(),
      );
      return saved;
    });
  }

  Future<void> deleteRoomInventory(
    String roomId,
    String inventoryId, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      await _requireRoom(roomId, session: session);
      final old = await _inventoryRepository.getById(
        inventoryId,
        session: session,
      );
      if (old == null || old.roomId != roomId) {
        throw const NotFoundException('Инвентарь не найден');
      }
      await _inventoryRepository.delete(inventoryId, session: session);
      await _auditService.record(
        session: session,
        tableName: 'room_zone_inventory',
        rowPk: inventoryId,
        action: 'DELETE',
        context: audit,
        oldValues: old.toJson(),
      );
    });
  }

  Future<List<RoomZoneInventoryCheck>> getRoomInventoryChecks(
    String roomId,
  ) async {
    await _requireRoom(roomId);
    return _inventoryRepository.getRoomChecks(roomId);
  }

  Future<RoomZoneInventoryCheck> checkRoomInventory(
    String roomId, {
    required List<RoomZoneInventoryCheckItem> items,
    String? notes,
    required AuditContext audit,
  }) {
    if (items.isEmpty) {
      throw const ValidationException('Нет строк для проверки');
    }
    return _database.runTx((session) async {
      await _requireRoom(roomId, session: session);
      final inventory = await _inventoryRepository.getByRoom(
        roomId,
        session: session,
      );
      if (inventory.isEmpty) {
        throw const ValidationException('В зале нет инвентаря для проверки');
      }
      final byType = {for (final item in inventory) item.equipmentTypeId: item};
      final checkedItems = <RoomZoneInventoryCheckItem>[];
      for (final input in items) {
        final current = byType[input.equipmentTypeId];
        if (current == null) {
          throw const ValidationException('В зале нет такого типа инвентаря');
        }
        if (input.actualQuantity < 0) {
          throw const ValidationException(
            'Фактическое количество не может быть отрицательным',
          );
        }
        checkedItems.add(
          RoomZoneInventoryCheckItem(
            equipmentTypeId: input.equipmentTypeId,
            equipmentTypeName: current.equipmentTypeName,
            expectedQuantity: current.quantity,
            actualQuantity: input.actualQuantity,
            notes: input.notes,
          ),
        );
      }
      final checkId = await _inventoryRepository.insertCheck(
        roomId: roomId,
        userId: audit.actorId,
        notes: notes,
        items: checkedItems,
        session: session,
      );
      for (final item in checkedItems) {
        final current = byType[item.equipmentTypeId]!;
        if (current.quantity == item.actualQuantity) continue;
        await _inventoryRepository.update(
          id: current.id,
          quantity: item.actualQuantity,
          notes: current.notes,
          userId: audit.actorId,
          session: session,
        );
        await _auditService.record(
          session: session,
          tableName: 'room_zone_inventory',
          rowPk: current.id,
          action: 'UPDATE',
          context: audit,
          oldValues: current.toJson(),
          newValues: current.copyWith(quantity: item.actualQuantity).toJson(),
        );
      }
      final checks = await _inventoryRepository.getRoomChecks(
        roomId,
        session: session,
      );
      RoomZoneInventoryCheck? check;
      for (final item in checks) {
        if (item.id == checkId) {
          check = item;
          break;
        }
      }
      if (check == null) {
        throw const NotFoundException('Проверка не найдена');
      }
      await _auditService.record(
        session: session,
        tableName: 'room_zone_inventory_checks',
        rowPk: checkId,
        action: 'INSERT',
        context: audit,
        newValues: check.toJson(),
      );
      return check;
    });
  }

  Future<void> _requireRoom(String roomId, {Session? session}) async {
    final room = await _roomRepository.getById(roomId, session: session);
    if (room == null) {
      throw const NotFoundException('Помещение не найдено');
    }
  }

  Future<List<RoomZoneInventoryCheck>> getZoneInventoryChecks(
    String roomId,
    String zoneId,
  ) async {
    final zone = await _roomZoneRepository.getById(zoneId);
    if (zone == null || zone.roomId != roomId) {
      throw const NotFoundException('Зона не найдена');
    }
    return _inventoryRepository.getChecks(zoneId);
  }

  Future<RoomZoneInventoryCheck> checkZoneInventory(
    String roomId,
    String zoneId, {
    required List<RoomZoneInventoryCheckItem> items,
    String? notes,
    required AuditContext audit,
  }) {
    if (items.isEmpty) {
      throw const ValidationException('Нет строк для проверки');
    }
    return _database.runTx((session) async {
      final zone = await _roomZoneRepository.getById(zoneId, session: session);
      if (zone == null || zone.roomId != roomId) {
        throw const NotFoundException('Зона не найдена');
      }
      final inventory = await _inventoryRepository.getByZone(
        zoneId,
        session: session,
      );
      if (inventory.isEmpty) {
        throw const ValidationException('В зоне нет инвентаря для проверки');
      }
      final byType = {for (final item in inventory) item.equipmentTypeId: item};
      final checkedItems = <RoomZoneInventoryCheckItem>[];
      for (final input in items) {
        final current = byType[input.equipmentTypeId];
        if (current == null) {
          throw const ValidationException('В зоне нет такого типа инвентаря');
        }
        if (input.actualQuantity < 0) {
          throw const ValidationException(
            'Фактическое количество не может быть отрицательным',
          );
        }
        checkedItems.add(
          RoomZoneInventoryCheckItem(
            equipmentTypeId: input.equipmentTypeId,
            equipmentTypeName: current.equipmentTypeName,
            expectedQuantity: current.quantity,
            actualQuantity: input.actualQuantity,
            notes: input.notes,
          ),
        );
      }

      final checkId = await _inventoryRepository.insertCheck(
        zoneId: zoneId,
        userId: audit.actorId,
        notes: notes,
        items: checkedItems,
        session: session,
      );

      for (final item in checkedItems) {
        final current = byType[item.equipmentTypeId]!;
        if (current.quantity == item.actualQuantity) continue;
        await _inventoryRepository.update(
          id: current.id,
          quantity: item.actualQuantity,
          notes: current.notes,
          userId: audit.actorId,
          session: session,
        );
        await _auditService.record(
          session: session,
          tableName: 'room_zone_inventory',
          rowPk: current.id,
          action: 'UPDATE',
          context: audit,
          oldValues: current.toJson(),
          newValues: current.copyWith(quantity: item.actualQuantity).toJson(),
        );
      }

      final checks = await _inventoryRepository.getChecks(
        zoneId,
        session: session,
      );
      RoomZoneInventoryCheck? check;
      for (final item in checks) {
        if (item.id == checkId) {
          check = item;
          break;
        }
      }
      if (check == null) {
        throw const NotFoundException('Проверка не найдена');
      }
      await _auditService.record(
        session: session,
        tableName: 'room_zone_inventory_checks',
        rowPk: checkId,
        action: 'INSERT',
        context: audit,
        newValues: check.toJson(),
      );
      return check;
    });
  }

  Future<List<RoomZoneInventory>> getZoneInventory(
    String roomId,
    String zoneId,
  ) async {
    final zone = await _roomZoneRepository.getById(zoneId);
    if (zone == null || zone.roomId != roomId) {
      throw const NotFoundException('Зона не найдена');
    }
    return _inventoryRepository.getByZone(zoneId);
  }

  Future<RoomZoneInventory> saveZoneInventory(
    String roomId,
    String zoneId,
    String equipmentTypeId,
    int quantity,
    String? notes, {
    required AuditContext audit,
  }) {
    if (quantity < 0 || quantity > 100000) {
      throw const ValidationException('Количество должно быть от 0 до 100000');
    }
    return _database.runTx((session) async {
      final zone = await _roomZoneRepository.getById(zoneId, session: session);
      if (zone == null || zone.roomId != roomId) {
        throw const NotFoundException('Зона не найдена');
      }
      final old = await _inventoryRepository.findByType(
        zoneId,
        equipmentTypeId,
        session: session,
      );
      final saved = await _inventoryRepository.upsert(
        zoneId: zoneId,
        equipmentTypeId: equipmentTypeId,
        quantity: quantity,
        notes: notes,
        userId: audit.actorId,
        session: session,
      );
      await _auditService.record(
        session: session,
        tableName: 'room_zone_inventory',
        rowPk: saved.id,
        action: old == null ? 'INSERT' : 'UPDATE',
        context: audit,
        oldValues: old?.toJson(),
        newValues: saved.toJson(),
      );
      return saved;
    });
  }

  Future<void> deleteZoneInventory(
    String roomId,
    String zoneId,
    String inventoryId, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final zone = await _roomZoneRepository.getById(zoneId, session: session);
      if (zone == null || zone.roomId != roomId) {
        throw const NotFoundException('Зона не найдена');
      }
      final old = await _inventoryRepository.getById(
        inventoryId,
        session: session,
      );
      if (old == null || old.zoneId != zoneId) {
        throw const NotFoundException('Инвентарь не найден');
      }
      await _inventoryRepository.delete(inventoryId, session: session);
      await _auditService.record(
        session: session,
        tableName: 'room_zone_inventory',
        rowPk: inventoryId,
        action: 'DELETE',
        context: audit,
        oldValues: old.toJson(),
      );
    });
  }

  Future<void> archiveZone(
    String roomId,
    String zoneId, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final oldZone = await _roomZoneRepository.getById(
        zoneId,
        session: session,
      );
      if (oldZone == null || oldZone.roomId != roomId) {
        throw const NotFoundException('Зона не найдена');
      }

      final busy = await _roomZoneRepository.hasFutureLessons(
        zoneId,
        session: session,
      );
      if (busy) {
        throw const ConflictException(
          'Нельзя архивировать зону, в которой есть будущие занятия',
        );
      }

      await _roomZoneRepository.archive(
        zoneId,
        audit.actorId,
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'room_zones',
        rowPk: zoneId,
        action: 'ARCHIVE',
        context: audit,
        oldValues: oldZone.toJson(),
        newValues: {'archived_at': DateTime.now().toIso8601String()},
      );
    });
  }

  void _validateRoom(Room room) {
    if (room.maxParallelLessons < 1) {
      throw const ValidationException(
        'Число одновременных занятий должно быть не меньше 1',
      );
    }
    if (room.maxOccupancyPercent < 1 || room.maxOccupancyPercent > 100) {
      throw const ValidationException(
        'Процент заполнения должен быть от 1 до 100',
      );
    }
    final areaPerPerson = room.areaPerPerson;
    if (areaPerPerson != null && areaPerPerson <= 0) {
      throw const ValidationException(
        'Площадь на человека должна быть больше 0',
      );
    }
  }

  void _validateZone(RoomZone zone) {
    if (zone.name.trim().isEmpty) {
      throw const ValidationException('Укажите название зоны');
    }
    if (zone.capacity != null && zone.capacity! < 1) {
      throw const ValidationException('Вместимость зоны должна быть больше 0');
    }
    if (zone.area != null && zone.area! <= 0) {
      throw const ValidationException('Площадь зоны должна быть больше 0');
    }
    if (zone.noiseLevel < 1 || zone.noiseLevel > 3) {
      throw const ValidationException('Уровень шума должен быть от 1 до 3');
    }
  }

  String _updateAction(Room oldRoom, Room updated) {
    if (oldRoom.archivedAt == null && updated.archivedAt != null) {
      return 'ARCHIVE';
    }
    if (oldRoom.archivedAt != null && updated.archivedAt == null) {
      return 'RESTORE';
    }
    return 'UPDATE';
  }
}
