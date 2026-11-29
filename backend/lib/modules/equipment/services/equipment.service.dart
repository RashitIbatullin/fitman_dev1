import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/equipment/repositories/equipment_item.repository.dart';
import 'package:fitman_backend/modules/equipment/repositories/equipment_type.repository.dart';
import 'package:fitman_backend/services/photo_service.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_item.model.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_type.model.dart';

/// Сервис оборудования: чтение и write-path с аудитом в одной транзакции.
abstract class EquipmentService {
  Future<EquipmentType> getTypeById(String id);
  Future<List<EquipmentType>> getAllTypes({bool? includeArchived});
  Future<EquipmentType> createType(
    EquipmentType equipmentType, {
    required AuditContext audit,
  });
  Future<EquipmentType> updateType(
    String id,
    EquipmentType equipmentType, {
    required AuditContext audit,
  });
  Future<EquipmentType> archiveType(
    String id,
    String reason, {
    required AuditContext audit,
  });
  Future<EquipmentType> unarchiveType(
    String id, {
    required AuditContext audit,
  });
  Future<void> deleteType(String id);

  Future<EquipmentItem> getItemById(String id);
  Future<List<EquipmentItem>> getAllItems({bool? includeArchived});
  Future<List<EquipmentItem>> getItemsByRoomId(
    String roomId, {
    bool? includeArchived,
  });
  Future<EquipmentItem> createItem(
    EquipmentItem equipmentItem, {
    required AuditContext audit,
  });
  Future<EquipmentItem> updateItem(
    String id,
    EquipmentItem equipmentItem, {
    required AuditContext audit,
  });
  Future<EquipmentItem> archiveItem(
    String id,
    String reason, {
    required AuditContext audit,
  });
  Future<EquipmentItem> unarchiveItem(
    String id, {
    required AuditContext audit,
  });
  Future<String> uploadPhoto({
    required String itemId,
    required String fileName,
    required List<int> fileBytes,
    required AuditContext audit,
  });
  Future<void> removePhoto(
    String itemId,
    String photoUrl, {
    required AuditContext audit,
  });
  Future<void> deleteItem(String id);
}

class EquipmentServiceImpl implements EquipmentService {
  EquipmentServiceImpl(
    this._typeRepository,
    this._itemRepository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final EquipmentTypeRepository _typeRepository;
  final EquipmentItemRepository _itemRepository;
  final Database _database;
  final AuditService _auditService;
  final PhotoService _photoService = PhotoService();

  // --- Типы оборудования ---

  @override
  Future<List<EquipmentType>> getAllTypes({bool? includeArchived}) {
    return _typeRepository.getAll(includeArchived: includeArchived);
  }

  @override
  Future<EquipmentType> getTypeById(String id) {
    return _typeRepository.getById(id);
  }

  @override
  Future<EquipmentType> createType(
    EquipmentType equipmentType, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final created = await _typeRepository.create(
        equipmentType,
        audit.actorId ?? '',
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'equipment_types',
        rowPk: created.id,
        action: 'INSERT',
        context: audit,
        newValues: created.toJson(),
      );

      appLog.info(
        'Тип оборудования создан',
        fields: {
          'entity': 'equipment_types',
          'entity_id': created.id,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );
      return created;
    });
  }

  @override
  Future<EquipmentType> updateType(
    String id,
    EquipmentType equipmentType, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final old = await _typeRepository.findById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Тип оборудования не найден');
      }
      final updated = await _typeRepository.update(
        id,
        equipmentType,
        audit.actorId ?? '',
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'equipment_types',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );

      appLog.info(
        'Тип оборудования изменён',
        fields: {
          'entity': 'equipment_types',
          'entity_id': id,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );
      return updated;
    });
  }

  @override
  Future<EquipmentType> archiveType(
    String id,
    String reason, {
    required AuditContext audit,
  }) {
    if (reason.trim().length < 5) {
      throw const ValidationException('Причина архивации — не менее 5 символов');
    }

    return _database.runTx((session) async {
      final old = await _typeRepository.findById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Тип оборудования не найден');
      }
      if (old.archivedAt != null) {
        throw const ConflictException('Тип оборудования уже в архиве');
      }

      await _typeRepository.archive(
        id,
        reason.trim(),
        audit.actorId ?? '',
        session: session,
      );
      final updated = await _typeRepository.getById(id, session: session);

      await _auditService.record(
        session: session,
        tableName: 'equipment_types',
        rowPk: id,
        action: 'ARCHIVE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
        reason: reason.trim(),
      );
      return updated;
    });
  }

  @override
  Future<EquipmentType> unarchiveType(
    String id, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final old = await _typeRepository.findById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Тип оборудования не найден');
      }
      if (old.archivedAt == null) {
        throw const ConflictException('Тип оборудования не находится в архиве');
      }

      await _typeRepository.unarchive(id, session: session);
      final updated = await _typeRepository.getById(id, session: session);

      await _auditService.record(
        session: session,
        tableName: 'equipment_types',
        rowPk: id,
        action: 'RESTORE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );
      return updated;
    });
  }

  @override
  Future<void> deleteType(String id) {
    return _typeRepository.delete(id);
  }

  // --- Экземпляры оборудования ---

  @override
  Future<EquipmentItem> createItem(
    EquipmentItem equipmentItem, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final created = await _itemRepository.create(
        equipmentItem,
        audit.actorId ?? '',
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'equipment_items',
        rowPk: created.id,
        action: 'INSERT',
        context: audit,
        newValues: created.toJson(),
      );

      appLog.info(
        'Экземпляр оборудования создан',
        fields: {
          'entity': 'equipment_items',
          'entity_id': created.id,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );
      return created;
    });
  }

  @override
  Future<EquipmentItem> updateItem(
    String id,
    EquipmentItem equipmentItem, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final old = await _itemRepository.findById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Экземпляр оборудования не найден');
      }
      final updated = await _itemRepository.update(
        id,
        equipmentItem,
        audit.actorId ?? '',
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'equipment_items',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );

      appLog.info(
        'Экземпляр оборудования изменён',
        fields: {
          'entity': 'equipment_items',
          'entity_id': id,
          'actor_id': audit.actorId,
          'request_id': audit.requestId,
        },
      );
      return updated;
    });
  }

  @override
  Future<EquipmentItem> archiveItem(
    String id,
    String reason, {
    required AuditContext audit,
  }) {
    if (reason.trim().length < 5) {
      throw const ValidationException('Причина архивации — не менее 5 символов');
    }

    return _database.runTx((session) async {
      final old = await _itemRepository.findById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Экземпляр оборудования не найден');
      }
      if (old.archivedAt != null) {
        throw const ConflictException('Экземпляр оборудования уже в архиве');
      }

      await _itemRepository.archive(
        id,
        reason.trim(),
        audit.actorId ?? '',
        session: session,
      );
      final updated = await _itemRepository.getById(id, session: session);

      await _auditService.record(
        session: session,
        tableName: 'equipment_items',
        rowPk: id,
        action: 'ARCHIVE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
        reason: reason.trim(),
      );
      return updated;
    });
  }

  @override
  Future<EquipmentItem> unarchiveItem(
    String id, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final old = await _itemRepository.findById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Экземпляр оборудования не найден');
      }
      if (old.archivedAt == null) {
        throw const ConflictException('Экземпляр оборудования не в архиве');
      }

      await _itemRepository.unarchive(id, session: session);
      final updated = await _itemRepository.getById(id, session: session);

      await _auditService.record(
        session: session,
        tableName: 'equipment_items',
        rowPk: id,
        action: 'RESTORE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );
      return updated;
    });
  }

  @override
  Future<String> uploadPhoto({
    required String itemId,
    required String fileName,
    required List<int> fileBytes,
    required AuditContext audit,
  }) async {
    late String publicUrl;

    await _database.runTx((session) async {
      final old = await _itemRepository.findById(itemId, session: session);
      if (old == null) {
        throw const NotFoundException('Экземпляр оборудования не найден');
      }

      publicUrl = await _photoService.savePhoto(
        subDirectory: 'equipment_photos',
        fileName: fileName,
        fileBytes: fileBytes,
      );
      await _itemRepository.addPhotoUrl(
        itemId,
        publicUrl,
        session: session,
      );

      final updated = await _itemRepository.getById(itemId, session: session);
      await _auditService.record(
        session: session,
        tableName: 'equipment_items',
        rowPk: itemId,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );
    });

    return publicUrl;
  }

  @override
  Future<void> removePhoto(
    String itemId,
    String photoUrl, {
    required AuditContext audit,
  }) async {
    await _database.runTx((session) async {
      final old = await _itemRepository.findById(itemId, session: session);
      if (old == null) {
        throw const NotFoundException('Экземпляр оборудования не найден');
      }

      await _itemRepository.removePhotoUrl(
        itemId,
        photoUrl,
        session: session,
      );

      final updated = await _itemRepository.getById(itemId, session: session);
      await _auditService.record(
        session: session,
        tableName: 'equipment_items',
        rowPk: itemId,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );
    });

    await _photoService.deletePhotoFile(photoUrl);
  }

  @override
  Future<void> deleteItem(String id) {
    return _itemRepository.delete(id);
  }

  @override
  Future<List<EquipmentItem>> getAllItems({bool? includeArchived}) {
    return _itemRepository.getAll(includeArchived: includeArchived);
  }

  @override
  Future<List<EquipmentItem>> getItemsByRoomId(
    String roomId, {
    bool? includeArchived,
  }) {
    return _itemRepository.getByRoomId(
      roomId,
      includeArchived: includeArchived,
    );
  }

  @override
  Future<EquipmentItem> getItemById(String id) {
    return _itemRepository.getById(id);
  }
}
