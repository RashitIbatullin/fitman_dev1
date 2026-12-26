import 'package:fitman_backend/logging/app_logger.dart';
import 'package:postgres/postgres.dart';

/// Создаёт централизованный демо-каталог видов, типов и упражнений
/// под авторством администратора.
class ExerciseSeeder {
  ExerciseSeeder(this._connection);

  final Connection _connection;

  /// Названия демо-планов; используются и при привязке слотов.
  static const planStrengthStartName = 'Силовой старт';
  static const planCardioName = 'Кардио-марафон';
  static const planMiniGroupName = 'Мини-группа: тонус';
  static const planIndividualYearName = 'Индивидуальный год';

  Future<ExerciseSeedResult> seed({
    required String adminId,
    required Map<String, String> levels,
    Map<String, String> goals = const {},
  }) async {
    final equipmentRows = await _connection.execute(
      'SELECT id, name FROM equipment_types',
    );
    final equipmentIds = {
      for (final row in equipmentRows) row[1].toString(): row[0].toString(),
    };
    final typeIds = await _seedKindsAndTypes(adminId, equipmentIds);
    final exerciseIds = await _seedExercises(adminId, typeIds);
    final setIds = await _seedSets(adminId, levels, exerciseIds);
    final planIds = await _seedPlans(
      ownerId: adminId,
      goals: goals,
      setIds: setIds,
    );
    appLog.info(
      '   🏋️ Создан демо-каталог упражнений: '
      '${_kinds.length} видов, ${typeIds.length} типов, '
      '${exerciseIds.length} упражнений, ${setIds.length} наборов, '
      '${planIds.length} планов',
    );
    return ExerciseSeedResult(setIds: setIds, planIds: planIds);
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
        final equipmentTypeId =
            equipmentName == null ? null : equipmentIds[equipmentName];
        if (equipmentName != null && equipmentTypeId == null) {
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
                @name, CAST(@repeatQty AS integer), @durationExec,
                @durationRest, @caloriesOut,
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

  Future<Map<String, String>> _seedSets(
    String ownerId,
    Map<String, String> levels,
    Map<String, String> exerciseIds,
  ) async {
    final setIds = <String, String>{};
    setIds['Силовая база'] = await _seedSet(
      ownerId: ownerId,
      name: 'Силовая база',
      description: 'Базовые силовые упражнения для старта.',
      levelId: levels['Новичок'],
      exerciseIds: [
        exerciseIds[_exerciseKey('Многосуставные (базовые)', 'Приседания')]!,
        exerciseIds[_exerciseKey('Многосуставные (базовые)', 'Жим лёжа')]!,
        exerciseIds[_exerciseKey('Изометрические / статические', 'Планка')]!,
      ],
    );
    setIds['Кардио и растяжка'] = await _seedSet(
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
    setIds['Верх тела'] = await _seedSet(
      ownerId: ownerId,
      name: 'Верх тела',
      description: 'Упражнения для груди, спины и рук.',
      levelId: levels['Опытный'],
      exerciseIds: [
        exerciseIds[_exerciseKey('С собственным весом', 'Отжимания')]!,
        exerciseIds[_exerciseKey('Со свободными весами', 'Жим гантелей')]!,
        exerciseIds[_exerciseKey('На тренажёрах', 'Тяга верхнего блока')]!,
      ],
    );
    setIds['Ноги и ягодицы'] = await _seedSet(
      ownerId: ownerId,
      name: 'Ноги и ягодицы',
      description: 'Базовые упражнения для нижней части тела.',
      levelId: levels['Новичок'],
      exerciseIds: [
        exerciseIds[_exerciseKey('Многосуставные (базовые)', 'Приседания')]!,
        exerciseIds[_exerciseKey('Многосуставные (базовые)', 'Выпады')]!,
        exerciseIds[_exerciseKey(
          'Односуставные (изолированные)',
          'Подъём на носки',
        )]!,
      ],
    );
    setIds['Функциональный круг'] = await _seedSet(
      ownerId: ownerId,
      name: 'Функциональный круг',
      description: 'Круговая функциональная тренировка.',
      levelId: levels['Продвинутый'],
      exerciseIds: [
        exerciseIds[_exerciseKey(
          'HIIT — высокоинтенсивный интервальный',
          'Бёрпи',
        )]!,
        exerciseIds[_exerciseKey('Со свободными весами', 'Махи гирей')]!,
        exerciseIds[_exerciseKey('Изометрические / статические', 'Планка')]!,
      ],
    );
    setIds['Баланс и кор'] = await _seedSet(
      ownerId: ownerId,
      name: 'Баланс и кор',
      description: 'Упражнения на равновесие и мышцы корпуса.',
      levelId: levels['Опытный'],
      exerciseIds: [
        exerciseIds[_exerciseKey('Статический', 'Стойка на одной ноге')]!,
        exerciseIds[_exerciseKey('Статический', 'Ласточка')]!,
        exerciseIds[_exerciseKey('Ротация', 'Русский твист')]!,
      ],
    );
    setIds['Танцы K-pop'] = await _seedSet(
      ownerId: ownerId,
      name: 'Танцы K-pop',
      description: 'Танцевальный набор в стиле K-pop: хип-хоп, джаз-фанк, '
          'вог, хаус и брейк-данс.',
      levelId: levels['Новичок'],
      exerciseIds: [
        exerciseIds[_exerciseKey(
          'Танцевальные направления',
          'Танцы - K-pop',
        )]!,
        exerciseIds[_exerciseKey(
          'Танцевальные направления',
          'Танцы - Хип-хоп',
        )]!,
        exerciseIds[_exerciseKey(
          'Танцевальные направления',
          'Танцы - Джаз-фанк',
        )]!,
        exerciseIds[_exerciseKey(
          'Танцевальные направления',
          'Танцы - Вог',
        )]!,
        exerciseIds[_exerciseKey(
          'Танцевальные направления',
          'Танцы - Хаус',
        )]!,
        exerciseIds[_exerciseKey(
          'Танцевальные направления',
          'Танцы - Брейк-данс',
        )]!,
      ],
    );
    return setIds;
  }

  Future<String> _seedSet({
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
    return setId;
  }

  Future<Map<String, String>> _seedPlans({
    required String ownerId,
    required Map<String, String> goals,
    required Map<String, String> setIds,
  }) async {
    final planIds = <String, String>{};
    planIds[planStrengthStartName] = await _seedPlan(
      ownerId: ownerId,
      name: planStrengthStartName,
      goalId: goals['Набор мышечной массы и силы'],
      description: 'Базовый силовой план для старта.',
      trainingFormat: 0,
      planningHorizon: 2,
      setIds: [setIds['Силовая база']!, setIds['Верх тела']!],
    );
    planIds[planCardioName] = await _seedPlan(
      ownerId: ownerId,
      name: planCardioName,
      goalId: goals['Снижение веса и оздоровление'],
      description: 'Кардиоплан на сезон для выносливости.',
      trainingFormat: 0,
      planningHorizon: 3,
      setIds: [setIds['Кардио и растяжка']!, setIds['Функциональный круг']!],
    );
    planIds[planMiniGroupName] = await _seedPlan(
      ownerId: ownerId,
      name: planMiniGroupName,
      goalId: goals['Поддержание формы и улучшение рельефа'],
      description: 'Недельный план для мини-группы.',
      trainingFormat: 2,
      planningHorizon: 1,
      setIds: [setIds['Ноги и ягодицы']!, setIds['Баланс и кор']!],
    );
    planIds[planIndividualYearName] = await _seedPlan(
      ownerId: ownerId,
      name: planIndividualYearName,
      goalId: goals['Набор мышечной массы и силы'],
      description: 'Годовой индивидуальный план.',
      trainingFormat: 1,
      planningHorizon: 4,
      setIds: [
        setIds['Силовая база']!,
        setIds['Верх тела']!,
        setIds['Ноги и ягодицы']!,
      ],
    );
    return planIds;
  }

  Future<String> _seedPlan({
    required String ownerId,
    required String name,
    required String? goalId,
    required String description,
    required int trainingFormat,
    required int planningHorizon,
    required List<String> setIds,
  }) async {
    final rows = await _connection.execute(
      Sql.named('''
        INSERT INTO training_plan_templates (
          name, goal_training_id, description, training_format,
          planning_horizon, is_public, created_by, updated_by, note
        )
        VALUES (
          @name, CAST(@goalId AS uuid), @description, @trainingFormat,
          @planningHorizon, TRUE, CAST(@createdBy AS uuid),
          CAST(@createdBy AS uuid), @note
        )
        RETURNING id
      '''),
      parameters: {
        'name': name,
        'goalId': goalId,
        'description': description,
        'trainingFormat': trainingFormat,
        'planningHorizon': planningHorizon,
        'createdBy': ownerId,
        'note': 'Демо-план: администратор',
      },
    );
    final planId = rows.first[0].toString();
    for (var position = 0; position < setIds.length; position++) {
      await _connection.execute(
        Sql.named('''
          INSERT INTO training_plan__templates_set_exercises_templates (
            training_plan_template_id, set_exercises_template_id,
            position, created_by, updated_by
          )
          VALUES (
            CAST(@planId AS uuid), CAST(@setId AS uuid),
            @position, CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
          )
          ON CONFLICT (training_plan_template_id, set_exercises_template_id)
          DO UPDATE SET position = EXCLUDED.position
        '''),
        parameters: {
          'planId': planId,
          'setId': setIds[position],
          'position': position,
          'createdBy': ownerId,
        },
      );
    }
    return planId;
  }
}

class ExerciseSeedResult {
  const ExerciseSeedResult({required this.setIds, required this.planIds});

  final Map<String, String> setIds;
  final Map<String, String> planIds;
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

  final int? repeatQty;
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
  durationExec: 5,
  durationRest: 2,
  caloriesOut: 30,
);

const _cardioProfile = _ExerciseProfile(
  repeatQty: null,
  durationExec: 10,
  durationRest: 2,
  caloriesOut: 90,
);

const _flexibilityProfile = _ExerciseProfile(
  repeatQty: null,
  durationExec: 5,
  durationRest: 2,
  caloriesOut: 15,
);

const _balanceProfile = _ExerciseProfile(
  repeatQty: null,
  durationExec: 5,
  durationRest: 2,
  caloriesOut: 20,
);

const _functionalProfile = _ExerciseProfile(
  repeatQty: 10,
  durationExec: 5,
  durationRest: 2,
  caloriesOut: 35,
);

const _sportProfile = _ExerciseProfile(
  repeatQty: 8,
  durationExec: 5,
  durationRest: 2,
  caloriesOut: 40,
);

const _danceProfile = _ExerciseProfile(
  repeatQty: null,
  durationExec: 10,
  durationRest: 2,
  caloriesOut: 70,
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
      'Жим ногами',
      'Подтягивание вверх',
      'Разгибание ног в тренажёре',
    ]),
    _TypeDefinition('Динамические, эксцентрические', [
      'Медленное опускание гантели',
      'Негативные подтягивания',
      'Медленное опускание в присед',
    ]),
    _TypeDefinition('Изометрические / статические', [
      'Планка',
      'Стульчик у стены (wall sit)',
      'Удержание гантели на полусогнутой руке',
      'Удержание полуприседа',
    ]),
    _TypeDefinition('Многосуставные (базовые)', [
      'Приседания',
      'Становая тяга',
      'Жим лёжа',
      'Выпады',
      'Тяга в наклоне',
    ]),
    _TypeDefinition('Односуставные (изолированные)', [
      'Сгибание рук на бицепс',
      'Разгибание ног',
      'Подъём на носки',
      'Сведения в тренажёре',
    ]),
    _TypeDefinition('С собственным весом', [
      'Отжимания',
      'Подтягивания',
      'Приседания',
      'Выпады',
      'Планка',
    ]),
    _TypeDefinition('Со свободными весами', [
      'Присед со штангой',
      'Жим гантелей',
      'Румынская тяга',
      'Махи гирей',
    ]),
    _TypeDefinition('На тренажёрах', [
      'Жим ногами',
      'Тяга верхнего блока',
      'Разгибание ног',
      'Кроссовер',
    ]),
    _TypeDefinition('С эспандерами/резинками', [
      'Тяга резинки к поясу',
      'Разведение рук с резинкой',
      'Приседания с резинкой',
    ]),
    _TypeDefinition('На силу / гипертрофию / выносливость', []),
  ]),
  _KindDefinition('Кардиоупражнения', _cardioProfile, [
    _TypeDefinition('LISS — низкоинтенсивное длительное', [
      'Быстрая ходьба',
      'Велотренажёр',
      'Плавание',
      'Эллипс',
    ]),
    _TypeDefinition('HIIT — высокоинтенсивный интервальный', [
      'Бёрпи',
      'Спринты',
      'Прыжки на скакалке интервалами',
      'Махи гирей',
    ]),
    _TypeDefinition('Фартлек', [
      'Бег с чередованием ускорений и спокойного темпа',
    ]),
    _TypeDefinition('Циклические', [
      'Бег',
      'Ходьба',
      'Велосипед',
      'Плавание',
      'Гребля',
    ]),
    _TypeDefinition('Ациклические', [
      'Бёрпи',
      'Прыжки',
      'Махи гирей',
      'Скакалка',
    ]),
    _TypeDefinition('Аэробные', [
      'Длительный бег',
      'Ходьба',
      'Плавание в умеренном темпе',
    ]),
    _TypeDefinition('Анаэробные', [
      'Спринт',
      'Прыжковые интервалы',
      'Тяжёлые короткие подходы',
    ]),
  ]),
  _KindDefinition('Упражнения на гибкость', _flexibilityProfile, [
    _TypeDefinition('Статическая растяжка', [
      'Наклон вперёд сидя',
      'Растяжка квадрицепса стоя',
      'Голубь',
      'Растяжка груди у стены',
    ]),
    _TypeDefinition('Динамическая растяжка', [
      'Махи ногами',
      'Круги руками',
      'Выпады с ротацией корпуса',
    ]),
    _TypeDefinition('Баллистическая', [
      'Пружинящие наклоны',
      'Махи с увеличением амплитуды',
    ]),
    _TypeDefinition('PNF', [
      'Растяжка с напряжением и последующим расслаблением мышцы',
    ]),
    _TypeDefinition('Активная', [
      'Подъём ноги без опоры',
      'Удержание ноги в поднятом положении',
    ]),
    _TypeDefinition('Пассивная', [
      'Шпагат с опорой',
      'Растяжка с помощью партнёра',
    ]),
  ]),
  _KindDefinition('Упражнения на баланс', _balanceProfile, [
    _TypeDefinition('Статический', [
      'Стойка на одной ноге',
      'Ласточка',
      'Удержание равновесия на одной ноге',
    ]),
    _TypeDefinition('Динамический', [
      'Ходьба по линии',
      'Выпады с поворотом',
      'Перенос веса с ноги на ногу',
    ]),
    _TypeDefinition('На нестабильной опоре', [
      'Приседания на BOSU',
      'Стойка на балансировочной подушке',
    ]),
    _TypeDefinition('С закрытыми глазами', [
      'Стойка на одной ноге с закрытыми глазами',
      'Перенос веса с закрытыми глазами',
    ]),
  ]),
  _KindDefinition('Функциональные упражнения', _functionalProfile, [
    _TypeDefinition('Приседание', [
      'Присед',
      'Гоблет-присед',
      'Присед с выпрыгиванием',
    ]),
    _TypeDefinition('Наклон', [
      'Румынская тяга',
      'Наклон с гирей',
      'Наклон с резинкой',
    ]),
    _TypeDefinition('Тяга', ['Тяга к поясу', 'Подтягивание', 'Тяга резинки']),
    _TypeDefinition('Жим', ['Отжимания', 'Жим стоя', 'Жим гирь']),
    _TypeDefinition('Ротация', ['Русский твист', 'Повороты корпуса с мячом']),
    _TypeDefinition('Переноска', ['Фермерская ходьба', 'Переноска чемодана']),
    _TypeDefinition('Комплексные', ['Бёрпи', 'Трастер', 'Турецкий подъём']),
  ]),
  _KindDefinition('Спортивно-ориентированные упражнения', _sportProfile, [
    _TypeDefinition('Скорость', ['Спринты', 'Беговые ускорения']),
    _TypeDefinition('Прыгучесть', ['Прыжки в длину', 'Запрыгивания на тумбу']),
    _TypeDefinition('Сила', ['Присед', 'Тяга', 'Жим']),
    _TypeDefinition('Координация', [
      'Челночный бег',
      'Работа на координационной лестнице',
    ]),
    _TypeDefinition('Выносливость', [
      'Интервальный бег',
      'Круговая тренировка',
    ]),
    _TypeDefinition('По виду спорта', [
      'Удары',
      'Броски',
      'Ведение мяча',
      'Специфические связки',
    ]),
  ]),
  _KindDefinition('Танцевальные упражнения', _danceProfile, [
    _TypeDefinition('Танцевальные направления', [
      'Танцы - K-pop',
      'Танцы - Зумба',
      'Танцы - Хип-хоп',
      'Танцы - Латина',
      'Танцы - Сальса',
      'Танцы - Бачата',
      'Танцы - Ча-ча-ча',
      'Танцы - Реггетон',
      'Танцы - Джаз-фанк',
      'Танцы - Контемпорари',
      'Танцы - Вог',
      'Танцы - Брейк-данс',
      'Танцы - Хаус',
      'Танцы - Тверк',
      'Танцы - Фламенко',
    ]),
  ]),
];
