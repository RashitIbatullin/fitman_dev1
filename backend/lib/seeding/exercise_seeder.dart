import 'package:fitman_backend/logging/app_logger.dart';
import 'package:postgres/postgres.dart';

/// Создаёт централизованный демо-каталог видов, типов и упражнений
/// под авторством администратора.
class ExerciseSeeder {
  ExerciseSeeder(this._connection);

  final Connection _connection;

  Future<void> seed({
    required String adminId,
    required Map<String, String> levels,
  }) async {
    final equipmentRows = await _connection.execute(
      'SELECT id, name FROM equipment_types',
    );
    final equipmentIds = {
      for (final row in equipmentRows) row[1].toString(): row[0].toString(),
    };
    final typeIds = await _seedKindsAndTypes(adminId, equipmentIds);
    final exerciseIds = await _seedExercises(adminId, typeIds);
    await _seedSets(adminId, levels, exerciseIds);
    appLog.info(
      '   🏋️ Создан демо-каталог упражнений: '
      '${_kinds.length} видов, ${typeIds.length} типов, '
      '${exerciseIds.length} упражнений',
    );
  }

  Future<Map<String, String>> _seedKindsAndTypes(
    String ownerId,
    Map<String, String> equipmentIds,
  ) async {
    final typeIds = <String, String>{};
    for (final kind in _kinds) {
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
          'name': kind.name,
          'createdBy': ownerId,
          'note': 'Демо-каталог: администратор',
        },
      );
      final kindId = kindRows.first[0].toString();

      for (final type in kind.types) {
        final equipmentName = _equipmentByType[type.name];
        if (equipmentName == null) {
          throw StateError('Не указано оборудование для типа «${type.name}»');
        }
        final equipmentTypeId = equipmentIds[equipmentName];
        if (equipmentTypeId == null) {
          throw StateError(
            'Не найден тип оборудования «$equipmentName» для типа '
            '«${type.name}»',
          );
        }
        final typeRows = await _connection.execute(
          Sql.named('''
            INSERT INTO types_exercis (
              name, kind_exercis_id, equipment_type_id,
              created_by, updated_by, note
            )
            VALUES (
              @name,
              CAST(@kindId AS uuid),
              CAST(@equipmentTypeId AS uuid),
              CAST(@createdBy AS uuid),
              CAST(@createdBy AS uuid),
              @note
            )
            RETURNING id
          '''),
          parameters: {
            'name': type.name,
            'kindId': kindId,
            'equipmentTypeId': equipmentTypeId,
            'createdBy': ownerId,
            'note': 'Демо-каталог: администратор',
          },
        );
        typeIds[type.name] = typeRows.first[0].toString();
      }
    }
    return typeIds;
  }

  Future<Map<String, String>> _seedExercises(
    String ownerId,
    Map<String, String> typeIds,
  ) async {
    final exerciseIds = <String, String>{};
    for (final kind in _kinds) {
      for (final type in kind.types) {
        for (final exercise in type.exercises) {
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
              'name': exercise,
              'repeatQty': kind.profile.repeatQty,
              'durationExec': kind.profile.durationExec,
              'durationRest': kind.profile.durationRest,
              'caloriesOut': kind.profile.caloriesOut,
              'typeId': typeIds[type.name],
              'createdBy': ownerId,
              'note': 'Демо-упражнение: администратор',
            },
          );
          exerciseIds[_exerciseKey(type.name, exercise)] = rows.first[0]
              .toString();
        }
      }
    }
    return exerciseIds;
  }

  Future<void> _seedSets(
    String ownerId,
    Map<String, String> levels,
    Map<String, String> exerciseIds,
  ) async {
    await _seedSet(
      ownerId: ownerId,
      name: 'Силовая база',
      description: 'Базовые силовые упражнения для старта.',
      levelId: levels['Новичок'],
      exerciseIds: [
        exerciseIds[_exerciseKey('Многосуставные (базовые)', 'Приседания')]!,
        exerciseIds[_exerciseKey('Многосуставные (базовые)', 'жим лёжа')]!,
        exerciseIds[_exerciseKey('Изометрические / статические', 'Планка')]!,
      ],
    );
    await _seedSet(
      ownerId: ownerId,
      name: 'Кардио и растяжка',
      description: 'Кардионагрузка и восстановление после тренировки.',
      levelId: levels['Опытный'],
      exerciseIds: [
        exerciseIds[_exerciseKey(
          'HIIT — высокоинтенсивный интервальный',
          'Бёрпи',
        )]!,
        exerciseIds[_exerciseKey('Циклические', 'Бег')]!,
        exerciseIds[_exerciseKey(
          'Статическая растяжка',
          'Наклон вперёд сидя',
        )]!,
      ],
    );
  }

  Future<void> _seedSet({
    required String ownerId,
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
        'name': name,
        'levelId': levelId,
        'description': description,
        'createdBy': ownerId,
        'note': 'Демо-набор: администратор',
      },
    );
    final setId = rows.first[0].toString();
    for (var position = 0; position < exerciseIds.length; position++) {
      final exerciseId = exerciseIds[position];
      await _connection.execute(
        Sql.named('''
          INSERT INTO set_exercises_templates_exercis_templates (
            set_exercises_template_id, exercis_template_id,
            position, created_by, updated_by
          )
          VALUES (
            CAST(@setId AS uuid), CAST(@exerciseId AS uuid),
            @position,
            CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
          ON CONFLICT (set_exercises_template_id, exercis_template_id)
          DO UPDATE SET position = EXCLUDED.position
        '''),
        parameters: {
          'setId': setId,
          'exerciseId': exerciseId,
          'position': position,
          'createdBy': ownerId,
        },
      );
    }
  }
}

String _exerciseKey(String typeName, String exerciseName) {
  return '$typeName|$exerciseName';
}

class _ExerciseProfile {
  const _ExerciseProfile({
    required this.repeatQty,
    required this.durationExec,
    required this.durationRest,
    required this.caloriesOut,
  });

  final int repeatQty;
  final double durationExec;
  final double durationRest;
  final double caloriesOut;
}

class _TypeDefinition {
  const _TypeDefinition(this.name, this.exercises);

  final String name;
  final List<String> exercises;
}

class _KindDefinition {
  const _KindDefinition(this.name, this.profile, this.types);

  final String name;
  final _ExerciseProfile profile;
  final List<_TypeDefinition> types;
}

const _strengthProfile = _ExerciseProfile(
  repeatQty: 10,
  durationExec: 30,
  durationRest: 60,
  caloriesOut: 8,
);

const _cardioProfile = _ExerciseProfile(
  repeatQty: 8,
  durationExec: 60,
  durationRest: 30,
  caloriesOut: 10,
);

const _flexibilityProfile = _ExerciseProfile(
  repeatQty: 1,
  durationExec: 45,
  durationRest: 15,
  caloriesOut: 3,
);

const _balanceProfile = _ExerciseProfile(
  repeatQty: 2,
  durationExec: 30,
  durationRest: 30,
  caloriesOut: 4,
);

const _functionalProfile = _ExerciseProfile(
  repeatQty: 10,
  durationExec: 45,
  durationRest: 45,
  caloriesOut: 8,
);

const _sportProfile = _ExerciseProfile(
  repeatQty: 8,
  durationExec: 45,
  durationRest: 60,
  caloriesOut: 9,
);

/// Основное оборудование для каждого типа упражнений.
const _equipmentByType = <String, String>{
  'Динамические, концентрические': 'Гантели',
  'Динамические, эксцентрические': 'Гантели',
  'Изометрические / статические': 'Коврик (мат)',
  'Многосуставные (базовые)': 'Штанга',
  'Односуставные (изолированные)': 'Гантели',
  'С собственным весом': 'Коврик (мат)',
  'Со свободными весами': 'Штанга',
  'На тренажёрах': 'Тренажер для жима ногами',
  'С эспандерами/резинками': 'Эспандер (резинка)',
  'На силу / гипертрофию / выносливость': 'Штанга',
  'LISS — низкоинтенсивное длительное': 'Эллиптический тренажер',
  'HIIT — высокоинтенсивный интервальный': 'Скакалка',
  'Фартлек': 'Беговая дорожка',
  'Циклические': 'Велотренажер',
  'Ациклические': 'Скакалка',
  'Аэробные': 'Беговая дорожка',
  'Анаэробные': 'Плиобокс',
  'Статическая растяжка': 'Коврик (мат)',
  'Динамическая растяжка': 'Коврик (мат)',
  'Баллистическая': 'Коврик (мат)',
  'PNF': 'Коврик (мат)',
  'Активная': 'Коврик (мат)',
  'Пассивная': 'Коврик (мат)',
  'Статический': 'Коврик (мат)',
  'Динамический': 'Коврик (мат)',
  'На нестабильной опоре': 'Фитбол',
  'С закрытыми глазами': 'Коврик (мат)',
  'Приседание': 'Гири',
  'Наклон': 'Штанга',
  'Тяга': 'Гири',
  'Жим': 'Гири',
  'Ротация': 'Медбол',
  'Переноска': 'Гири',
  'Комплексные': 'Гири',
  'Скорость': 'Беговая дорожка',
  'Прыгучесть': 'Плиобокс',
  'Сила': 'Штанга',
  'Координация': 'Степ для аэробики',
  'Выносливость': 'Беговая дорожка',
  'По виду спорта': 'Боксерский мешок',
};

const _kinds = <_KindDefinition>[
  _KindDefinition('Силовые упражнения', _strengthProfile, [
    _TypeDefinition('Динамические, концентрические', [
      'Подъём на бицепс',
      'жим ногами',
      'подтягивание вверх',
      'разгибание ног в тренажёре',
    ]),
    _TypeDefinition('Динамические, эксцентрические', [
      'Медленное опускание гантели',
      'негативные подтягивания',
      'медленное опускание в присед',
    ]),
    _TypeDefinition('Изометрические / статические', [
      'Планка',
      '«стульчик у стены» (wall sit)',
      'удержание гантели на полусогнутой руке',
      'удержание полуприседа',
    ]),
    _TypeDefinition('Многосуставные (базовые)', [
      'Приседания',
      'становая тяга',
      'жим лёжа',
      'выпады',
      'тяга в наклоне',
    ]),
    _TypeDefinition('Односуставные (изолированные)', [
      'Сгибание рук на бицепс',
      'разгибание ног',
      'подъём на носки',
      'сведения в тренажёре',
    ]),
    _TypeDefinition('С собственным весом', [
      'Отжимания',
      'подтягивания',
      'приседания',
      'выпады',
      'планка',
    ]),
    _TypeDefinition('Со свободными весами', [
      'Присед со штангой',
      'жим гантелей',
      'румынская тяга',
      'махи гирей',
    ]),
    _TypeDefinition('На тренажёрах', [
      'Жим ногами',
      'тяга верхнего блока',
      'разгибание ног',
      'кроссовер',
    ]),
    _TypeDefinition('С эспандерами/резинками', [
      'Тяга резинки к поясу',
      'разведение рук с резинкой',
      'приседания с резинкой',
    ]),
    _TypeDefinition('На силу / гипертрофию / выносливость', []),
  ]),
  _KindDefinition('Кардиоупражнения', _cardioProfile, [
    _TypeDefinition('LISS — низкоинтенсивное длительное', [
      'Быстрая ходьба',
      'велотренажёр',
      'плавание',
      'эллипс',
    ]),
    _TypeDefinition('HIIT — высокоинтенсивный интервальный', [
      'Бёрпи',
      'спринты',
      'прыжки на скакалке интервалами',
      'махи гирей',
    ]),
    _TypeDefinition('Фартлек', [
      'Бег с чередованием ускорений и спокойного темпа',
    ]),
    _TypeDefinition('Циклические', [
      'Бег',
      'ходьба',
      'велосипед',
      'плавание',
      'гребля',
    ]),
    _TypeDefinition('Ациклические', [
      'Бёрпи',
      'прыжки',
      'махи гирей',
      'скакалка',
    ]),
    _TypeDefinition('Аэробные', [
      'Длительный бег',
      'ходьба',
      'плавание в умеренном темпе',
    ]),
    _TypeDefinition('Анаэробные', [
      'Спринт',
      'прыжковые интервалы',
      'тяжёлые короткие подходы',
    ]),
  ]),
  _KindDefinition('Упражнения на гибкость', _flexibilityProfile, [
    _TypeDefinition('Статическая растяжка', [
      'Наклон вперёд сидя',
      'растяжка квадрицепса стоя',
      '«голубь»',
      'растяжка груди у стены',
    ]),
    _TypeDefinition('Динамическая растяжка', [
      'Махи ногами',
      'круги руками',
      'выпады с ротацией корпуса',
    ]),
    _TypeDefinition('Баллистическая', [
      'Пружинящие наклоны',
      'махи с увеличением амплитуды',
    ]),
    _TypeDefinition('PNF', [
      'Растяжка с напряжением и последующим расслаблением мышцы',
    ]),
    _TypeDefinition('Активная', [
      'Подъём ноги без опоры',
      'удержание ноги в поднятом положении',
    ]),
    _TypeDefinition('Пассивная', [
      'Шпагат с опорой',
      'растяжка с помощью партнёра',
    ]),
  ]),
  _KindDefinition('Упражнения на баланс', _balanceProfile, [
    _TypeDefinition('Статический', [
      'Стойка на одной ноге',
      '«ласточка»',
      'удержание равновесия на одной ноге',
    ]),
    _TypeDefinition('Динамический', [
      'Ходьба по линии',
      'выпады с поворотом',
      'перенос веса с ноги на ногу',
    ]),
    _TypeDefinition('На нестабильной опоре', [
      'Приседания на BOSU',
      'стойка на балансировочной подушке',
    ]),
    _TypeDefinition('С закрытыми глазами', [
      'Стойка на одной ноге с закрытыми глазами',
      'перенос веса с закрытыми глазами',
    ]),
  ]),
  _KindDefinition('Функциональные упражнения', _functionalProfile, [
    _TypeDefinition('Приседание', [
      'Присед',
      'гоблет-присед',
      'присед с выпрыгиванием',
    ]),
    _TypeDefinition('Наклон', [
      'Румынская тяга',
      'наклон с гирей',
      'наклон с резинкой',
    ]),
    _TypeDefinition('Тяга', ['Тяга к поясу', 'подтягивание', 'тяга резинки']),
    _TypeDefinition('Жим', ['Отжимания', 'жим стоя', 'жим гирь']),
    _TypeDefinition('Ротация', ['Русский твист', 'повороты корпуса с мячом']),
    _TypeDefinition('Переноска', ['Фермерская ходьба', 'переноска чемодана']),
    _TypeDefinition('Комплексные', ['Бёрпи', 'трастер', 'турецкий подъём']),
  ]),
  _KindDefinition('Спортивно-ориентированные упражнения', _sportProfile, [
    _TypeDefinition('Скорость', ['Спринты', 'беговые ускорения']),
    _TypeDefinition('Прыгучесть', ['Прыжки в длину', 'запрыгивания на тумбу']),
    _TypeDefinition('Сила', ['Присед', 'тяга', 'жим']),
    _TypeDefinition('Координация', [
      'Челночный бег',
      'работа на координационной лестнице',
    ]),
    _TypeDefinition('Выносливость', [
      'Интервальный бег',
      'круговая тренировка',
    ]),
    _TypeDefinition('По виду спорта', [
      'Удары',
      'броски',
      'ведение мяча',
      'специфические связки',
    ]),
  ]),
];
