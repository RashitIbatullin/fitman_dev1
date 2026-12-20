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
    required User user,
  }) async {
    final items = await _repository.list(kind, archived: archived);
    return items.where((item) => _isVisible(kind, item, user)).toList();
  }

  Future<Map<String, Object?>> getById(
    CatalogKind kind,
    String id, {
    required User user,
  }) async {
    final item = await _repository.getById(kind, id);
    if (item == null || !_isVisible(kind, item, user)) {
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
    final normalized = _normalize(
      kind,
      data,
      allowVisibility: CatalogAccess.isAdmin(user),
    );
    if (!CatalogAccess.isAdmin(user) && kind.privateForNonAdminCreate) {
      normalized['isPublic'] = false;
    }
    final id = await _database.runTx((session) async {
      await _validateReferences(kind, normalized, user: user, session: session);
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
    return getById(kind, id, user: user);
  }

  Future<Map<String, Object?>> update(
    CatalogKind kind,
    String id,
    Map<String, dynamic> data, {
    required User user,
    required AuditContext audit,
  }) async {
    final normalized = _normalize(
      kind,
      data,
      allowVisibility: CatalogAccess.isAdmin(user),
    );
    await _database.runTx((session) async {
      final old = await _requireExisting(
        kind,
        id,
        user: user,
        session: session,
      );
      await _validateReferences(
        kind,
        normalized,
        user: user,
        session: session,
        old: old,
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
    return getById(kind, id, user: user);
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
      final blocker = await _repository.archiveBlocker(
        kind,
        id,
        session: session,
      );
      if (blocker != null) {
        throw ConflictException(blocker);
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
    return getById(kind, id, user: user);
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
    return getById(kind, id, user: user);
  }

  /// Создаёт копию набора упражнений или плана тренировок.
  ///
  /// Копия принадлежит автору действия, сохраняет состав и порядок
  /// элементов и доступность исходной записи. Клонировать можно только
  /// видимую пользователю запись.
  Future<Map<String, Object?>> clone(
    CatalogKind kind,
    String id, {
    required User user,
    required AuditContext audit,
  }) async {
    if (!kind.supportsClone) {
      throw ValidationException(
        'Клонирование недоступно для каталога «${kind.title}»',
      );
    }
    final cloneId = await _database.runTx((session) async {
      final old = await _repository.getById(kind, id, session: session);
      if (old == null || !_isVisible(kind, old, user)) {
        throw NotFoundException('${kind.title}: запись не найдена');
      }
      final data = <String, dynamic>{
        'name': _cloneName(old['name']?.toString() ?? ''),
        'note': old['note'],
        if (kind == CatalogKind.exerciseSets) ...{
          'levelTrainingId': old['levelTrainingId'],
          'description': old['description'],
          'calorieMultiplier': old['calorieMultiplier'],
          'exercises': old['exercises'],
        } else ...{
          'goalTrainingId': old['goalTrainingId'],
          'description': old['description'],
          'trainingFormat': old['trainingFormat'],
          'planningHorizon': old['planningHorizon'],
          'setIds': old['setIds'],
        },
      };
      final normalized = _normalize(kind, data, allowVisibility: false);
      // Администратор получает копию с той же доступностью, остальные —
      // непубличную: менять признак может только администратор.
      normalized['isPublic'] =
          CatalogAccess.isAdmin(user) && old['isPublic'] == true;
      await _validateReferences(kind, normalized, user: user, session: session);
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
      'Запись каталога склонирована',
      fields: {
        'entity': kind.table,
        'entity_id': cloneId,
        'source_id': id,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
    return getById(kind, cloneId, user: user);
  }

  static const String _cloneSuffix = ' (копия)';

  String _cloneName(String name) {
    final base = name.trim();
    final maxBaseLength = 100 - _cloneSuffix.length;
    final truncated = base.length > maxBaseLength
        ? base.substring(0, maxBaseLength).trimRight()
        : base;
    return '$truncated$_cloneSuffix';
  }

  Future<Map<String, Object?>> _requireExisting(
    CatalogKind kind,
    String id, {
    required User user,
    required Session session,
  }) async {
    final old = await _repository.getById(kind, id, session: session);
    if (old == null || !_isVisible(kind, old, user)) {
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

  bool _isVisible(CatalogKind kind, Map<String, Object?> item, User user) {
    return CatalogAccess.canSee(
      kind,
      user,
      isPublic: item['isPublic'] == true,
      createdBy: item['createdBy']?.toString(),
    );
  }

  Future<void> _validateReferences(
    CatalogKind kind,
    Map<String, Object?> data, {
    required User user,
    required Session session,
    Map<String, Object?>? old,
  }) async {
    switch (kind) {
      case CatalogKind.exercises:
        await _validateOptionalReference(
          CatalogKind.exerciseTypes,
          data['typeId']?.toString(),
          old?['typeId']?.toString(),
          user: user,
          session: session,
          message: 'Тип упражнения недоступен',
        );
        return;
      case CatalogKind.exerciseSets:
        await _validateOptionalReference(
          CatalogKind.levelsTraining,
          data['levelTrainingId']?.toString(),
          old?['levelTrainingId']?.toString(),
          user: user,
          session: session,
          message: 'Уровень подготовки недоступен',
        );
        await _validateExerciseReferences(
          data['exercises'],
          old?['exercises'],
          user: user,
          session: session,
          message: 'Упражнение недоступно или находится в архиве',
        );
        return;
      case CatalogKind.trainingPlans:
        await _validateOptionalReference(
          CatalogKind.goalsTraining,
          data['goalTrainingId']?.toString(),
          old?['goalTrainingId']?.toString(),
          user: user,
          session: session,
          message: 'Цель тренировок недоступна',
        );
        await _validateReferenceList(
          CatalogKind.exerciseSets,
          data['setIds'],
          old?['setIds'],
          user: user,
          session: session,
          message: 'Набор упражнений недоступен или находится в архиве',
        );
        return;
      default:
        return;
    }
  }

  Future<void> _validateOptionalReference(
    CatalogKind kind,
    String? id,
    String? oldId, {
    required User user,
    required Session session,
    required String message,
  }) async {
    if (id == null) return;
    if (oldId != null && id == oldId) return;
    if (!await _isActiveVisibleReference(kind, id, user, session)) {
      throw ValidationException(message);
    }
  }

  Future<void> _validateReferenceList(
    CatalogKind kind,
    Object? raw,
    Object? oldRaw, {
    required User user,
    required Session session,
    required String message,
  }) async {
    if (raw is! List) return;
    final ids = raw.map((item) => item.toString()).toList();
    final oldIds = oldRaw is List
        ? oldRaw.map((item) => item.toString()).toList()
        : const <String>[];
    if (oldRaw != null && _sameIds(ids, oldIds)) return;
    for (final id in ids) {
      if (!await _isActiveVisibleReference(kind, id, user, session)) {
        throw ValidationException(message);
      }
    }
  }

  /// Проверяет список упражнений набора: элементы приходят объектами
  /// `{exerciseId, repeatQty, durationExec, durationRest, caloriesOut}`.
  Future<void> _validateExerciseReferences(
    Object? raw,
    Object? oldRaw, {
    required User user,
    required Session session,
    required String message,
  }) async {
    final ids = _exerciseIds(raw);
    final oldIds = _exerciseIds(oldRaw);
    if (oldRaw != null && _sameIds(ids, oldIds)) return;
    for (final id in ids) {
      if (!await _isActiveVisibleReference(
        CatalogKind.exercises,
        id,
        user,
        session,
      )) {
        throw ValidationException(message);
      }
    }
  }

  List<String> _exerciseIds(Object? raw) {
    if (raw is! List) return const [];
    final result = <String>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final id = item['exerciseId']?.toString().trim() ?? '';
      if (id.isNotEmpty && !result.contains(id)) result.add(id);
    }
    return result;
  }

  Future<bool> _isActiveVisibleReference(
    CatalogKind kind,
    String id,
    User user,
    Session session,
  ) async {
    final item = await _repository.getById(kind, id, session: session);
    if (item == null || item['archivedAt'] != null) return false;
    return _isVisible(kind, item, user);
  }

  bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  Map<String, Object?> _normalize(
    CatalogKind kind,
    Map<String, dynamic> data, {
    required bool allowVisibility,
  }) {
    switch (kind) {
      case CatalogKind.goalsTraining:
        return {'name': _requiredText(data, 'name'), 'note': _note(data)};
      case CatalogKind.levelsTraining:
        return {
          'name': _requiredText(data, 'name'),
          'description': _optionalText(data, 'description'),
          'calorieMultiplier':
              _optionalDouble(data, 'calorieMultiplier', min: 0.01) ?? 1.0,
          'note': _note(data),
        };
      case CatalogKind.exerciseKinds:
        return {'name': _requiredText(data, 'name'), 'note': _note(data)};
      case CatalogKind.exerciseTypes:
        return {
          'name': _requiredText(data, 'name'),
          'kindId': _requiredUuid(data, 'kindId', 'Выберите вид упражнения'),
          'equipmentTypeId': _optionalUuid(
            data,
            'equipmentTypeId',
            'Некорректный тип оборудования',
          ),
          if (allowVisibility && data.containsKey('isPublic'))
            'isPublic': _optionalBool(data, 'isPublic') ?? true,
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
          if (allowVisibility && data.containsKey('isPublic'))
            'isPublic': _optionalBool(data, 'isPublic') ?? true,
          'note': _note(data),
        };
      case CatalogKind.exerciseSets:
        final exercises = _exerciseItems(data);
        if (exercises.isEmpty) {
          throw const ValidationException(
            'В наборе должно быть хотя бы одно упражнение',
          );
        }
        return {
          'name': _requiredText(data, 'name'),
          'levelTrainingId': _optionalUuid(
            data,
            'levelTrainingId',
            'Некорректный уровень подготовки',
          ),
          'description': _optionalText(data, 'description'),
          if (data.containsKey('trainingFormat'))
            'trainingFormat':
                _optionalInt(data, 'trainingFormat', min: 0, max: 3) ?? 0,
          if (data.containsKey('planningHorizon'))
            'planningHorizon':
                _optionalInt(data, 'planningHorizon', min: 1, max: 4) ?? 1,
          if (allowVisibility && data.containsKey('isPublic'))
            'isPublic': _optionalBool(data, 'isPublic') ?? true,
          if (data.containsKey('calorieMultiplier'))
            'calorieMultiplier': _optionalDouble(
              data,
              'calorieMultiplier',
              min: 0.01,
            ),
          'note': _note(data),
          'exercises': exercises,
        };
      case CatalogKind.trainingPlans:
        final setIds = _uuidList(data, 'setIds');
        if (setIds.isEmpty) {
          throw const ValidationException(
            'В плане должен быть хотя бы один набор упражнений',
          );
        }
        return {
          'name': _requiredText(data, 'name'),
          'goalTrainingId': _optionalUuid(
            data,
            'goalTrainingId',
            'Некорректная цель тренировок',
          ),
          'description': _optionalText(data, 'description'),
          if (allowVisibility && data.containsKey('isPublic'))
            'isPublic': _optionalBool(data, 'isPublic') ?? true,
          'note': _note(data),
          'setIds': setIds,
        };
      case CatalogKind.dutySchedule:
        final start = _requiredTimestamp(
          data,
          'dutyStartAt',
          'Начало дежурства',
        );
        final finish = _optionalTimestamp(
          data,
          'dutyFinishAt',
          'Окончание дежурства',
        );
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
        final level = _requiredInt(
          data,
          'educationLevel',
          'Выберите уровень образования',
          min: 0,
          max: 2,
        );
        final specialization = _requiredInt(
          data,
          'specialization',
          'Выберите специализацию',
          min: 0,
          max: 2,
        );
        final date = _optionalTimestamp(
          data,
          'qualificationDate',
          'Некорректная дата квалификации',
        );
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
      throw const ValidationException('Примечание — не более 100 символов');
    }
    return value;
  }

  /// Разбирает упражнения набора с собственными параметрами.
  ///
  /// Для обратной совместимости принимает и старый список `exerciseIds`:
  /// тогда параметры берутся из шаблона упражнения.
  List<Map<String, Object?>> _exerciseItems(Map<String, dynamic> data) {
    final raw = data['exercises'];
    if (raw is List) {
      final result = <Map<String, Object?>>[];
      final seen = <String>{};
      for (final item in raw) {
        if (item is! Map) {
          throw const ValidationException(
            'Поле exercises должно быть списком объектов',
          );
        }
        final map = Map<String, dynamic>.from(item);
        final exerciseId = _requiredUuid(
          map,
          'exerciseId',
          'Укажите упражнение',
        );
        if (!seen.add(exerciseId)) continue;
        result.add({
          'exerciseId': exerciseId,
          'repeatQty': _optionalInt(map, 'repeatQty', min: 0),
          'durationExec': _optionalDouble(map, 'durationExec', min: 0),
          'durationRest': _optionalDouble(map, 'durationRest', min: 0),
          'caloriesOut': _optionalDouble(map, 'caloriesOut', min: 0),
        });
      }
      return result;
    }
    final ids = _uuidList(data, 'exerciseIds');
    return [
      for (final id in ids) <String, Object?>{'exerciseId': id},
    ];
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

  String _requiredUuid(
    Map<String, dynamic> data,
    String field,
    String message,
  ) {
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
        throw ValidationException(
          'Поле $field содержит некорректный идентификатор',
        );
      }
      if (!result.contains(value)) result.add(value);
    }
    return result;
  }

  int? _optionalInt(
    Map<String, dynamic> data,
    String field, {
    int? min,
    int? max,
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
    if (max != null && value > max) {
      throw ValidationException('Поле $field не может быть больше $max');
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
