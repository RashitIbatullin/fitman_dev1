import 'package:fitman_app/modules/catalogs/configs/catalog_configs.dart';
import 'package:fitman_app/modules/catalogs/ui/catalog_dashboard_screen.dart';
import 'package:fitman_app/modules/catalogs/ui/catalog_form_screen.dart';
import 'package:fitman_app/modules/catalogs/ui/catalog_screen_config.dart';
import 'package:fitman_app/modules/permissions/providers/permissions_provider.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

List<CatalogOption> _exerciseOptions(WidgetRef ref) {
  return const [
    CatalogOption(
      'ex1',
      'Упражнение 1',
      repeatQty: 10,
      durationExec: 2,
      durationRest: 1,
      caloriesOut: 5,
      caloriesPerMinute: 6,
    ),
    CatalogOption(
      'ex2',
      'Упражнение 2',
      repeatQty: 8,
      durationExec: 1.5,
      durationRest: 0.5,
      caloriesOut: 4,
      caloriesPerMinute: 6,
    ),
  ];
}

final _config = CatalogScreenConfig<ExerciseSet>(
  path: 'exercise-sets',
  resource: 'catalog.exercise_sets',
  title: 'Наборы упражнений',
  singular: 'Набор упражнений',
  icon: Icons.assignment,
  provider: FutureProvider.family<List<ExerciseSet>, bool>(
    (ref, archived) async => const [],
  ),
  parse: ExerciseSet.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  groupOf: (item) => '',
  metricOf: (item) => '',
  searchTextOf: (item) => item.name,
  archivedAtOf: (item) => null,
  createdByOf: (item) => null,
  groupLabel: 'Уровень подготовки',
  fields: const [
    CatalogFieldSpec(key: 'name', label: 'Наименование', required: true),
    CatalogFieldSpec(
      key: 'levelTrainingId',
      label: 'Уровень подготовки',
      kind: CatalogFieldKind.select,
      allowEmpty: true,
      options: _levelOptions,
    ),
    CatalogFieldSpec(
      key: 'calorieMultiplier',
      label: 'Множитель ккал',
      kind: CatalogFieldKind.decimal,
    ),
    CatalogFieldSpec(
      key: 'exercises',
      label: 'Упражнения в наборе',
      kind: CatalogFieldKind.exerciseList,
      options: _exerciseOptions,
    ),
  ],
  extraStatLabel: 'Упражнений всего',
  extraStatValue: (all) => all.length.toString(),
);

final _exerciseConfig = CatalogScreenConfig<ExerciseTemplate>(
  path: 'exercises',
  resource: 'catalog.exercises',
  title: 'Упражнения',
  singular: 'Упражнение',
  icon: Icons.accessibility,
  provider: FutureProvider.family<List<ExerciseTemplate>, bool>(
    (ref, archived) async => const [],
  ),
  parse: ExerciseTemplate.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  groupOf: (item) => '',
  metricOf: (item) => '',
  searchTextOf: (item) => item.name,
  archivedAtOf: (item) => null,
  createdByOf: (item) => null,
  groupLabel: 'Тип упражнения',
  fields: [
    const CatalogFieldSpec(key: 'name', label: 'Наименование', required: true),
    const CatalogFieldSpec(
      key: 'durationExec',
      label: 'Время выполнения, мин',
      kind: CatalogFieldKind.decimal,
    ),
    CatalogFieldSpec(
      key: 'caloriesOut',
      label: 'Расход, ккал',
      kind: CatalogFieldKind.decimal,
      readOnly: true,
      calculatedFrom: 'durationExec',
      rateFrom: 'typeId',
      optionRate: (ref, value) => value == 'type-1' ? 6 : null,
    ),
    CatalogFieldSpec(
      key: 'typeId',
      label: 'Тип упражнения',
      kind: CatalogFieldKind.select,
      options: (ref) => const [CatalogOption('type-1', 'Тип 1')],
    ),
  ],
  extraStatLabel: 'Всего',
  extraStatValue: (all) => all.length.toString(),
);

final _item = ExerciseSet.fromJson({
  'id': 'set-1',
  'name': 'Набор',
  'level_training_id': 'level-1',
  'exercises': [
    {
      'exercise_id': 'ex1',
      'exercise_name': 'Упражнение 1',
      'repeat_qty': 10,
      'duration_exec': 2.0,
      'duration_rest': 1.0,
      'calories_out': 12.0,
    },
  ],
});

final _filterLayoutProvider =
    FutureProvider.family<List<ExerciseSet>, bool>((ref, archived) async {
      if (archived) return const <ExerciseSet>[];
      return [
        ExerciseSet(
          id: 'set-1',
          name: 'Баланс и кор',
          levelName: 'Опытный',
          createdByName: 'Администратор',
          exerciseQty: 3,
        ),
      ];
    });

final _filterLayoutConfig = CatalogScreenConfig<ExerciseSet>(
  path: 'exercise-sets-filter-test',
  resource: 'catalog.exercise_sets',
  title: 'Наборы упражнений',
  singular: 'Набор упражнений',
  icon: Icons.assignment,
  provider: _filterLayoutProvider,
  parse: ExerciseSet.fromJson,
  toJson: (item) => item.toJson(),
  titleOf: (item) => item.name,
  groupOf: (item) => item.levelName ?? '',
  metricOf: (item) => 'Упражнений: ${item.exerciseQty}',
  searchTextOf: (item) => item.name,
  archivedAtOf: (item) => item.archivedAt,
  createdByOf: (item) => item.createdBy,
  groupLabel: 'Уровень подготовки',
  groupHint: 'Длинная подсказка про уровень подготовки.',
  groupOptions: (ref) => const ['Опытный'],
  ownerOf: (item) => item.createdByName ?? '',
  fields: const [],
  extraStatLabel: 'Упражнений всего',
  extraStatValue: (all) => all.length.toString(),
);

List<CatalogOption> _levelOptions(WidgetRef ref) {
  return const [CatalogOption('level-1', 'Новичок', calorieMultiplier: 0.5)];
}

void main() {
  test('заголовок создания набора', () {
    expect(exerciseSetsCatalogConfig.createTitle, 'Создание набора');
  });

  test('подсказка уровня подготовки задана у поля и фильтра', () {
    expect(exerciseSetsCatalogConfig.groupHint, isNotEmpty);
    final field = exerciseSetsCatalogConfig.fields.firstWhere(
      (item) => item.key == 'levelTrainingId',
    );
    expect(field.hint, isNotEmpty);
  });

  testWidgets('фильтры набора: без подсказки, поля и архив в одну строку', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => AuthNotifier(ref, loadStoredUser: false),
          ),
          myPermissionsProvider.overrideWith((ref) async => <String>{}),
        ],
        child: MaterialApp(
          home: CatalogDashboardScreen<ExerciseSet>(config: _filterLayoutConfig),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Уровень подготовки'), findsOneWidget);
    expect(find.text('Автор'), findsOneWidget);
    expect(find.text('Архив'), findsOneWidget);
    expect(find.textContaining('Длинная подсказка'), findsNothing);

    final dropdowns = find.byType(DropdownButtonFormField<String>);
    expect(dropdowns, findsNWidgets(2));
    final rowY = tester.getCenter(dropdowns.first).dy;
    expect(tester.getCenter(dropdowns.last).dy, rowY);
    expect(tester.getCenter(find.byType(FilterChip)).dy, rowY);
  });

  test('доступность новых упражнений, типов, наборов и планов выключена', () {
    for (final config in [
      exercisesCatalogConfig,
      exerciseTypesCatalogConfig,
      exerciseSetsCatalogConfig,
      trainingPlansCatalogConfig,
    ]) {
      final field = config.fields.firstWhere((item) => item.key == 'isPublic');
      expect(field.defaultBool, isFalse);
      expect(field.adminOnly, isTrue);
    }
  });

  test('формат и горизонт планирования заданы у плана по умолчанию', () {
    final format = trainingPlansCatalogConfig.fields.firstWhere(
      (item) => item.key == 'trainingFormat',
    );
    final horizon = trainingPlansCatalogConfig.fields.firstWhere(
      (item) => item.key == 'planningHorizon',
    );
    expect(format.defaultValue, '0');
    expect(horizon.defaultValue, '1');
    expect(format.required, isTrue);
    expect(horizon.required, isTrue);
    final setIdsField = trainingPlansCatalogConfig.fields.firstWhere(
      (item) => item.key == 'setIds',
    );
    expect(setIdsField.hint, 'Добавить набор');
    expect(trainingPlansCatalogConfig.detailsBuilder, isNotNull);
  });

  test('карточка упражнения показывает автора и заголовок с названием', () {
    final authorField = exercisesCatalogConfig.fields.firstWhere(
      (item) => item.key == 'createdByName',
    );
    expect(authorField.label, 'Автор');
    expect(authorField.readOnly, isTrue);
    final exercise = ExerciseTemplate(id: 'e1', name: 'Бег');
    expect(
      exercisesCatalogConfig.viewTitleOf?.call(exercise),
      'Упражнение: Бег',
    );
  });

  test('карточка типа показывает автора и заголовок «Тип: …»', () {
    final authorField = exerciseTypesCatalogConfig.fields.firstWhere(
      (item) => item.key == 'createdByName',
    );
    expect(authorField.label, 'Автор');
    expect(authorField.readOnly, isTrue);
    final type = ExerciseType(id: 't1', name: 'Циклические');
    expect(
      exerciseTypesCatalogConfig.viewTitleOf?.call(type),
      'Тип: Циклические',
    );
  });

  test('у полей-ссылок есть кнопка открытия карточки значения', () {
    expect(
      exerciseTypesCatalogConfig.fields
          .firstWhere((item) => item.key == 'kindId')
          .lookup,
      isNotNull,
    );
    expect(
      exerciseTypesCatalogConfig.fields
          .firstWhere((item) => item.key == 'equipmentTypeId')
          .lookup,
      isNotNull,
    );
    expect(
      exercisesCatalogConfig.fields
          .firstWhere((item) => item.key == 'typeId')
          .lookup,
      isNotNull,
    );
    expect(
      exerciseSetsCatalogConfig.fields
          .firstWhere((item) => item.key == 'levelTrainingId')
          .lookup,
      isNotNull,
    );
    expect(
      trainingPlansCatalogConfig.fields
          .firstWhere((item) => item.key == 'goalTrainingId')
          .lookup,
      isNotNull,
    );
  });

  test('ставка калорий по видам упражнений', () {
    expect(ExerciseCalories.ratePerMinute('Силовые упражнения'), 6);
    expect(ExerciseCalories.ratePerMinute('Кардиоупражнения'), 9);
    expect(ExerciseCalories.ratePerMinute('Неизвестный вид'), 5);
    expect(
      ExerciseCalories.caloriesOut(
        kindName: 'Кардиоупражнения',
        durationExec: 10,
      ),
      90,
    );
    expect(
      ExerciseCalories.caloriesOut(kindName: null, durationExec: null),
      isNull,
    );
    expect(
      ExerciseCalories.rateFromValues(durationExec: 5, caloriesOut: 30),
      6,
    );
  });

  testWidgets('параметры упражнения обновляются по ОК без ошибок', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => AuthNotifier(ref, loadStoredUser: false),
          ),
        ],
        child: MaterialApp(
          home: CatalogFormScreen<ExerciseSet>(
            config: _config,
            item: _item,
            mode: CatalogFormMode.edit,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Повторы: 10'), findsOneWidget);
    final totals = find.byKey(const ValueKey('exercise-params-totals'));
    expect(totals, findsOneWidget);
    expect(
      find.descendant(
        of: totals,
        matching: find.textContaining('Время: 2 мин'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: totals,
        matching: find.textContaining('Отдых: 1 мин'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: totals, matching: find.textContaining('6 ккал')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Изменить параметры'));
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(dialog, findsOneWidget);
    final fields = find.descendant(
      of: dialog,
      matching: find.byType(TextFormField),
    );
    await tester.enterText(fields.at(0), '12');
    await tester.enterText(fields.at(1), '2,5');
    await tester.enterText(fields.at(2), '1,5');

    await tester.tap(find.widgetWithText(FilledButton, 'ОК'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('Повторы: 12'), findsOneWidget);
    expect(
      find.descendant(
        of: totals,
        matching: find.textContaining('Время: 2,5 мин'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: totals,
        matching: find.textContaining('Отдых: 1,5 мин'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: totals, matching: find.textContaining('7,5 ккал')),
      findsOneWidget,
    );
  });

  testWidgets('попап выбора упражнения ищет по тексту', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => AuthNotifier(ref, loadStoredUser: false),
          ),
        ],
        child: MaterialApp(
          home: CatalogFormScreen<ExerciseSet>(
            config: _config,
            mode: CatalogFormMode.create,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(
      find.widgetWithText(OutlinedButton, 'Добавить упражнение'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Выбор упражнения'), findsOneWidget);
    expect(find.text('Упражнение 1'), findsOneWidget);
    expect(find.text('Упражнение 2'), findsOneWidget);

    final picker = find.byKey(const ValueKey('exercise-picker-dialog'));
    expect(picker, findsOneWidget);
    final pickerSize = tester.getSize(picker);
    expect(pickerSize.width, closeTo(720, 1));
    expect(pickerSize.height, closeTo(510, 1));

    final search = find.descendant(
      of: picker,
      matching: find.byType(TextField),
    );
    await tester.enterText(search, '2');
    await tester.pump();

    expect(find.text('Упражнение 1'), findsNothing);
    expect(find.text('Упражнение 2'), findsOneWidget);

    await tester.tap(find.text('Упражнение 2'));
    await tester.pumpAndSettle();

    expect(picker, findsNothing);
    expect(find.textContaining('Повторы: 8'), findsOneWidget);
  });

  testWidgets('свой множитель набора важнее множителя уровня', (tester) async {
    final item = ExerciseSet.fromJson({
      'id': 'set-2',
      'name': 'Набор с множителем',
      'level_training_id': 'level-1',
      'calorie_multiplier': 2.0,
      'exercises': [
        {
          'exercise_id': 'ex1',
          'exercise_name': 'Упражнение 1',
          'repeat_qty': 10,
          'duration_exec': 2.0,
          'duration_rest': 1.0,
          'calories_out': 12.0,
        },
      ],
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => AuthNotifier(ref, loadStoredUser: false),
          ),
        ],
        child: MaterialApp(
          home: CatalogFormScreen<ExerciseSet>(
            config: _config,
            item: item,
            mode: CatalogFormMode.edit,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final totals = find.byKey(const ValueKey('exercise-params-totals'));
    expect(
      find.descendant(of: totals, matching: find.textContaining('24 ккал')),
      findsOneWidget,
    );
  });

  testWidgets('калории в карточке упражнения считаются от времени', (
    tester,
  ) async {
    final item = ExerciseTemplate(
      id: 'exercise-1',
      name: 'Упражнение',
      typeId: 'type-1',
      durationExec: 2,
      caloriesOut: 12,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(
            (ref) => AuthNotifier(ref, loadStoredUser: false),
          ),
        ],
        child: MaterialApp(
          home: CatalogFormScreen<ExerciseTemplate>(
            config: _exerciseConfig,
            item: item,
            mode: CatalogFormMode.edit,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), '3');
    await tester.pump();

    final caloriesField = tester.widget<TextFormField>(fields.at(2));
    expect(caloriesField.controller?.text, '18');
  });
}
