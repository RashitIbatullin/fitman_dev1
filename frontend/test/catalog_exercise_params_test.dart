import 'package:fitman_app/modules/catalogs/configs/catalog_configs.dart';
import 'package:fitman_app/modules/catalogs/ui/catalog_form_screen.dart';
import 'package:fitman_app/modules/catalogs/ui/catalog_screen_config.dart';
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
    ),
    CatalogOption(
      'ex2',
      'Упражнение 2',
      repeatQty: 8,
      durationExec: 1.5,
      durationRest: 0.5,
      caloriesOut: 4,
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
      key: 'exercises',
      label: 'Упражнения в наборе',
      kind: CatalogFieldKind.exerciseList,
      options: _exerciseOptions,
    ),
  ],
  extraStatLabel: 'Упражнений всего',
  extraStatValue: (all) => all.length.toString(),
);

final _item = ExerciseSet.fromJson({
  'id': 'set-1',
  'name': 'Набор',
  'exercises': [
    {
      'exercise_id': 'ex1',
      'exercise_name': 'Упражнение 1',
      'repeat_qty': 10,
      'duration_exec': 2.0,
      'duration_rest': 1.0,
      'calories_out': 5.0,
    },
  ],
});

void main() {
  test('заголовок создания набора', () {
    expect(exerciseSetsCatalogConfig.createTitle, 'Создание набора');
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
      find.descendant(
        of: totals,
        matching: find.textContaining('Калории: 5 ккал'),
      ),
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
    await tester.enterText(fields.at(3), '7');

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
      find.descendant(
        of: totals,
        matching: find.textContaining('Калории: 7 ккал'),
      ),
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
}
