import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/competencies/repositories/competency_repository.dart';
import 'package:fitman_common/enums/executor_type.dart';
import 'package:fitman_common/modules/support_staff/competency.model.dart';
import 'package:fitman_common/modules/support_staff/support_staff.model.dart';
import 'package:fitman_backend/modules/support_staff/repositories/support_staff.repository.dart';

/// Сервис вспомогательного персонала: write-path с аудитом в транзакции.
class SupportStaffService {
  SupportStaffService(
    this._supportStaffRepository,
    this._competencyRepository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final SupportStaffRepository _supportStaffRepository;
  final CompetencyRepository _competencyRepository;
  final Database _database;
  final AuditService _auditService;

  Future<List<SupportStaff>> getAll({bool includeArchived = false}) {
    return _supportStaffRepository.getAll(includeArchived: includeArchived);
  }

  Future<SupportStaff> getById(String id) {
    return _supportStaffRepository.getById(id);
  }

  /// Создаёт сотрудника и пишет аудит в той же транзакции.
  Future<SupportStaff> create(
    SupportStaff supportStaff, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final created = await _supportStaffRepository.create(
        supportStaff,
        audit.actorId ?? '',
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'support_staff',
        rowPk: created.id,
        action: 'INSERT',
        context: audit,
        newValues: created.toJson(),
      );

      _logChange('Сотрудник поддержки создан', created.id, audit);
      return created;
    });
  }

  /// Изменяет сотрудника; аудит хранит снимок до и после.
  Future<SupportStaff> update(
    String id,
    SupportStaff supportStaff, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final old = await _supportStaffRepository.findById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Сотрудник не найден');
      }

      final updated = await _supportStaffRepository.update(
        id,
        supportStaff,
        audit.actorId ?? '',
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'support_staff',
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated.toJson(),
      );

      _logChange('Сотрудник поддержки изменён', id, audit);
      return updated;
    });
  }

  /// Архивирует сотрудника; причина сохраняется в аудите.
  Future<SupportStaff> archive(
    String id, {
    String? reason,
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final old = await _supportStaffRepository.findById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Сотрудник не найден');
      }
      if (old.archivedAt != null) {
        throw const ConflictException('Сотрудник уже в архиве');
      }

      await _supportStaffRepository.archive(
        id,
        audit.actorId ?? '',
        reason,
        session: session,
      );
      final updated = await _supportStaffRepository.findById(id, session: session);

      await _auditService.record(
        session: session,
        tableName: 'support_staff',
        rowPk: id,
        action: 'ARCHIVE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated?.toJson(),
        reason: reason,
      );

      _logChange('Сотрудник поддержки архивирован', id, audit);
      return updated!;
    });
  }

  /// Возвращает сотрудника из архива.
  Future<SupportStaff> unarchive(
    String id, {
    required AuditContext audit,
  }) {
    return _database.runTx((session) async {
      final old = await _supportStaffRepository.findById(id, session: session);
      if (old == null) {
        throw const NotFoundException('Сотрудник не найден');
      }
      if (old.archivedAt == null) {
        throw const ConflictException('Сотрудник не находится в архиве');
      }

      await _supportStaffRepository.unarchive(id, session: session);
      final updated = await _supportStaffRepository.findById(id, session: session);

      await _auditService.record(
        session: session,
        tableName: 'support_staff',
        rowPk: id,
        action: 'RESTORE',
        context: audit,
        oldValues: old.toJson(),
        newValues: updated?.toJson(),
      );

      _logChange('Сотрудник поддержки восстановлен', id, audit);
      return updated!;
    });
  }

  Future<List<Competency>> getCompetencies(String staffId) {
    return _competencyRepository.getCompetencies(staffId, ExecutorType.staff);
  }

  Future<Competency> addCompetency(Competency competency) {
    return _competencyRepository.addCompetency(competency);
  }

  Future<void> deleteCompetency(String competencyId) {
    return _competencyRepository.deleteCompetency(competencyId);
  }

  void _logChange(String message, String entityId, AuditContext audit) {
    appLog.info(
      message,
      fields: {
        'entity': 'support_staff',
        'entity_id': entityId,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
  }
}
