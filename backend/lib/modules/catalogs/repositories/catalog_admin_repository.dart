import 'package:postgres/postgres.dart';

import '../../../config/database.dart';
import '../catalog_kind.dart';

/// Описание записываемого поля: имя в API и в таблице + тип приведения.
class _Column {
  const _Column(this.apiKey, this.column, [this.cast]);

  final String apiKey;
  final String column;
  final String? cast;
}

/// Связь «шаблон — элементы» (наборы упражнений, упражнения в наборе).
class _Relation {
  const _Relation({
    required this.table,
    required this.ownerColumn,
    required this.targetColumn,
    required this.apiKey,
    this.withExerciseParams = false,
  });

  final String table;
  final String ownerColumn;
  final String targetColumn;
  final String apiKey;

  /// Связка «набор — упражнение» хранит собственные параметры упражнения.
  final bool withExerciseParams;
}

/// Элемент связи с необязательными параметрами упражнения в наборе.
class _RelationItem {
  const _RelationItem(
    this.targetId, {
    this.repeatQty,
    this.durationExec,
    this.durationRest,
    this.caloriesOut,
  });

  final String targetId;
  final int? repeatQty;
  final double? durationExec;
  final double? durationRest;
  final double? caloriesOut;
}

/// SQL-слой каталогов: чтение с расчётными показателями и запись.
class CatalogAdminRepository {
  CatalogAdminRepository(this._db);

  final Database _db;

  Future<List<Map<String, Object?>>> list(
    CatalogKind kind, {
    required bool archived,
  }) async {
    final conn = await _db.connection;
    final where = archived
        ? 'WHERE t.archived_at IS NOT NULL'
        : 'WHERE t.archived_at IS NULL';
    final sql = '${_selectSql(kind)} $where ORDER BY ${_orderBy(kind)}';
    final result = await conn.execute(sql);
    return result.map(_row).toList();
  }

  Future<Map<String, Object?>?> getById(
    CatalogKind kind,
    String id, {
    Session? session,
  }) async {
    final runner = session ?? await _db.connection;
    final sql = '${_selectSql(kind)} WHERE t.id = CAST(@id AS uuid)';
    final result = await runner.execute(Sql.named(sql), parameters: {'id': id});
    if (result.isEmpty) return null;
    return _row(result.first);
  }

  Future<String> create(
    CatalogKind kind,
    Map<String, Object?> data, {
    required String actorId,
    required Session session,
  }) async {
    final columns = _columnsFor(kind);
    final present = columns.where((c) => data.containsKey(c.apiKey)).toList();
    final params = <String, Object?>{};
    final placeholders = <String>[];
    for (var i = 0; i < present.length; i++) {
      final column = present[i];
      final param = 'p$i';
      params[param] = data[column.apiKey];
      placeholders.add(_cast(column.cast, param));
    }
    params['createdBy'] = actorId;

    final fieldList = present.map((c) => c.column).join(', ');
    final sql =
        'INSERT INTO ${kind.table} '
        '($fieldList, created_by, updated_by) VALUES '
        '(${placeholders.join(', ')}, '
        'CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)) RETURNING id';
    final result = await session.execute(Sql.named(sql), parameters: params);
    final id = result.first[0].toString();

    final relation = _relationFor(kind);
    if (relation != null && data.containsKey(relation.apiKey)) {
      await _replaceRelation(
        relation,
        ownerId: id,
        items: _relationItems(relation, data),
        actorId: actorId,
        session: session,
      );
    }
    return id;
  }

  Future<void> update(
    CatalogKind kind,
    String id,
    Map<String, Object?> data, {
    required String actorId,
    required Session session,
  }) async {
    final columns = _columnsFor(kind);
    final present = columns.where((c) => data.containsKey(c.apiKey)).toList();
    final params = <String, Object?>{};
    final assignments = <String>[];
    for (var i = 0; i < present.length; i++) {
      final column = present[i];
      final param = 'p$i';
      params[param] = data[column.apiKey];
      assignments.add('${column.column} = ${_cast(column.cast, param)}');
    }
    params['id'] = id;
    params['updatedBy'] = actorId;

    final sql =
        'UPDATE ${kind.table} SET '
        '${assignments.join(', ')}, '
        'updated_at = NOW(), updated_by = CAST(@updatedBy AS uuid) '
        'WHERE id = CAST(@id AS uuid) RETURNING id';
    await session.execute(Sql.named(sql), parameters: params);

    final relation = _relationFor(kind);
    if (relation != null && data.containsKey(relation.apiKey)) {
      await _replaceRelation(
        relation,
        ownerId: id,
        items: _relationItems(relation, data),
        actorId: actorId,
        session: session,
      );
    }
  }

  Future<void> archive(
    CatalogKind kind,
    String id, {
    required String reason,
    required String actorId,
    required Session session,
  }) async {
    await session.execute(
      Sql.named('''
        UPDATE ${kind.table}
        SET archived_at = NOW(),
            archived_by = CAST(@actorId AS uuid),
            archived_reason = @reason,
            updated_at = NOW(),
            updated_by = CAST(@actorId AS uuid)
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'reason': reason, 'actorId': actorId},
    );
  }

  Future<void> unarchive(
    CatalogKind kind,
    String id, {
    required String actorId,
    required Session session,
  }) async {
    await session.execute(
      Sql.named('''
        UPDATE ${kind.table}
        SET archived_at = NULL,
            archived_by = NULL,
            archived_reason = NULL,
            updated_at = NOW(),
            updated_by = CAST(@actorId AS uuid)
        WHERE id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id, 'actorId': actorId},
    );
  }

  /// Причина, по которой запись нельзя архивировать (набор используется
  /// в планах или назначениях, план — в группах, слотах или назначениях),
  /// либо `null`, если архивация допустима.
  Future<String?> archiveBlocker(
    CatalogKind kind,
    String id, {
    required Session session,
  }) async {
    if (kind == CatalogKind.exerciseSets) {
      final planUse = await session.execute(
        Sql.named('''
          SELECT 1
            FROM training_plan__templates_set_exercises_templates r
            JOIN training_plan_templates p
              ON p.id = r.training_plan_template_id
           WHERE r.set_exercises_template_id = CAST(@id AS uuid)
             AND p.archived_at IS NULL
           LIMIT 1
        '''),
        parameters: {'id': id},
      );
      if (planUse.isNotEmpty) {
        return 'Набор используется в активных планах тренировок';
      }
      final clientUse = await session.execute(
        Sql.named('''
          SELECT 1
            FROM client_set_exercises c
            JOIN client_training_plans p
              ON p.id = c.client_training_plan_id
           WHERE c.set_exercise_template_id = CAST(@id AS uuid)
             AND c.archived_at IS NULL
             AND p.archived_at IS NULL
           LIMIT 1
        '''),
        parameters: {'id': id},
      );
      if (clientUse.isNotEmpty) {
        return 'Набор используется в назначениях клиентам';
      }
      return null;
    }
    if (kind == CatalogKind.trainingPlans) {
      final groupUse = await session.execute(
        Sql.named('''
          SELECT 1
            FROM training_groups g
           WHERE g.program_id = CAST(@id AS uuid)
             AND g.archived_at IS NULL
           LIMIT 1
        '''),
        parameters: {'id': id},
      );
      if (groupUse.isNotEmpty) {
        return 'План используется в группах тренировок';
      }
      final slotUse = await session.execute(
        Sql.named('''
          SELECT 1
            FROM training_slots s
           WHERE s.plan_id = CAST(@id AS uuid)
             AND s.archived_at IS NULL
           LIMIT 1
        '''),
        parameters: {'id': id},
      );
      if (slotUse.isNotEmpty) {
        return 'План используется в слотах расписания';
      }
      final clientUse = await session.execute(
        Sql.named('''
          SELECT 1
            FROM client_training_plans p
           WHERE p.training_plan_template_id = CAST(@id AS uuid)
             AND p.archived_at IS NULL
           LIMIT 1
        '''),
        parameters: {'id': id},
      );
      if (clientUse.isNotEmpty) {
        return 'План используется в назначениях клиентам';
      }
      return null;
    }
    return null;
  }

  Future<void> _replaceRelation(
    _Relation relation, {
    required String ownerId,
    required List<_RelationItem> items,
    required String actorId,
    required Session session,
  }) async {
    await session.execute(
      Sql.named(
        'DELETE FROM ${relation.table} '
        'WHERE ${relation.ownerColumn} = CAST(@ownerId AS uuid)',
      ),
      parameters: {'ownerId': ownerId},
    );
    for (var position = 0; position < items.length; position++) {
      final item = items[position];
      final params = <String, Object?>{
        'ownerId': ownerId,
        'targetId': item.targetId,
        'position': position,
        'actorId': actorId,
      };
      if (relation.withExerciseParams) {
        params.addAll({
          'repeatQty': item.repeatQty,
          'durationExec': item.durationExec,
          'durationRest': item.durationRest,
          'caloriesOut': item.caloriesOut,
        });
        await session.execute(
          Sql.named('''
            INSERT INTO ${relation.table}
              (${relation.ownerColumn}, ${relation.targetColumn}, position,
               repeat_qty, duration_exec, duration_rest, calories_out,
               created_by)
            VALUES (
              CAST(@ownerId AS uuid),
              CAST(@targetId AS uuid),
              @position,
              CAST(@repeatQty AS integer),
              CAST(@durationExec AS double precision),
              CAST(@durationRest AS double precision),
              CAST(@caloriesOut AS double precision),
              CAST(@actorId AS uuid)
            )
            ON CONFLICT (${relation.ownerColumn}, ${relation.targetColumn})
            DO UPDATE SET
              position = EXCLUDED.position,
              repeat_qty = EXCLUDED.repeat_qty,
              duration_exec = EXCLUDED.duration_exec,
              duration_rest = EXCLUDED.duration_rest,
              calories_out = EXCLUDED.calories_out
          '''),
          parameters: params,
        );
        continue;
      }
      await session.execute(
        Sql.named('''
          INSERT INTO ${relation.table}
            (${relation.ownerColumn}, ${relation.targetColumn}, position,
             created_by)
          VALUES (
            CAST(@ownerId AS uuid),
            CAST(@targetId AS uuid),
            @position,
            CAST(@actorId AS uuid)
          )
          ON CONFLICT (${relation.ownerColumn}, ${relation.targetColumn})
          DO UPDATE SET position = EXCLUDED.position
        '''),
        parameters: params,
      );
    }
  }

  Map<String, Object?> _row(ResultRow row) {
    final result = <String, Object?>{};
    for (final entry in row.toColumnMap().entries) {
      result[entry.key] = _normalize(entry.value);
    }
    return result;
  }

  Object? _normalize(Object? value) {
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }
    if (value is DateTime) return value.toIso8601String();
    if (value is List) return value.map(_normalize).toList();
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _normalize(entry.value),
      };
    }
    return value.toString();
  }

  List<_RelationItem> _relationItems(
    _Relation relation,
    Map<String, Object?> data,
  ) {
    final raw = data[relation.apiKey];
    if (raw is! List) return const [];
    if (relation.withExerciseParams) {
      final items = <_RelationItem>[];
      for (final item in raw) {
        if (item is! Map) continue;
        final exerciseId = item['exerciseId']?.toString().trim() ?? '';
        if (exerciseId.isEmpty) continue;
        items.add(
          _RelationItem(
            exerciseId,
            repeatQty: _intOrNull(item['repeatQty']),
            durationExec: _doubleOrNull(item['durationExec']),
            durationRest: _doubleOrNull(item['durationRest']),
            caloriesOut: _doubleOrNull(item['caloriesOut']),
          ),
        );
      }
      return items;
    }
    return [for (final item in raw) _RelationItem(item.toString())];
  }

  int? _intOrNull(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  double? _doubleOrNull(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  String _cast(String? cast, String param) {
    if (cast == null || cast.isEmpty) return '@$param';
    return 'CAST(@$param AS $cast)';
  }

  String _orderBy(CatalogKind kind) {
    switch (kind) {
      case CatalogKind.dutySchedule:
        return 't.duty_start_at DESC';
      case CatalogKind.qualifications:
        return 't.qualification_date DESC NULLS LAST';
      default:
        return 't.name';
    }
  }

  _Relation? _relationFor(CatalogKind kind) {
    switch (kind) {
      case CatalogKind.exerciseSets:
        return const _Relation(
          table: 'set_exercises_templates_exercis_templates',
          ownerColumn: 'set_exercises_template_id',
          targetColumn: 'exercis_template_id',
          apiKey: 'exercises',
          withExerciseParams: true,
        );
      case CatalogKind.trainingPlans:
        return const _Relation(
          table: 'training_plan__templates_set_exercises_templates',
          ownerColumn: 'training_plan_template_id',
          targetColumn: 'set_exercises_template_id',
          apiKey: 'setIds',
        );
      default:
        return null;
    }
  }

  List<_Column> _columnsFor(CatalogKind kind) {
    switch (kind) {
      case CatalogKind.goalsTraining:
        return const [_Column('name', 'name'), _Column('note', 'note')];
      case CatalogKind.levelsTraining:
        return const [
          _Column('name', 'name'),
          _Column('description', 'description'),
          _Column(
            'calorieMultiplier',
            'calorie_multiplier',
            'double precision',
          ),
          _Column('note', 'note'),
        ];
      case CatalogKind.exerciseKinds:
        return const [_Column('name', 'name'), _Column('note', 'note')];
      case CatalogKind.exerciseTypes:
        return const [
          _Column('name', 'name'),
          _Column('kindId', 'kind_exercis_id', 'uuid'),
          _Column('equipmentTypeId', 'equipment_type_id', 'uuid'),
          _Column('isPublic', 'is_public', 'boolean'),
          _Column('note', 'note'),
        ];
      case CatalogKind.exercises:
        return const [
          _Column('name', 'name'),
          _Column('repeatQty', 'repeat_qty', 'integer'),
          _Column('durationExec', 'duration_exec', 'double precision'),
          _Column('durationRest', 'duration_rest', 'double precision'),
          _Column('caloriesOut', 'calories_out', 'double precision'),
          _Column('isGroup', 'is_group', 'boolean'),
          _Column('typeId', 'type_exercis_id', 'uuid'),
          _Column('isPublic', 'is_public', 'boolean'),
          _Column('note', 'note'),
        ];
      case CatalogKind.exerciseSets:
        return const [
          _Column('name', 'name'),
          _Column('levelTrainingId', 'level_training_id', 'uuid'),
          _Column('description', 'description'),
          _Column('isPublic', 'is_public', 'boolean'),
          _Column(
            'calorieMultiplier',
            'calorie_multiplier',
            'double precision',
          ),
          _Column('note', 'note'),
        ];
      case CatalogKind.trainingPlans:
        return const [
          _Column('name', 'name'),
          _Column('goalTrainingId', 'goal_training_id', 'uuid'),
          _Column('description', 'description'),
          _Column('trainingFormat', 'training_format', 'smallint'),
          _Column('planningHorizon', 'planning_horizon', 'smallint'),
          _Column('isPublic', 'is_public', 'boolean'),
          _Column('note', 'note'),
        ];
      case CatalogKind.dutySchedule:
        return const [
          _Column('userId', 'user_id', 'uuid'),
          _Column('dutyStartAt', 'duty_start_at', 'timestamptz'),
          _Column('dutyFinishAt', 'duty_finish_at', 'timestamptz'),
          _Column('note', 'note'),
        ];
      case CatalogKind.qualifications:
        return const [
          _Column('userId', 'user_id', 'uuid'),
          _Column('educationLevel', 'education_level', 'integer'),
          _Column('specialization', 'specialization', 'integer'),
          _Column('qualificationDate', 'qualification_date', 'timestamptz'),
          _Column('educationDocument', 'education_document'),
          _Column('note', 'note'),
        ];
    }
  }

  String _selectSql(CatalogKind kind) {
    switch (kind) {
      case CatalogKind.goalsTraining:
        return '''
          SELECT t.id, t.name, t.note,
                 t.archived_at AS "archivedAt",
                 t.created_by AS "createdBy",
                 t.created_at AS "createdAt",
                 t.updated_at AS "updatedAt"
          FROM goals_training t
        ''';
      case CatalogKind.levelsTraining:
        return '''
          SELECT t.id, t.name, t.description,
                 t.calorie_multiplier AS "calorieMultiplier",
                 t.note,
                 t.archived_at AS "archivedAt",
                 t.created_by AS "createdBy",
                 t.created_at AS "createdAt",
                 t.updated_at AS "updatedAt"
          FROM levels_training t
        ''';
      case CatalogKind.exerciseKinds:
        return '''
          SELECT t.id, t.name, t.note,
                 t.archived_at AS "archivedAt",
                 t.created_by AS "createdBy",
                 t.created_at AS "createdAt",
                 t.updated_at AS "updatedAt"
          FROM kinds_exercis t
        ''';
      case CatalogKind.exerciseTypes:
        return '''
          SELECT t.id, t.name,
                 t.kind_exercis_id AS "kindId",
                 k.name AS "kindName",
                 t.equipment_type_id AS "equipmentTypeId",
                 e.name AS "equipmentTypeName",
                 t.is_public AS "isPublic",
                 t.note,
                 NULLIF(TRIM(CONCAT_WS(' ',
                   u.last_name,
                   CASE WHEN COALESCE(u.first_name, '') <> ''
                        THEN UPPER(LEFT(u.first_name, 1)) || '.' END
                 )), '') AS "createdByName",
                 t.archived_at AS "archivedAt",
                 t.created_by AS "createdBy",
                 t.created_at AS "createdAt",
                 t.updated_at AS "updatedAt"
          FROM types_exercis t
          LEFT JOIN kinds_exercis k ON k.id = t.kind_exercis_id
          LEFT JOIN equipment_types e ON e.id = t.equipment_type_id
          LEFT JOIN users u ON u.id = t.created_by
        ''';
      case CatalogKind.exercises:
        return '''
          SELECT t.id, t.name,
                 t.repeat_qty AS "repeatQty",
                 t.duration_exec AS "durationExec",
                 t.duration_rest AS "durationRest",
                 t.calories_out AS "caloriesOut",
                 t.is_group AS "isGroup",
                 t.type_exercis_id AS "typeId",
                 ty.name AS "typeName",
                 t.is_public AS "isPublic",
                 t.note,
                 t.archived_at AS "archivedAt",
                 t.created_by AS "createdBy",
                 t.created_at AS "createdAt",
                 t.updated_at AS "updatedAt"
          FROM exercises_templates t
          LEFT JOIN types_exercis ty ON ty.id = t.type_exercis_id
          LEFT JOIN users u ON u.id = t.created_by
        ''';
      case CatalogKind.exerciseSets:
        return '''
          SELECT t.id, t.name,
                 t.level_training_id AS "levelTrainingId",
                 l.name AS "levelName",
                 t.description,
                 t.calorie_multiplier AS "calorieMultiplier",
                 t.note,
                 t.is_public AS "isPublic",
                 NULLIF(TRIM(CONCAT_WS(' ',
                   u.last_name,
                   CASE WHEN COALESCE(u.first_name, '') <> ''
                        THEN UPPER(LEFT(u.first_name, 1)) || '.' END
                 )), '') AS "createdByName",
                 t.archived_at AS "archivedAt",
                 t.created_by AS "createdBy",
                 t.created_at AS "createdAt",
                 t.updated_at AS "updatedAt",
                 (SELECT count(*)
                    FROM set_exercises_templates_exercis_templates r
                   WHERE r.set_exercises_template_id = t.id)::int
                   AS "exerciseQty",
                 COALESCE((SELECT sum(COALESCE(r.duration_exec,
                                                e.duration_exec, 0))
                    FROM set_exercises_templates_exercis_templates r
                    JOIN exercises_templates e
                      ON e.id = r.exercis_template_id
                   WHERE r.set_exercises_template_id = t.id), 0)::double precision
                   AS "durationExecSum",
                 COALESCE((SELECT sum(COALESCE(r.duration_rest,
                                                e.duration_rest, 0))
                    FROM set_exercises_templates_exercis_templates r
                    JOIN exercises_templates e
                      ON e.id = r.exercis_template_id
                   WHERE r.set_exercises_template_id = t.id), 0)::double precision
                   AS "durationRestSum",
                 COALESCE((SELECT sum(COALESCE(r.duration_exec,
                                                e.duration_exec, 0)
                                       + COALESCE(r.duration_rest,
                                                  e.duration_rest, 0))
                    FROM set_exercises_templates_exercis_templates r
                    JOIN exercises_templates e
                      ON e.id = r.exercis_template_id
                   WHERE r.set_exercises_template_id = t.id), 0)::double precision
                   AS "durationSum",
                 (COALESCE((SELECT sum(COALESCE(r.calories_out,
                                                e.calories_out, 0))
                    FROM set_exercises_templates_exercis_templates r
                    JOIN exercises_templates e
                      ON e.id = r.exercis_template_id
                   WHERE r.set_exercises_template_id = t.id), 0)::double precision
                  * COALESCE(t.calorie_multiplier,
                             l.calorie_multiplier, 1.0))::double precision
                   AS "caloriesOutSum",
                 COALESCE((SELECT jsonb_agg(r.exercis_template_id
                                            ORDER BY r.position, r.created_at, r.id)
                    FROM set_exercises_templates_exercis_templates r
                   WHERE r.set_exercises_template_id = t.id), '[]'::jsonb)
                   AS "exerciseIds",
                 COALESCE((SELECT jsonb_agg(jsonb_build_object(
                                    'exerciseId', r.exercis_template_id,
                                    'exerciseName', e.name,
                                    'repeatQty', COALESCE(r.repeat_qty,
                                                          e.repeat_qty),
                                    'durationExec', COALESCE(r.duration_exec,
                                                          e.duration_exec),
                                    'durationRest', COALESCE(r.duration_rest,
                                                          e.duration_rest),
                                    'caloriesOut', COALESCE(r.calories_out,
                                                          e.calories_out)
                                  ) ORDER BY r.position, r.created_at, r.id)
                    FROM set_exercises_templates_exercis_templates r
                    JOIN exercises_templates e
                      ON e.id = r.exercis_template_id
                   WHERE r.set_exercises_template_id = t.id), '[]'::jsonb)
                   AS "exercises"
          FROM sets_exercises_templates t
          LEFT JOIN levels_training l ON l.id = t.level_training_id
          LEFT JOIN users u ON u.id = t.created_by
        ''';
      case CatalogKind.trainingPlans:
        return '''
          SELECT t.id, t.name,
                 t.goal_training_id AS "goalTrainingId",
                 g.name AS "goalName",
                 t.description,
                 t.training_format AS "trainingFormat",
                 t.planning_horizon AS "planningHorizon",
                 t.note,
                 t.is_public AS "isPublic",
                 NULLIF(TRIM(CONCAT_WS(' ',
                   u.last_name,
                   CASE WHEN COALESCE(u.first_name, '') <> ''
                        THEN UPPER(LEFT(u.first_name, 1)) || '.' END
                 )), '') AS "createdByName",
                 t.archived_at AS "archivedAt",
                 t.created_by AS "createdBy",
                 t.created_at AS "createdAt",
                 t.updated_at AS "updatedAt",
                 (SELECT count(*)
                    FROM training_plan__templates_set_exercises_templates r
                   WHERE r.training_plan_template_id = t.id)::int
                   AS "setQty",
                 COALESCE((SELECT count(*)
                    FROM training_plan__templates_set_exercises_templates r
                    JOIN set_exercises_templates_exercis_templates se
                      ON se.set_exercises_template_id = r.set_exercises_template_id
                   WHERE r.training_plan_template_id = t.id), 0)::int
                   AS "exerciseQty",
                 COALESCE((SELECT sum(COALESCE(se.duration_exec,
                                                e.duration_exec, 0))
                    FROM training_plan__templates_set_exercises_templates r
                    JOIN set_exercises_templates_exercis_templates se
                      ON se.set_exercises_template_id = r.set_exercises_template_id
                    JOIN exercises_templates e
                      ON e.id = se.exercis_template_id
                   WHERE r.training_plan_template_id = t.id), 0)::double precision
                   AS "durationExecSum",
                 COALESCE((SELECT sum(COALESCE(se.duration_rest,
                                                e.duration_rest, 0))
                    FROM training_plan__templates_set_exercises_templates r
                    JOIN set_exercises_templates_exercis_templates se
                      ON se.set_exercises_template_id = r.set_exercises_template_id
                    JOIN exercises_templates e
                      ON e.id = se.exercis_template_id
                   WHERE r.training_plan_template_id = t.id), 0)::double precision
                   AS "durationRestSum",
                 COALESCE((SELECT sum(COALESCE(se.duration_exec,
                                                e.duration_exec, 0)
                                       + COALESCE(se.duration_rest,
                                                  e.duration_rest, 0))
                    FROM training_plan__templates_set_exercises_templates r
                    JOIN set_exercises_templates_exercis_templates se
                      ON se.set_exercises_template_id = r.set_exercises_template_id
                    JOIN exercises_templates e
                      ON e.id = se.exercis_template_id
                   WHERE r.training_plan_template_id = t.id), 0)::double precision
                   AS "durationSum",
                 COALESCE((SELECT sum(COALESCE(se.calories_out,
                                                e.calories_out, 0)
                                      * COALESCE(s.calorie_multiplier,
                                                 l.calorie_multiplier, 1.0))
                    FROM training_plan__templates_set_exercises_templates r
                    JOIN set_exercises_templates_exercis_templates se
                      ON se.set_exercises_template_id = r.set_exercises_template_id
                    JOIN exercises_templates e
                      ON e.id = se.exercis_template_id
                    JOIN sets_exercises_templates s
                      ON s.id = se.set_exercises_template_id
                    LEFT JOIN levels_training l
                      ON l.id = s.level_training_id
                   WHERE r.training_plan_template_id = t.id), 0)::double precision
                   AS "caloriesOutSum",
                 COALESCE((SELECT jsonb_agg(r.set_exercises_template_id
                                            ORDER BY r.position, r.created_at, r.id)
                    FROM training_plan__templates_set_exercises_templates r
                   WHERE r.training_plan_template_id = t.id), '[]'::jsonb)
                   AS "setIds"
          FROM training_plan_templates t
          LEFT JOIN goals_training g ON g.id = t.goal_training_id
          LEFT JOIN users u ON u.id = t.created_by
        ''';
      case CatalogKind.dutySchedule:
        return '''
          SELECT t.id,
                 t.user_id AS "userId",
                 NULLIF(TRIM(CONCAT_WS(' ', u.last_name, u.first_name,
                                       u.middle_name)), '') AS "userName",
                 t.duty_start_at AS "dutyStartAt",
                 t.duty_finish_at AS "dutyFinishAt",
                 t.note,
                 t.archived_at AS "archivedAt",
                 t.created_by AS "createdBy",
                 t.created_at AS "createdAt",
                 t.updated_at AS "updatedAt"
          FROM employees_duty t
          LEFT JOIN users u ON u.id = t.user_id
        ''';
      case CatalogKind.qualifications:
        return '''
          SELECT t.id,
                 t.user_id AS "userId",
                 NULLIF(TRIM(CONCAT_WS(' ', u.last_name, u.first_name,
                                       u.middle_name)), '') AS "userName",
                 t.education_level AS "educationLevel",
                 t.specialization AS "specialization",
                 t.qualification_date AS "qualificationDate",
                 t.education_document AS "educationDocument",
                 t.note,
                 t.archived_at AS "archivedAt",
                 t.created_by AS "createdBy",
                 t.created_at AS "createdAt",
                 t.updated_at AS "updatedAt"
          FROM employees_qualifications t
          LEFT JOIN users u ON u.id = t.user_id
        ''';
    }
  }
}
