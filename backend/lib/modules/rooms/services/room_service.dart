import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/equipment/repositories/equipment_item.repository.dart';
import 'package:fitman_backend/modules/rooms/repositories/room_repository.dart';
import 'package:fitman_backend/modules/rooms/repositories/room_zone_repository.dart';
import 'package:fitman_common/modules/rooms/room_model.dart';
import 'package:fitman_common/modules/rooms/room_zone.model.dart';

import 'package:fitman_backend/services/photo_service.dart';

class RoomService {
  RoomService(
    this._roomRepository,
    this._roomZoneRepository,
    this._equipmentItemRepository,
    this._auditService,
    this._database,
  );

  final RoomRepository _roomRepository;
  final RoomZoneRepository _roomZoneRepository;
  final EquipmentItemRepository _equipmentItemRepository;
  final AuditService _auditService;
  final Database _database;
  final PhotoService _photoService = PhotoService();

  Future<List<Room>> getRooms({bool? isArchived, bool? isActive}) {
    return _roomRepository.getAll(isArchived: isArchived, isActive: isActive);
  }

  Future<Room?> getById(String id) {
    return _roomRepository.getById(id);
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

  Future<Room> updateRoom(
    String id,
    Room room, {
    required AuditContext audit,
  }) {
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

      final updated = await _roomRepository.update(
        id,
        room,
        session: session,
      );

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
      await _roomRepository.addPhotoUrl(
        roomId,
        publicUrl,
        session: session,
      );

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

      await _roomRepository.removePhotoUrl(
        roomId,
        photoUrl,
        session: session,
      );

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
