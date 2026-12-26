import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';
import '../../equipment/screens/type/equipment_type_detail_screen.dart';
import '../../equipment/providers/equipment/equipment_provider.dart';
import '../providers/catalog_providers.dart';
import '../ui/catalog_form_screen.dart';
import '../ui/catalog_screen_config.dart';

const _levelHint =
    'Значения: Новичок, Опытный, Продвинутый. Уровень влияет на расчёт '
    'ккал: новичок тратит больше, продвинутый — меньше; множители уровня '
    'задаются в справочнике уровней, а для набора можно задать свой.';

String _userName(User user) {
  return [
    user.lastName,
    user.firstName,
    user.middleName,
  ].where((part) => part != null && part.isNotEmpty).join(' ');
}

List<CatalogOption> _userOptions(WidgetRef ref, {required bool pedagogy}) {
  final users = ref.watch(catalogUsersProvider).valueOrNull ?? const <User>[];
  const staffRoles = {'admin', 'manager', 'trainer', 'instructor'};
  const trainingRoles = {'trainer', 'instructor'};
  final allowed = pedagogy ? trainingRoles : staffRoles;
  final result =
      users
          .where(
            (user) => user.roles.any((role) => allowed.contains(role.name)),
          )
          .map((user) => CatalogOption(user.id, _userName(user)))
          .toList()
        ..sort((a, b) => a.label.compareTo(b.label));
  return result;
}

List<CatalogOption> _kindOptions(WidgetRef ref) {
  final items =
      ref.watch(exerciseKindsCatalogProvider(false)).valueOrNull ??
      const <ExerciseKind>[];
  return [for (final item in items) CatalogOption(item.id, item.name)];
}

List<CatalogOption> _typeOptions(WidgetRef ref) {
  final items =
      ref.watch(exerciseTypesCatalogProvider(false)).valueOrNull ??
      const <ExerciseType>[];
  return [
    for (final item in items)
      CatalogOption(
        item.id,
        item.name,
        caloriesPerMinute: ExerciseCalories.ratePerMinute(item.kindName),
      ),
  ];
}

List<CatalogOption> _levelOptions(WidgetRef ref) {
  final items =
      ref.watch(levelsCatalogProvider(false)).valueOrNull ??
      const <LevelTraining>[];
  return [
    for (final item in items)
      CatalogOption(
        item.id,
        item.name,
        calorieMultiplier: item.calorieMultiplier,
      ),
  ];
}

List<String> _levelNames(WidgetRef ref) {
  final items =
      ref.watch(levelsCatalogProvider(false)).valueOrNull ??
      const <LevelTraining>[];
  return [for (final item in items) item.name];
}

List<String> _kindNames(WidgetRef ref) {
  final items =
      ref.watch(exerciseKindsCatalogProvider(false)).valueOrNull ??
      const <ExerciseKind>[];
  return [for (final item in items) item.name];
}

List<String> _typeNames(WidgetRef ref) {
  final items =
      ref.watch(exerciseTypesCatalogProvider(false)).valueOrNull ??
      const <ExerciseType>[];
  return [for (final item in items) item.name];
}

List<String> _goalNames(WidgetRef ref) {
  final items =
      ref.watch(goalsCatalogProvider(false)).valueOrNull ??
      const <GoalTraining>[];
  return [for (final item in items) item.name];
}

List<CatalogOption> _goalOptions(WidgetRef ref) {
  final items =
      ref.watch(goalsCatalogProvider(false)).valueOrNull ??
      const <GoalTraining>[];
  return [for (final item in items) CatalogOption(item.id, item.name)];
}

List<CatalogOption> _exerciseOptions(WidgetRef ref) {
  final items =
      ref.watch(exercisesCatalogProvider(false)).valueOrNull ??
      const <ExerciseTemplate>[];
  final types =
      ref.watch(exerciseTypesCatalogProvider(false)).valueOrNull ??
      const <ExerciseType>[];
  final typeRates = {
    for (final type in types)
      type.id: ExerciseCalories.ratePerMinute(type.kindName),
  };
  return [
    for (final item in items)
      CatalogOption(
        item.id,
        item.name,
        repeatQty: item.repeatQty,
        durationExec: item.durationExec,
        durationRest: item.durationRest,
        caloriesOut: item.caloriesOut,
        caloriesPerMinute: item.typeId == null ? null : typeRates[item.typeId],
      ),
  ];
}

double? _typeCaloriesPerMinute(WidgetRef ref, String? typeId) {
  if (typeId == null || typeId.isEmpty) return null;
  final types =
      ref.read(exerciseTypesCatalogProvider(false)).valueOrNull ??
      const <ExerciseType>[];
  for (final type in types) {
    if (type.id == typeId) {
      return ExerciseCalories.ratePerMinute(type.kindName);
    }
  }
  return null;
}

List<CatalogOption> _setOptions(WidgetRef ref) {
  final items =
      ref.watch(exerciseSetsCatalogProvider(false)).valueOrNull ??
      const <ExerciseSet>[];
  return [for (final item in items) CatalogOption(item.id, item.name)];
}

List<CatalogOption> _equipmentTypeOptions(WidgetRef ref) {
  final items =
      ref.watch(allEquipmentTypesProvider).valueOrNull ??
      const <EquipmentType>[];
  return [for (final item in items) CatalogOption(item.id, item.name)];
}

String _formatDateTime(String? value, {bool withTime = true}) {
  if (value == null || value.isEmpty) return '';
  final parsed = DateTime.tryParse(value)?.toLocal();
  if (parsed == null) return value;
  String two(int v) => v.toString().padLeft(2, '0');
  final date = '${two(parsed.day)}.${two(parsed.month)}.${parsed.year}';
  if (!withTime) return date;
  return '$date ${two(parsed.hour)}:${two(parsed.minute)}';
}

String _number(double value) {
  final rounded = value.roundToDouble();
  if (value == rounded) return rounded.toInt().toString();
  return value.toStringAsFixed(1).replaceAll('.', ',');
}

String _educationLabel(int value) {
  switch (value) {
    case 0:
      return 'Высшее';
    case 1:
      return 'Среднее';
    case 2:
      return 'Курсы';
    default:
      return 'Не указано';
  }
}

String _specializationLabel(int value) {
  switch (value) {
    case 0:
      return 'Фитнес';
    case 1:
      return 'Йога';
    case 2:
      return 'Реабилитация';
    default:
      return 'Не указана';
  }
}

String _trainingFormatLabel(int value) {
  switch (value) {
    case 1:
      return 'Индивидуальный';
    case 2:
      return 'Мини-группа';
    case 3:
      return 'Групповой';
    default:
      return 'Универсальный';
  }
}

String _planningHorizonLabel(int value) {
  switch (value) {
    case 2:
      return '2–6 недель';
    case 3:
      return 'Сезон';
    case 4:
      return 'Год';
    default:
      return 'Недельный';
  }
}

const _educationOptions = [
  CatalogOption('0', 'Высшее'),
  CatalogOption('1', 'Среднее'),
  CatalogOption('2', 'Курсы'),
];

const _specializationOptions = [
  CatalogOption('0', 'Фитнес'),
  CatalogOption('1', 'Йога'),
  CatalogOption('2', 'Реабилитация'),
];

const _trainingFormatOptions = [
  CatalogOption('0', 'Универсальный'),
  CatalogOption('1', 'Индивидуальный'),
  CatalogOption('3', 'Групповой'),
  CatalogOption('2', 'Мини-группа'),
];

const _planningHorizonOptions = [
  CatalogOption('1', 'Недельный'),
  CatalogOption('2', '2–6 недель'),
  CatalogOption('3', 'Сезон'),
  CatalogOption('4', 'Год'),
];

final goalsCatalogConfig = CatalogScreenConfig<GoalTraining>(
  path: 'goals-training',
  resource: 'catalog.goals_training',
  title: 'Цели тренировок',
  singular: 'Цель тренировки',
  createTitle: 'Создание цели тренировки',
  icon: Icons.flag,
  listOnly: true,
  provider: goalsCatalogProvider,
  parse: GoalTraining.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  groupOf: (_) => '',
  metricOf: (item) => item.note ?? '',
  searchTextOf: (item) => '${item.name} ${item.note ?? ''}',
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Раздел',
  fields: const [
    CatalogFieldSpec(key: 'name', label: 'Наименование', required: true),
    CatalogFieldSpec(key: 'note', label: 'Примечание'),
  ],
  extraStatLabel: 'С примечанием',
  extraStatValue: (all) =>
      all.where((item) => item.note != null).length.toString(),
);

final levelsCatalogConfig = CatalogScreenConfig<LevelTraining>(
  path: 'levels-training',
  resource: 'catalog.levels_training',
  title: 'Уровни фитнес-подготовки',
  singular: 'Уровень подготовки',
  createTitle: 'Создание уровня подготовки',
  icon: Icons.trending_up,
  provider: levelsCatalogProvider,
  parse: LevelTraining.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  groupOf: (_) => '',
  metricOf: (item) => 'Множитель ккал: ${_number(item.calorieMultiplier)}',
  searchTextOf: (item) =>
      '${item.name} ${item.description ?? ''} ${item.note ?? ''}',
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Раздел',
  fields: const [
    CatalogFieldSpec(key: 'name', label: 'Наименование', required: true),
    CatalogFieldSpec(
      key: 'description',
      label: 'Описание',
      kind: CatalogFieldKind.multiline,
    ),
    CatalogFieldSpec(
      key: 'calorieMultiplier',
      label: 'Множитель ккал',
      kind: CatalogFieldKind.decimal,
      hint: '1.0 — базовый расход',
    ),
    CatalogFieldSpec(key: 'note', label: 'Примечание'),
  ],
  extraStatLabel: 'Уровней всего',
  extraStatValue: (all) => all.length.toString(),
);

final exerciseKindsCatalogConfig = CatalogScreenConfig<ExerciseKind>(
  path: 'exercise-kinds',
  resource: 'catalog.exercise_kinds',
  title: 'Виды упражнений',
  singular: 'Вид упражнения',
  createTitle: 'Создание вида упражнения',
  icon: Icons.directions_run,
  listOnly: true,
  provider: exerciseKindsCatalogProvider,
  parse: ExerciseKind.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  groupOf: (_) => '',
  metricOf: (item) => item.note ?? '',
  searchTextOf: (item) => '${item.name} ${item.note ?? ''}',
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Раздел',
  fields: const [
    CatalogFieldSpec(key: 'name', label: 'Наименование', required: true),
    CatalogFieldSpec(key: 'note', label: 'Примечание'),
  ],
  extraStatLabel: 'С примечанием',
  extraStatValue: (all) =>
      all.where((item) => item.note != null).length.toString(),
);

final exerciseTypesCatalogConfig = CatalogScreenConfig<ExerciseType>(
  path: 'exercise-types',
  resource: 'catalog.exercise_types',
  title: 'Типы упражнений',
  singular: 'Тип упражнения',
  createTitle: 'Создание типа упражнения',
  icon: Icons.list_alt,
  provider: exerciseTypesCatalogProvider,
  parse: ExerciseType.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  viewTitleOf: (item) => 'Тип: ${item.name}',
  groupOf: (item) => item.kindName ?? 'Без вида',
  metricOf: (item) {
    final equipment = item.equipmentTypeName == null
        ? 'Оборудование не указано'
        : 'Оборудование: ${item.equipmentTypeName}';
    final access = item.isPublic ? 'Видимость всем' : 'Только автору';
    return '$equipment · $access';
  },
  searchTextOf: (item) =>
      '${item.name} ${item.kindName ?? ''} ${item.equipmentTypeName ?? ''} '
      '${item.createdByName ?? ''}',
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Вид упражнения',
  groupOptions: _kindNames,
  fields: const [
    CatalogFieldSpec(key: 'name', label: 'Наименование', required: true),
    CatalogFieldSpec(
      key: 'kindId',
      label: 'Вид упражнения',
      kind: CatalogFieldKind.select,
      required: true,
      options: _kindOptions,
      lookup: _openExerciseKindCard,
    ),
    CatalogFieldSpec(
      key: 'equipmentTypeId',
      label: 'Тип оборудования',
      kind: CatalogFieldKind.select,
      allowEmpty: true,
      options: _equipmentTypeOptions,
      lookup: _openEquipmentTypeCard,
    ),
    CatalogFieldSpec(
      key: 'isPublic',
      label: 'Видимость всем',
      kind: CatalogFieldKind.boolean,
      adminOnly: true,
      defaultBool: false,
    ),
    CatalogFieldSpec(key: 'note', label: 'Примечание'),
    CatalogFieldSpec(key: 'createdByName', label: 'Автор', readOnly: true),
  ],
  extraStatLabel: 'С оборудованием',
  extraStatValue: (all) =>
      all.where((item) => item.equipmentTypeId != null).length.toString(),
);

final exercisesCatalogConfig = CatalogScreenConfig<ExerciseTemplate>(
  path: 'exercises',
  resource: 'catalog.exercises',
  title: 'Упражнения',
  singular: 'Упражнение',
  createTitle: 'Создание упражнения',
  icon: Icons.accessibility,
  provider: exercisesCatalogProvider,
  parse: ExerciseTemplate.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  viewTitleOf: (item) => 'Упражнение: ${item.name}',
  groupOf: (item) => item.typeName ?? 'Без типа',
  metricOf: (item) {
    final parts = <String>[
      if (item.repeatQty != null) 'Повторы: ${item.repeatQty}',
      if (item.durationExec != null)
        'Время: ${_number(item.durationExec!)} мин',
      if (item.durationRest != null)
        'Отдых: ${_number(item.durationRest!)} мин',
      if (item.caloriesOut != null) '${_number(item.caloriesOut!)} ккал',
      if (item.isGroup) 'Групповое',
      item.isPublic ? 'Видимость всем' : 'Только автору',
    ];
    return parts.join(' · ');
  },
  searchTextOf: (item) =>
      '${item.name} ${item.typeName ?? ''} ${item.note ?? ''} '
      '${item.createdByName ?? ''}',
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Тип упражнения',
  groupOptions: _typeNames,
  fields: const [
    CatalogFieldSpec(key: 'name', label: 'Наименование', required: true),
    CatalogFieldSpec(
      key: 'typeId',
      label: 'Тип упражнения',
      kind: CatalogFieldKind.select,
      required: true,
      options: _typeOptions,
      lookup: _openExerciseTypeCard,
    ),
    CatalogFieldSpec(
      key: 'repeatQty',
      label: 'Количество повторов',
      kind: CatalogFieldKind.integer,
    ),
    CatalogFieldSpec(
      key: 'durationExec',
      label: 'Время выполнения, мин',
      kind: CatalogFieldKind.decimal,
    ),
    CatalogFieldSpec(
      key: 'durationRest',
      label: 'Время отдыха, мин',
      kind: CatalogFieldKind.decimal,
    ),
    CatalogFieldSpec(
      key: 'caloriesOut',
      label: 'Расход, ккал',
      kind: CatalogFieldKind.decimal,
      readOnly: true,
      calculatedFrom: 'durationExec',
      rateFrom: 'typeId',
      optionRate: _typeCaloriesPerMinute,
    ),
    CatalogFieldSpec(
      key: 'isGroup',
      label: 'Групповое упражнение',
      kind: CatalogFieldKind.boolean,
    ),
    CatalogFieldSpec(
      key: 'isPublic',
      label: 'Видимость всем',
      kind: CatalogFieldKind.boolean,
      adminOnly: true,
      defaultBool: false,
    ),
    CatalogFieldSpec(key: 'note', label: 'Примечание'),
    CatalogFieldSpec(key: 'createdByName', label: 'Автор', readOnly: true),
  ],
  extraStatLabel: 'Групповых',
  extraStatValue: (all) => all.where((item) => item.isGroup).length.toString(),
);

final exerciseSetsCatalogConfig = CatalogScreenConfig<ExerciseSet>(
  path: 'exercise-sets',
  resource: 'catalog.exercise_sets',
  title: 'Наборы упражнений',
  singular: 'Набор упражнений',
  icon: Icons.assignment,
  provider: exerciseSetsCatalogProvider,
  parse: ExerciseSet.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  groupOf: (item) => item.levelName ?? 'Без уровня',
  metricOf: (item) =>
      'Упражнений: ${item.exerciseQty} · Длительность: '
      '${_number(item.durationSum)} мин · '
      '${_number(item.caloriesOutSum)} ккал',
  searchTextOf: (item) =>
      '${item.name} ${item.levelName ?? ''} ${item.description ?? ''} '
      '${item.note ?? ''} ${item.createdByName ?? ''}',
  ownerOf: (item) => item.createdByName ?? '',
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Уровень подготовки',
  groupHint: _levelHint,
  trainerOwned: true,
  cloneable: true,
  createTitle: 'Создание набора',
  groupOptions: _levelNames,
  fields: const [
    CatalogFieldSpec(key: 'name', label: 'Наименование', required: true),
    CatalogFieldSpec(
      key: 'levelTrainingId',
      label: 'Уровень подготовки',
      kind: CatalogFieldKind.select,
      allowEmpty: true,
      hint: _levelHint,
      options: _levelOptions,
      lookup: _openLevelCard,
    ),
    CatalogFieldSpec(
      key: 'calorieMultiplier',
      label: 'Множитель ккал',
      kind: CatalogFieldKind.decimal,
      hint: 'Если не заполнено — берётся множитель уровня подготовки',
    ),
    CatalogFieldSpec(
      key: 'description',
      label: 'Описание',
      kind: CatalogFieldKind.multiline,
    ),
    CatalogFieldSpec(
      key: 'exercises',
      label: 'Упражнения в наборе',
      kind: CatalogFieldKind.exerciseList,
      options: _exerciseOptions,
      lookup: _openExerciseCard,
    ),
    CatalogFieldSpec(
      key: 'isPublic',
      label: 'Видимость всем',
      kind: CatalogFieldKind.boolean,
      adminOnly: true,
      defaultBool: false,
    ),
    CatalogFieldSpec(key: 'note', label: 'Примечание'),
    CatalogFieldSpec(key: 'createdByName', label: 'Автор', readOnly: true),
  ],
  extraStatLabel: 'Упражнений всего',
  extraStatValue: (all) =>
      all.fold<int>(0, (acc, item) => acc + item.exerciseQty).toString(),
);

final trainingPlansCatalogConfig = CatalogScreenConfig<TrainingPlanTemplate>(
  path: 'training-plans',
  resource: 'catalog.training_plans',
  title: 'Планы тренировок',
  singular: 'План тренировок',
  createTitle: 'Создание плана тренировок',
  icon: Icons.library_books,
  provider: trainingPlansCatalogProvider,
  parse: TrainingPlanTemplate.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  groupOf: (item) => item.goalName ?? 'Без цели',
  metricOf: (item) =>
      '${_trainingFormatLabel(item.trainingFormat)} · '
      '${_planningHorizonLabel(item.planningHorizon)} · '
      'Наборов: ${item.setQty} · Упражнений: ${item.exerciseQty} · '
      'Длительность: ${_number(item.durationSum)} мин · '
      '${_number(item.caloriesOutSum)} ккал',
  searchTextOf: (item) =>
      '${item.name} ${item.goalName ?? ''} ${item.description ?? ''} '
      '${item.note ?? ''} ${item.createdByName ?? ''} '
      '${_trainingFormatLabel(item.trainingFormat)} '
      '${_planningHorizonLabel(item.planningHorizon)}',
  ownerOf: (item) => item.createdByName ?? '',
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Цель тренировок',
  groupOptions: _goalNames,
  trainerOwned: true,
  cloneable: true,
  detailsBuilder: _planLinkedSlotsDetails,
  fields: const [
    CatalogFieldSpec(key: 'name', label: 'Наименование', required: true),
    CatalogFieldSpec(
      key: 'goalTrainingId',
      label: 'Цель тренировок',
      kind: CatalogFieldKind.select,
      allowEmpty: true,
      options: _goalOptions,
      lookup: _openGoalCard,
    ),
    CatalogFieldSpec(
      key: 'trainingFormat',
      label: 'Формат тренировок',
      kind: CatalogFieldKind.select,
      required: true,
      defaultValue: '0',
      options: _trainingFormatOptionsLoader,
    ),
    CatalogFieldSpec(
      key: 'planningHorizon',
      label: 'Горизонт планирования',
      kind: CatalogFieldKind.select,
      required: true,
      defaultValue: '1',
      options: _planningHorizonOptionsLoader,
    ),
    CatalogFieldSpec(
      key: 'description',
      label: 'Описание',
      kind: CatalogFieldKind.multiline,
    ),
    CatalogFieldSpec(
      key: 'setIds',
      label: 'Наборы упражнений в плане',
      kind: CatalogFieldKind.multiSelect,
      hint: 'Добавить набор',
      options: _setOptions,
    ),
    CatalogFieldSpec(
      key: 'isPublic',
      label: 'Видимость всем',
      kind: CatalogFieldKind.boolean,
      adminOnly: true,
      defaultBool: false,
    ),
    CatalogFieldSpec(key: 'note', label: 'Примечание'),
    CatalogFieldSpec(key: 'createdByName', label: 'Автор', readOnly: true),
  ],
  extraStatLabel: 'Наборов всего',
  extraStatValue: (all) =>
      all.fold<int>(0, (acc, item) => acc + item.setQty).toString(),
);

final dutyScheduleCatalogConfig = CatalogScreenConfig<EmployeeDuty>(
  path: 'duty-schedule',
  resource: 'catalog.duty_schedule',
  title: 'Дежурства сотрудников',
  singular: 'Дежурство',
  createTitle: 'Создание дежурства',
  icon: Icons.calendar_month,
  provider: dutyScheduleCatalogProvider,
  parse: EmployeeDuty.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.userName ?? 'Сотрудник не указан',
  groupOf: (item) => item.userName ?? 'Без сотрудника',
  metricOf: (item) {
    final start = _formatDateTime(item.dutyStartAt);
    final finish = _formatDateTime(item.dutyFinishAt);
    if (finish.isEmpty) return 'Дежурство с $start, не завершено';
    return 'С $start по $finish';
  },
  searchTextOf: (item) =>
      '${item.userName ?? ''} ${item.note ?? ''} ${item.dutyStartAt ?? ''}',
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Сотрудник',
  fields: [
    CatalogFieldSpec(
      key: 'userId',
      label: 'Сотрудник',
      kind: CatalogFieldKind.select,
      required: true,
      options: (ref) => _userOptions(ref, pedagogy: false),
    ),
    const CatalogFieldSpec(
      key: 'dutyStartAt',
      label: 'Начало дежурства',
      kind: CatalogFieldKind.dateTime,
      required: true,
    ),
    const CatalogFieldSpec(
      key: 'dutyFinishAt',
      label: 'Окончание дежурства',
      kind: CatalogFieldKind.dateTime,
    ),
    const CatalogFieldSpec(key: 'note', label: 'Примечание'),
  ],
  extraStatLabel: 'Не завершено',
  extraStatValue: (all) =>
      all.where((item) => item.dutyFinishAt == null).length.toString(),
);

final qualificationsCatalogConfig = CatalogScreenConfig<EmployeeQualification>(
  path: 'qualifications',
  resource: 'catalog.qualifications',
  title: 'Квалификации',
  singular: 'Квалификация',
  createTitle: 'Создание квалификации',
  icon: Icons.school,
  provider: qualificationsCatalogProvider,
  parse: EmployeeQualification.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.userName ?? 'Сотрудник не указан',
  groupOf: (item) => item.userName ?? 'Без сотрудника',
  metricOf: (item) =>
      '${_educationLabel(item.educationLevel)} · '
      '${_specializationLabel(item.specialization)} · '
      '${_formatDateTime(item.qualificationDate, withTime: false)}',
  searchTextOf: (item) =>
      '${item.userName ?? ''} ${_educationLabel(item.educationLevel)} '
      '${_specializationLabel(item.specialization)} ${item.note ?? ''}',
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Сотрудник',
  fields: [
    CatalogFieldSpec(
      key: 'userId',
      label: 'Сотрудник',
      kind: CatalogFieldKind.select,
      required: true,
      options: (ref) => _userOptions(ref, pedagogy: true),
    ),
    const CatalogFieldSpec(
      key: 'educationLevel',
      label: 'Уровень образования',
      kind: CatalogFieldKind.select,
      required: true,
      options: _educationOptionsLoader,
    ),
    const CatalogFieldSpec(
      key: 'specialization',
      label: 'Специализация',
      kind: CatalogFieldKind.select,
      required: true,
      options: _specializationOptionsLoader,
    ),
    const CatalogFieldSpec(
      key: 'qualificationDate',
      label: 'Дата квалификации',
      kind: CatalogFieldKind.date,
    ),
    const CatalogFieldSpec(
      key: 'educationDocument',
      label: 'Документ об образовании (ссылка)',
      hint: 'URL скана диплома или сертификата',
    ),
    const CatalogFieldSpec(key: 'note', label: 'Примечание'),
  ],
  extraStatLabel: 'Высшее образование',
  extraStatValue: (all) =>
      all.where((item) => item.educationLevel == 0).length.toString(),
);

List<CatalogOption> _educationOptionsLoader(WidgetRef ref) => _educationOptions;

List<CatalogOption> _specializationOptionsLoader(WidgetRef ref) =>
    _specializationOptions;

List<CatalogOption> _trainingFormatOptionsLoader(WidgetRef ref) =>
    _trainingFormatOptions;

List<CatalogOption> _planningHorizonOptionsLoader(WidgetRef ref) =>
    _planningHorizonOptions;

Widget _planLinkedSlotsDetails(
  BuildContext context,
  WidgetRef ref,
  TrainingPlanTemplate plan,
) {
  return _PlanLinkedSlots(planId: plan.id);
}

/// Связанные с планом слоты и их расписание (только для чтения).
class _PlanLinkedSlots extends StatefulWidget {
  const _PlanLinkedSlots({required this.planId});

  final String planId;

  @override
  State<_PlanLinkedSlots> createState() => _PlanLinkedSlotsState();
}

class _PlanLinkedSlotsState extends State<_PlanLinkedSlots> {
  late Future<List<dynamic>> _slotsFuture;

  @override
  void initState() {
    super.initState();
    _slotsFuture = ApiService.getTrainingSlots();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FutureBuilder<List<dynamic>>(
      future: _slotsFuture,
      builder: (context, snapshot) {
        final slots = (snapshot.data ?? const [])
            .whereType<Map>()
            .where((slot) => slot['plan_id']?.toString() == widget.planId)
            .toList();
        return Container(
          margin: const EdgeInsets.only(top: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.event_repeat,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Расписание по плану',
                    style: theme.textTheme.titleSmall,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (snapshot.connectionState == ConnectionState.waiting)
                const LinearProgressIndicator()
              else if (snapshot.hasError)
                Text(
                  'Не удалось загрузить связанные слоты',
                  style: TextStyle(color: theme.colorScheme.error),
                )
              else if (slots.isEmpty)
                const Text('План пока не привязан ни к одному слоту')
              else
                for (final slot in slots)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${_slotFormatLabel((slot['format'] as num?)?.toInt() ?? 1)} · '
                      '${_slotScheduleLabel(slot)}',
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}

String _slotFormatLabel(int format) {
  switch (format) {
    case 2:
      return 'Мини-группа';
    case 3:
      return 'Групповой';
    default:
      return 'Индивидуальный';
  }
}

String _slotScheduleLabel(Map slot) {
  final schedule = (slot['schedule'] as List? ?? const [])
      .whereType<Map>()
      .toList();
  if (schedule.isEmpty) return 'расписание не задано';
  const days = ['', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
  return schedule
      .map((item) {
        final day = (item['day_of_week'] as num?)?.toInt() ?? 0;
        final start = item['start_time']?.toString() ?? '';
        final end = item['end_time']?.toString() ?? '';
        final startText = start.length >= 5 ? start.substring(0, 5) : start;
        final endText = end.length >= 5 ? end.substring(0, 5) : end;
        return '${day >= 1 && day <= 7 ? days[day] : '?'} $startText–$endText';
      })
      .join(', ');
}

Future<void> _openCatalogCard<T>({
  required BuildContext context,
  required Future<List<T>> Function() load,
  required bool Function(T item) matches,
  required Widget Function(T item) builder,
}) async {
  try {
    final items = await load();
    T? found;
    for (final item in items) {
      if (matches(item)) {
        found = item;
        break;
      }
    }
    if (!context.mounted) return;
    if (found == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Значение не найдено')));
      return;
    }
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => builder(found as T)));
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Не удалось открыть карточку: $error')),
    );
  }
}

Future<void> _openExerciseKindCard(
  BuildContext context,
  WidgetRef ref,
  String value,
  String _,
) {
  _refreshCatalogProviders(ref);
  return _openCatalogCard<ExerciseKind>(
    context: context,
    load: () => ref.read(exerciseKindsCatalogProvider(false).future),
    matches: (item) => item.id == value,
    builder: (item) => CatalogFormScreen<ExerciseKind>(
      config: exerciseKindsCatalogConfig,
      item: item,
      mode: CatalogFormMode.view,
    ),
  );
}

Future<void> _openExerciseTypeCard(
  BuildContext context,
  WidgetRef ref,
  String value,
  String _,
) {
  _refreshCatalogProviders(ref);
  return _openCatalogCard<ExerciseType>(
    context: context,
    load: () => ref.read(exerciseTypesCatalogProvider(false).future),
    matches: (item) => item.id == value,
    builder: (item) => CatalogFormScreen<ExerciseType>(
      config: exerciseTypesCatalogConfig,
      item: item,
      mode: CatalogFormMode.view,
    ),
  );
}

Future<void> _openExerciseCard(
  BuildContext context,
  WidgetRef ref,
  String value,
  String _,
) {
  _refreshCatalogProviders(ref);
  return _openCatalogCard<ExerciseTemplate>(
    context: context,
    load: () => ref.read(exercisesCatalogProvider(false).future),
    matches: (item) => item.id == value,
    builder: (item) => CatalogFormScreen<ExerciseTemplate>(
      config: exercisesCatalogConfig,
      item: item,
      mode: CatalogFormMode.view,
    ),
  );
}

Future<void> _openLevelCard(
  BuildContext context,
  WidgetRef ref,
  String value,
  String _,
) {
  _refreshCatalogProviders(ref);
  return _openCatalogCard<LevelTraining>(
    context: context,
    load: () => ref.read(levelsCatalogProvider(false).future),
    matches: (item) => item.id == value,
    builder: (item) => CatalogFormScreen<LevelTraining>(
      config: levelsCatalogConfig,
      item: item,
      mode: CatalogFormMode.view,
    ),
  );
}

Future<void> _openGoalCard(
  BuildContext context,
  WidgetRef ref,
  String value,
  String _,
) {
  _refreshCatalogProviders(ref);
  return _openCatalogCard<GoalTraining>(
    context: context,
    load: () => ref.read(goalsCatalogProvider(false).future),
    matches: (item) => item.id == value,
    builder: (item) => CatalogFormScreen<GoalTraining>(
      config: goalsCatalogConfig,
      item: item,
      mode: CatalogFormMode.view,
    ),
  );
}

Future<void> _openEquipmentTypeCard(
  BuildContext context,
  WidgetRef _,
  String value,
  String _,
) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => EquipmentTypeDetailScreen(equipmentTypeId: value),
    ),
  );
}

void _refreshCatalogProviders(WidgetRef ref) {
  ref.invalidate(goalsCatalogProvider(false));
  ref.invalidate(levelsCatalogProvider(false));
  ref.invalidate(exerciseKindsCatalogProvider(false));
  ref.invalidate(exerciseTypesCatalogProvider(false));
  ref.invalidate(exercisesCatalogProvider(false));
  ref.invalidate(exerciseSetsCatalogProvider(false));
  ref.invalidate(trainingPlansCatalogProvider(false));
  ref.invalidate(catalogUsersProvider);
}
