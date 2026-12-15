import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/catalogs/catalog_kind.dart';
import 'package:fitman_backend/modules/catalogs/repositories/catalog_admin_repository.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';

/// Бизнес-логика каталогов: валидация, владелец записи, аудит.
class CatalogAdminService {
  CatalogAdminService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final CatalogAdminRepository _repository;
  final Database _database;
  final AuditService _auditService;

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<List<Map<String, Object?>>> list(
    CatalogKind kind, {
    required bool archived,
  }) {
    return _repository.list(kind, archived: archived);
  }

  Future<Map<String, Object?>> getById(CatalogKind kind, String id) async {
    final item = await _repository.getById(kind, id);
    if (item == null) {
      throw NotFoundException('${kind.title}: запись не найдена');
    }
    return item;
  }

  Future<Map<String, Object?>> create(
    CatalogKind kind,
    Map<String, dynamic> data, {
    required User user,
    required AuditContext audit,
  }) async {
    final normalized = _normalize(kind, data);
    final id = await _database.runTx((session) async {
      final createdId = await _repository.create(
        kind,
        normalized,
        actorId: user.id,
        session: session,
      );
      await _auditService.record(
        session: session,
        tableName: kind.table,
        rowPk: createdId,
        action: 'INSERT',
        context: audit,
        newValues: normalized,
      );
      return createdId;
    });
    appLog.info(
      'Запись каталога создана',
      fields: {
        'entity': kind.table,
        'entity_id': id,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
    return getById(kind, id);
  }

  Future<Map<String, Object?>> update(
    CatalogKind kind,
    String id,
    Map<String, dynamic> data, {
    required User user,
    required AuditContext audit,
  }) async {
    final normalized = _normalize(kind, data);
    await _database.runTx((session) async {
      final old = await _requireExisting(
        kind,
        id,
        user: user,
        session: session,
      );
      await _repository.update(
        kind,
        id,
        normalized,
        actorId: user.id,
        session: session,
      );
      await _auditService.record(
        session: session,
        tableName: kind.table,
        rowPk: id,
        action: 'UPDATE',
        context: audit,
        oldValues: old,
        newValues: normalized,
      );
    });
    appLog.info(
      'Запись каталога изменена',
      fields: {
        'entity': kind.table,
        'entity_id': id,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
    return getById(kind, id);
  }

  Future<Map<String, Object?>> archive(
    CatalogKind kind,
    String id, {
    required String reason,
    required User user,
    required AuditContext audit,
  }) async {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException('Укажите причину архивации');
    }
    await _database.runTx((session) async {
      final old = await _requireExisting(
        kind,
        id,
        user: user,
        session: session,
      );
      if (old['archivedAt'] != null) {
        throw ConflictException('${kind.title}: запись уже в архиве');
      }
      await _repository.archive(
        kind,
        id,
        reason: trimmed,
        actorId: user.id,
        session: session,
      );
      await _auditService.record(
        session: session,
        tableName: kind.table,
        rowPk: id,
        action: 'ARCHIVE',
        context: audit,
        oldValues: old,
        reason: trimmed,
      );
    });
    appLog.info(
      'Запись каталога архивирована',
      fields: {
        'entity': kind.table,
        'entity_id': id,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
    return getById(kind, id);
  }

  Future<Map<String, Object?>> unarchive(
    CatalogKind kind,
    String id, {
    required User user,
    required AuditContext audit,
  }) async {
    await _database.runTx((session) async {
      final old = await _requireExisting(
        kind,
        id,
        user: user,
        session: session,
      );
      if (old['archivedAt'] == null) {
        throw ConflictException('${kind.title}: запись не в архиве');
      }
      await _repository.unarchive(kind, id, actorId: user.id, session: session);
      await _auditService.record(
        session: session,
        tableName: kind.table,
        rowPk: id,
        action: 'RESTORE',
        context: audit,
        oldValues: old,
      );
    });
    appLog.info(
      'Запись каталога восстановлена',
      fields: {
        'entity': kind.table,
        'entity_id': id,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
    return getById(kind, id);
  }

  Future<Map<String, Object?>> _requireExisting(
    CatalogKind kind,
    String id, {
    required User user,
    required Session session,
  }) async {
    final old = await _repository.getById(kind, id, session: session);
    if (old == null) {
      throw NotFoundException('${kind.title}: запись не найдена');
    }
    final createdBy = old['createdBy']?.toString();
    if (!CatalogAccess.canModify(kind, user, createdBy: createdBy)) {
      throw const ForbiddenException(
        'Тренер может изменять только свои записи',
      );
    }
    return old;
  }

  Map<String, Object?> _normalize(CatalogKind kind, Map<String, dynamic> data) {
    switch (kind) {
      case CatalogKind.goalsTraining:
        return {'name': _requiredText(data, 'name'), 'note': _note(data)};
      case CatalogKind.levelsTraining:
        return {
          'name': _requiredText(data, 'name'),
          'description': _optionalText(data, 'description'),
          'note': _note(data),
        };
      case CatalogKind.activityTypes:
        final coeff = _requiredDouble(data, 'coeffActivity');
        if (coeff <= 0) {
          throw const ValidationException('Коэффициент активности '
              'должен быть больше нуля');
        }
        return {
          'name': _requiredText(data, 'name'),
          'coeffActivity': coeff,
          'note': _note(data),
        };
      case CatalogKind.exerciseKinds:
        return {'name': _requiredText(data, 'name'), 'note': _note(data)};
      case CatalogKind.exerciseTypes:
        return {
          'name': _requiredText(data, 'name'),
          'kindId': _requiredUuid(data, 'kindId', 'Выберите вид упражнения'),
          'equipmentTypeId': _optionalUuid(data, 'equipmentTypeId',
              'Некорректный тип оборудования'),
          'note': _note(data),
        };
      case CatalogKind.exercises:
        return {
          'name': _requiredText(data, 'name'),
          'repeatQty': _optionalInt(data, 'repeatQty', min: 0),
          'durationExec': _optionalDouble(data, 'durationExec', min: 0),
          'durationRest': _optionalDouble(data, 'durationRest', min: 0),
          'caloriesOut': _optionalDouble(data, 'caloriesOut', min: 0),
          'isGroup': _optionalBool(data, 'isGroup') ?? false,
          'typeId': _requiredUuid(data, 'typeId', 'Выберите тип упражнения'),
          'note': _note(data),
        };
      case CatalogKind.exerciseSets:
        return {
          'name': _requiredText(data, 'name'),
          'levelTrainingId': _optionalUuid(data, 'levelTrainingId',
              'Некорректный уровень подготовки'),
          'description': _optionalText(data, 'description'),
          'note': _note(data),
          'exerciseIds': _uuidList(data, 'exerciseIds'),
        };
      case CatalogKind.trainingPlans:
        return {
          'name': _requiredText(data, 'name'),
          'goalTrainingId': _optionalUuid(data, 'goalTrainingId',
              'Некорректная цель тренировок'),
          'note': _note(data),
          'setIds': _uuidList(data, 'setIds'),
        };
      case CatalogKind.dutySchedule:
        final start = _requiredTimestamp(data, 'dutyStartAt', 'Начало дежурства');
        final finish = _optionalTimestamp(data, 'dutyFinishAt', 'Окончание дежурства');
        if (finish != null && !finish.isAfter(start)) {
          throw const ValidationException(
            'Окончание дежурства должно быть позже начала',
          );
        }
        return {
          'userId': _requiredUuid(data, 'userId', 'Выберите сотрудника'),
          'dutyStartAt': start.toIso8601String(),
          'dutyFinishAt': finish?.toIso8601String(),
          'note': _note(data),
        };
      case CatalogKind.qualifications:
        final level = _requiredInt(data, 'educationLevel',
            'Выберите уровень образования', min: 0, max: 2);
        final specialization = _requiredInt(data, 'specialization',
            'Выберите специализацию', min: 0, max: 2);
        final date = _optionalTimestamp(data, 'qualificationDate',
            'Некорректная дата квалификации');
        return {
          'userId': _requiredUuid(data, 'userId', 'Выберите сотрудника'),
          'educationLevel': level,
          'specialization': specialization,
          'qualificationDate': date?.toIso8601String(),
          'educationDocument': _optionalText(data, 'educationDocument'),
          'note': _note(data),
        };
    }
  }

  String? _note(Map<String, dynamic> data) {
    final value = _optionalText(data, 'note');
    if (value != null && value.length > 100) {
      throw const ValidationException('Замечание — не более 100 символов');
    }
    return value;
  }

  String _requiredText(Map<String, dynamic> data, String field) {
    final value = data[field]?.toString().trim() ?? '';
    if (value.isEmpty) {
      throw ValidationException('Поле $field обязательно');
    }
    if (value.length > 255) {
      throw ValidationException('Поле $field слишком длинное');
    }
    return value;
  }

  String? _optionalText(Map<String, dynamic> data, String field) {
    final raw = data[field];
    if (raw == null) return null;
    final value = raw.toString().trim();
    return value.isEmpty ? null : value;
  }

  String _requiredUuid(Map<String, dynamic> data, String field, String message) {
    final value = _optionalUuid(data, field, message);
    if (value == null) {
      throw ValidationException(message);
    }
    return value;
  }

  String? _optionalUuid(
    Map<String, dynamic> data,
    String field,
    String message,
  ) {
    final raw = data[field];
    if (raw == null) return null;
    final value = raw.toString().trim();
    if (value.isEmpty) return null;
    if (!_uuidPattern.hasMatch(value)) {
      throw ValidationException(message);
    }
    return value;
  }

  List<String> _uuidList(Map<String, dynamic> data, String field) {
    final raw = data[field];
    if (raw == null) return const [];
    if (raw is! List) {
      throw ValidationException('Поле $field должно быть списком');
    }
    final result = <String>[];
    for (final item in raw) {
      final value = item.toString().trim();
      if (value.isEmpty) continue;
      if (!_uuidPattern.hasMatch(value)) {
        throw ValidationException('Поле $field содержит некорректный идентификатор');
      }
      if (!result.contains(value)) result.add(value);
    }
    return result;
  }

  int? _optionalInt(
    Map<String, dynamic> data,
    String field, {
    int? min,
  }) {
    final raw = data[field];
    if (raw == null || raw.toString().trim().isEmpty) return null;
    final value = raw is num ? raw.toInt() : int.tryParse(raw.toString());
    if (value == null) {
      throw ValidationException('Поле $field должно быть целым числом');
    }
    if (min != null && value < min) {
      throw ValidationException('Поле $field не может быть меньше $min');
    }
    return value;
  }

  int _requiredInt(
    Map<String, dynamic> data,
    String field,
    String message, {
    int? min,
    int? max,
  }) {
    final raw = data[field];
    if (raw == null || raw.toString().trim().isEmpty) {
      throw ValidationException(message);
    }
    final value = raw is num ? raw.toInt() : int.tryParse(raw.toString());
    if (value == null) {
      throw ValidationException(message);
    }
    if (min != null && value < min) {
      throw ValidationException(message);
    }
    if (max != null && value > max) {
      throw ValidationException(message);
    }
    return value;
  }

  double? _optionalDouble(
    Map<String, dynamic> data,
    String field, {
    double? min,
  }) {
    final raw = data[field];
    if (raw == null || raw.toString().trim().isEmpty) return null;
    final value = raw is num ? raw.toDouble() : double.tryParse(raw.toString());
    if (value == null) {
      throw ValidationException('Поле $field должно быть числом');
    }
    if (min != null && value < min) {
      throw ValidationException('Поле $field не может быть меньше $min');
    }
    return value;
  }

  double _requiredDouble(Map<String, dynamic> data, String field) {
    final value = _optionalDouble(data, field);
    if (value == null) {
      throw ValidationException('Поле $field обязательно');
    }
    return value;
  }

  bool? _optionalBool(Map<String, dynamic> data, String field) {
    final raw = data[field];
    if (raw == null) return null;
    if (raw is bool) return raw;
    if (raw.toString() == 'true') return true;
    if (raw.toString() == 'false') return false;
    throw ValidationException('Поле $field должно быть логическим');
  }

  DateTime _requiredTimestamp(
    Map<String, dynamic> data,
    String field,
    String message,
  ) {
    final value = _optionalTimestamp(data, field, message);
    if (value == null) {
      throw ValidationException(message);
    }
    return value;
  }

  DateTime? _optionalTimestamp(
    Map<String, dynamic> data,
    String field,
    String message,
  ) {
    final raw = data[field];
    if (raw == null || raw.toString().trim().isEmpty) return null;
    final value = DateTime.tryParse(raw.toString().trim());
    if (value == null) {
      throw ValidationException(message);
    }
    return value;
  }
}
