import 'package:fitman_backend/logging/app_logger.dart';
import 'package:postgres/postgres.dart';

/// Владелец демонстрационного каталога упражнений.
class ExerciseSeedOwner {
  const ExerciseSeedOwner({required this.id, required this.label});

  final String id;
  final String label;
}

/// Создаёт виды, типы, упражнения и наборы для админа и тренеров.
class ExerciseSeeder {
  ExerciseSeeder(this._connection);

  final Connection _connection;

  Future<void> seed({
    required String adminId,
    required List<ExerciseSeedOwner> trainers,
    required Map<String, String> levels,
  }) async {
    await _seedKindsAndTypes(ownerId: adminId, ownerLabel: 'Админ');
    for (final trainer in trainers) {
      final types = await _seedKindsAndTypes(
        ownerId: trainer.id,
        ownerLabel: trainer.label,
      );
      await _seedExercisesAndSets(
        ownerId: trainer.id,
        ownerLabel: trainer.label,
        types: types,
        levels: levels,
      );
    }
    appLog.info(
      '   🏋️ Созданы каталоги упражнений: '
      '${trainers.length} тренеров и администратор',
    );
  }

  Future<Map<String, String>> _seedKindsAndTypes({
    required String ownerId,
    required String ownerLabel,
  }) async {
    final typeIds = <String, String>{};
    for (final definition in _definitions) {
      final kindRows = await _connection.execute(
        Sql.named('''
          INSERT INTO kinds_exercis (name, created_by, updated_by, note)
          VALUES (
            @name,
            CAST(@createdBy AS uuid),
            CAST(@createdBy AS uuid),
            @note
          )
          RETURNING id
        '''),
        parameters: {
          'name': '${definition.kind} ($ownerLabel)',
          'createdBy': ownerId,
          'note': 'Демо-каталог: $ownerLabel',
        },
      );
      final kindId = kindRows.first[0].toString();

      final typeRows = await _connection.execute(
        Sql.named('''
          INSERT INTO types_exercis (
            name, kind_exercis_id, created_by, updated_by, note
          )
          VALUES (
            @name,
            CAST(@kindId AS uuid),
            CAST(@createdBy AS uuid),
            CAST(@createdBy AS uuid),
            @note
          )
          RETURNING id
        '''),
        parameters: {
          'name': '${definition.type} ($ownerLabel)',
          'kindId': kindId,
          'createdBy': ownerId,
          'note': 'Демо-каталог: $ownerLabel',
        },
      );
      typeIds[definition.key] = typeRows.first[0].toString();
    }
    return typeIds;
  }

  Future<void> _seedExercisesAndSets({
    required String ownerId,
    required String ownerLabel,
    required Map<String, String> types,
    required Map<String, String> levels,
  }) async {
    final exerciseIds = <String, String>{};
    for (final definition in _definitions) {
      final rows = await _connection.execute(
        Sql.named('''
          INSERT INTO exercises_templates (
            name, repeat_qty, duration_exec, duration_rest, calories_out,
            is_group, type_exercis_id, created_by, updated_by, note
          )
          VALUES (
            @name, @repeatQty, @durationExec, @durationRest, @caloriesOut,
            FALSE, CAST(@typeId AS uuid),
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid), @note
          )
          RETURNING id
        '''),
        parameters: {
          'name': '${definition.exercise} ($ownerLabel)',
          'repeatQty': definition.repeatQty,
          'durationExec': definition.durationExec,
          'durationRest': definition.durationRest,
          'caloriesOut': definition.caloriesOut,
          'typeId': types[definition.key],
          'createdBy': ownerId,
          'note': 'Демо-упражнение: $ownerLabel',
        },
      );
      exerciseIds[definition.key] = rows.first[0].toString();
    }

    await _seedSet(
      ownerId: ownerId,
      ownerLabel: ownerLabel,
      name: 'Силовая база',
      description: 'Базовые силовые и функциональные упражнения.',
      levelId: levels['Новичок'],
      exerciseIds: [exerciseIds['strength']!, exerciseIds['functional']!],
    );
    await _seedSet(
      ownerId: ownerId,
      ownerLabel: ownerLabel,
      name: 'Кардио и растяжка',
      description: 'Кардионагрузка и восстановление после тренировки.',
      levelId: levels['Опытный'],
      exerciseIds: [exerciseIds['cardio']!, exerciseIds['stretching']!],
    );
  }

  Future<void> _seedSet({
    required String ownerId,
    required String ownerLabel,
    required String name,
    required String description,
    required String? levelId,
    required List<String> exerciseIds,
  }) async {
    final rows = await _connection.execute(
      Sql.named('''
        INSERT INTO sets_exercises_templates (
          name, level_training_id, description, created_by, updated_by, note
        )
        VALUES (
          @name, CAST(@levelId AS uuid), @description,
          CAST(@createdBy AS uuid), CAST(@createdBy AS uuid), @note
        )
        RETURNING id
      '''),
      parameters: {
        'name': '$name ($ownerLabel)',
        'levelId': levelId,
        'description': description,
        'createdBy': ownerId,
        'note': 'Демо-набор: $ownerLabel',
      },
    );
    final setId = rows.first[0].toString();
    for (final exerciseId in exerciseIds) {
      await _connection.execute(
        Sql.named('''
          INSERT INTO set_exercises_templates_exercis_templates (
            set_exercises_template_id, exercis_template_id,
            created_by, updated_by
          )
          VALUES (
            CAST(@setId AS uuid), CAST(@exerciseId AS uuid),
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
          ON CONFLICT (set_exercises_template_id, exercis_template_id)
          DO NOTHING
        '''),
        parameters: {
          'setId': setId,
          'exerciseId': exerciseId,
          'createdBy': ownerId,
        },
      );
    }
  }
}

class _KindDefinition {
  const _KindDefinition({
    required this.key,
    required this.kind,
    required this.type,
    required this.exercise,
    required this.repeatQty,
    required this.durationExec,
    required this.durationRest,
    required this.caloriesOut,
  });

  final String key;
  final String kind;
  final String type;
  final String exercise;
  final int repeatQty;
  final double durationExec;
  final double durationRest;
  final double caloriesOut;
}

const _definitions = [
  _KindDefinition(
    key: 'strength',
    kind: 'Силовые упражнения',
    type: 'Базовые силовые',
    exercise: 'Приседания со штангой',
    repeatQty: 12,
    durationExec: 15,
    durationRest: 2,
    caloriesOut: 80,
  ),
  _KindDefinition(
    key: 'cardio',
    kind: 'Кардиотренировки',
    type: 'Кардио-нагрузка',
    exercise: 'Интервальный бег',
    repeatQty: 5,
    durationExec: 20,
    durationRest: 1,
    caloriesOut: 200,
  ),
  _KindDefinition(
    key: 'stretching',
    kind: 'Растяжка и мобильность',
    type: 'Растяжка',
    exercise: 'Растяжка спины',
    repeatQty: 1,
    durationExec: 10,
    durationRest: 0,
    caloriesOut: 30,
  ),
  _KindDefinition(
    key: 'functional',
    kind: 'Функциональный тренинг',
    type: 'Функциональные упражнения',
    exercise: 'Берпи',
    repeatQty: 15,
    durationExec: 10,
    durationRest: 1,
    caloriesOut: 120,
  ),
];
