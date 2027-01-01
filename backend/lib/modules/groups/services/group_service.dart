import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/groups/repositories/group_repository.dart';
import 'package:fitman_backend/services/photo_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:postgres/postgres.dart';

/// Сервис групп тренинга: жизненный цикл, состав и персонал.
///
/// Владеет транзакцией write-path: изменение группы и запись аудита
/// коммитятся или откатываются вместе.
class GroupService {
  GroupService(
    this._groupRepository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final GroupRepository _groupRepository;
  final Database _database;
  final AuditService _auditService;
  final PhotoService _photoService = const PhotoService();

  /// Максимальный размер фотографии группы: большие снимки тормозят
  /// карусель страницы входа на смартфоне.
  static const int maxPhotoBytes = 10 * 1024 * 1024;

  /// Создаёт группу и пишет аудит в той же транзакции.
  Future<TrainingGroup> createGroup(
    TrainingGroup group, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final created = await _groupRepository.createTrainingGroup(
        group,
        audit.actorId ?? '',
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'training_groups',
        rowPk: created.id!,
        action: 'INSERT',
        context: audit,
        newValues: created.toJson(),
      );

      _logChange('Группа создана', created.id!, audit);
      return created;
    });
  }

  /// Изменяет группу, замены/удаления персонала фиксируются в истории.
  Future<TrainingGroup> updateGroup(
    String id,
    TrainingGroup group, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final old = await _groupRepository.getTrainingGroupById(
        id,
        session: session,
      );
      if (old == null) {
        throw const NotFoundException('Группа не найдена');
      }
      _ensureCanEditGroup(old, audit);

      final target = group.copyWith(id: id);
      final updated = await _groupRepository.updateTrainingGroup(
        target,
        audit.actorId ?? '',
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'training_groups',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );

      _logChange('Группа изменена', id, audit);
      return updated;
    });
  }

  /// Архивная запись остаётся в истории; аудит — с причиной, если передана.
  Future<TrainingGroup> archiveGroup(String id, {required AuditContext audit}) {
    if (!_isAdmin(audit)) {
      throw const ForbiddenException(
        'Архивировать группу может только администратор',
      );
    }
    return _database.runTx((session) async {
      final old = await _groupRepository.getTrainingGroupById(
        id,
        session: session,
        includeArchived: true,
      );
      if (old == null) {
        throw const NotFoundException('Группа не найдена');
      }
      if (old.archivedAt != null) {
        throw const ConflictException('Группа уже в архиве');
      }

      await _groupRepository.deleteTrainingGroup(
        id,
        audit.actorId ?? '',
        session: session,
      );
      final updated = await _groupRepository.getTrainingGroupById(
        id,
        session: session,
        includeArchived: true,
      );

      await _auditService.record(
        session: session,
        tableName: 'training_groups',
        rowPk: id,
        action: 'ARCHIVE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated?.toJson(),
      );

      _logChange('Группа архивирована', id, audit);
      return updated!;
    });
  }

  /// Добавляет клиента в состав; повторный добавление не пишет аудит.
  Future<bool> addMember(
    String groupId,
    String userId, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      await _ensureCanEdit(groupId, audit, session: session);
      final membershipId = await _groupRepository.addTrainingGroupMember(
        groupId,
        userId,
        audit.actorId ?? '',
        session: session,
      );
      if (membershipId == null) {
        return false;
      }

      await _auditService.record(
        session: session,
        tableName: 'training_group_members',
        rowPk: membershipId,
        action: 'INSERT',
        context: audit,
        newValues: {
          'training_group_id': groupId,
          'user_id': userId,
          'added_by': audit.actorId,
        },
      );

      _logChange('Участник добавлен в группу', groupId, audit);
      return true;
    });
  }

  /// Удаляет клиента из состава; если его не было — аудит не пишется.
  Future<bool> removeMember(
    String groupId,
    String userId, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      await _ensureCanEdit(groupId, audit, session: session);
      final membershipId = await _groupRepository.removeTrainingGroupMember(
        groupId,
        userId,
        session: session,
      );
      if (membershipId == null) {
        return false;
      }

      await _auditService.record(
        session: session,
        tableName: 'training_group_members',
        rowPk: membershipId,
        action: 'DELETE',
        context: audit,
        oldValues: {'training_group_id': groupId, 'user_id': userId},
      );

      _logChange('Участник удалён из группы', groupId, audit);
      return true;
    });
  }

  /// Перемещает клиента и пишет аудит по записи доменной истории.
  Future<void> moveClient({
    required String clientId,
    String? fromGroupId,
    String? toGroupId,
    required String reason,
    required AuditContext audit,
  }) {
    if (reason.trim().length < 5) {
      throw const ValidationException(
        'Причина перемещения — не менее 5 символов',
      );
    }

    return _database.runTx((session) async {
      if (fromGroupId != null) {
        await _ensureCanEdit(fromGroupId, audit, session: session);
      }
      if (toGroupId != null) {
        await _ensureCanEdit(toGroupId, audit, session: session);
      }
      final entry = await _groupRepository.moveClient(
        clientId: clientId,
        fromGroupId: fromGroupId,
        toGroupId: toGroupId,
        reason: reason.trim(),
        movedByUserId: audit.actorId ?? '',
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: entry.tableName,
        rowPk: entry.id,
        action: 'INSERT',
        context: audit,
        newValues: entry.values,
        reason: reason.trim(),
      );

      _logChange('Клиент перемещён между группами', clientId, audit);
    });
  }

  /// Заменяет сотрудника группы и пишет аудит изменения группы.
  Future<void> replaceStaff({
    required String groupId,
    required String oldStaffId,
    required String newStaffId,
    required String role,
    required String reason,
    required AuditContext audit,
  }) {
    _validateStaffRole(role);
    if (reason.trim().length < 5) {
      throw const ValidationException('Причина замены — не менее 5 символов');
    }

    return _database.runTx((session) async {
      final old = await _requireGroup(groupId, session);
      _ensureCanEditGroup(old, audit);

      await _groupRepository.replaceStaff(
        groupId: groupId,
        oldStaffId: oldStaffId,
        newStaffId: newStaffId,
        role: role,
        reason: reason.trim(),
        initiatorId: audit.actorId ?? '',
        session: session,
      );
      final updated = await _requireGroup(groupId, session);

      await _auditService.record(
        session: session,
        tableName: 'training_groups',
        rowPk: groupId,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
        reason: reason.trim(),
      );

      _logChange('Сотрудник группы заменён', groupId, audit);
    });
  }

  /// Снимает сотрудника с роли в группе и пишет аудит изменения группы.
  Future<void> removeStaff({
    required String groupId,
    required String staffId,
    required String role,
    required String reason,
    required AuditContext audit,
  }) {
    _validateStaffRole(role);
    if (reason.trim().length < 5) {
      throw const ValidationException('Причина удаления — не менее 5 символов');
    }

    return _database.runTx((session) async {
      final old = await _requireGroup(groupId, session);
      _ensureCanEditGroup(old, audit);

      await _groupRepository.removeStaff(
        groupId: groupId,
        staffId: staffId,
        role: role,
        reason: reason.trim(),
        initiatorId: audit.actorId ?? '',
        session: session,
      );
      final updated = await _requireGroup(groupId, session);

      await _auditService.record(
        session: session,
        tableName: 'training_groups',
        rowPk: groupId,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
        reason: reason.trim(),
      );

      _logChange('Сотрудник удалён из группы', groupId, audit);
    });
  }

  Future<List<GroupMovement>> getMovementsForUser(String userId) async {
    return _groupRepository.getMovementsForUser(userId);
  }

  Future<List<GroupMovement>> getMovementsForGroup(String groupId) async {
    return _groupRepository.getMovementsForGroup(groupId);
  }

  Future<void> _ensureCanEdit(
    String groupId,
    AuditContext audit, {
    Session? session,
  }) async {
    final group = await _groupRepository.getTrainingGroupById(
      groupId,
      session: session,
      includeArchived: true,
    );
    if (group == null) {
      throw const NotFoundException('Группа не найдена');
    }
    _ensureCanEditGroup(group, audit);
  }

  /// Редактируют администратор и ответственный менеджер конкретной группы.
  void _ensureCanEditGroup(TrainingGroup group, AuditContext audit) {
    if (_isAdmin(audit)) return;
    if (group.responsibleManagerId != null &&
        group.responsibleManagerId == audit.actorId) {
      return;
    }
    throw const ForbiddenException(
      'Редактировать группу может администратор или ответственный менеджер',
    );
  }

  /// Фото группы: администратор, ответственный менеджер, тренер,
  /// инструктор группы.
  void _ensureCanManagePhotos(TrainingGroup group, AuditContext audit) {
    final actorId = audit.actorId;
    if (actorId == null || actorId.isEmpty) {
      throw const ForbiddenException('Требуется авторизация');
    }
    if (_isAdmin(audit)) return;
    if (group.responsibleManagerId == actorId) return;
    if (group.primaryTrainerId == actorId ||
        group.primaryInstructorId == actorId) {
      return;
    }
    throw const ForbiddenException(
      'Управлять фото может администратор, менеджер, тренер или '
      'инструктор группы',
    );
  }

  bool _isAdmin(AuditContext audit) {
    return (audit.actorRole ?? '')
        .split(',')
        .map((role) => role.trim())
        .contains('admin');
  }

  /// Загружает фото группы. Доступно сотрудникам, причастным к группе.
  Future<String> uploadPhoto({
    required String groupId,
    required String fileName,
    required List<int> fileBytes,
    required AuditContext audit,
  }) async {
    if (fileBytes.isEmpty) {
      throw const ValidationException('Файл фотографии пустой');
    }
    if (fileBytes.length > maxPhotoBytes) {
      throw const ValidationException('Фотография больше 10 МБ');
    }
    late String publicUrl;
    await _database.runTx((session) async {
      final old = await _requireGroup(groupId, session);
      _ensureCanManagePhotos(old, audit);
      publicUrl = await _photoService.savePhoto(
        subDirectory: 'group_photos',
        fileName: fileName,
        fileBytes: fileBytes,
      );
      await _groupRepository.addPhotoUrl(groupId, publicUrl, session: session);
      final updated = await _requireGroup(groupId, session);
      await _auditService.record(
        session: session,
        tableName: 'training_groups',
        rowPk: groupId,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );
    });
    return publicUrl;
  }

  Future<void> removePhoto(
    String groupId,
    String photoUrl, {
    required AuditContext audit,
  }) async {
    await _database.runTx((session) async {
      final old = await _requireGroup(groupId, session);
      _ensureCanManagePhotos(old, audit);
      await _groupRepository.removePhotoUrl(
        groupId,
        photoUrl,
        session: session,
      );
      final updated = await _requireGroup(groupId, session);
      await _auditService.record(
        session: session,
        tableName: 'training_groups',
        rowPk: groupId,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );
    });
    await _photoService.deletePhotoFile(photoUrl);
  }

  Future<TrainingGroup> _requireGroup(String id, Session session) async {
    final group = await _groupRepository.getTrainingGroupById(
      id,
      session: session,
    );
    if (group == null) {
      throw const NotFoundException('Группа не найдена');
    }
    return group;
  }

  void _validateStaffRole(String role) {
    if (!const {'trainer', 'instructor', 'manager'}.contains(role)) {
      throw const ValidationException('Неизвестная роль сотрудника группы');
    }
  }

  void _logChange(String message, String entityId, AuditContext audit) {
    appLog.info(
      message,
      fields: {
        'entity': 'training_groups',
        'entity_id': entityId,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
  }
}
