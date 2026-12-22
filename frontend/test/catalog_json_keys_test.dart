import 'package:fitman_app/services/api/catalog_admin_api.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ответ каталога в camelCase читается моделями в snake_case', () {
    final type = ExerciseType.fromJson(
      catalogResponseToSnakeCase({
        'id': 'type-1',
        'name': 'Динамические',
        'kindId': 'kind-1',
        'kindName': 'Силовые упражнения',
        'equipmentTypeName': 'Тренажёр',
        'createdByName': 'Петров П.',
        'isPublic': false,
      }),
    );
    expect(type.kindId, 'kind-1');
    expect(type.kindName, 'Силовые упражнения');
    expect(type.equipmentTypeName, 'Тренажёр');
    expect(type.createdByName, 'Петров П.');
    expect(type.isPublic, isFalse);

    final exercise = ExerciseTemplate.fromJson(
      catalogResponseToSnakeCase({
        'id': 'exercise-1',
        'name': 'Приседания',
        'typeId': 'type-1',
        'typeName': 'Многосуставные (базовые)',
        'createdByName': 'Иванов И.',
        'isPublic': true,
      }),
    );
    expect(exercise.typeId, 'type-1');
    expect(exercise.typeName, 'Многосуставные (базовые)');
    expect(exercise.createdByName, 'Иванов И.');
    expect(exercise.isPublic, isTrue);
  });

  test('данные карточки из модели переводятся в camelCase для формы', () {
    final initial = catalogItemToCamelCase({
      'id': 'exercise-1',
      'kind_id': 'kind-1',
      'type_id': 'type-1',
      'duration_exec': 1.5,
      'is_public': true,
      'exercise_ids': ['a', 'b'],
    });
    expect(initial['kindId'], 'kind-1');
    expect(initial['typeId'], 'type-1');
    expect(initial['durationExec'], 1.5);
    expect(initial['isPublic'], isTrue);
    expect(initial['exerciseIds'], ['a', 'b']);
  });

  test('набор и план читают автора, доступность, описание и порядок', () {
    final set = ExerciseSet.fromJson(
      catalogResponseToSnakeCase({
        'id': 'set-1',
        'name': 'Силовой набор',
        'levelName': 'Начальный',
        'description': 'Базовые упражнения',
        'isPublic': false,
        'createdByName': 'Иванов И.',
        'exerciseIds': ['b', 'a'],
        'exercises': [
          {
            'exerciseId': 'b',
            'exerciseName': 'Жим лёжа',
            'repeatQty': 12,
            'durationExec': 2.5,
            'durationRest': 1.0,
            'caloriesOut': 25.0,
          },
          {'exerciseId': 'a', 'exerciseName': 'Планка'},
        ],
      }),
    );
    expect(set.isPublic, isFalse);
    expect(set.createdByName, 'Иванов И.');
    expect(set.exerciseIds, ['b', 'a']);
    expect(set.exercises, hasLength(2));
    expect(set.exercises.first.exerciseId, 'b');
    expect(set.exercises.first.exerciseName, 'Жим лёжа');
    expect(set.exercises.first.repeatQty, 12);
    expect(set.exercises.first.durationExec, 2.5);
    expect(set.exercises.first.durationRest, 1.0);
    expect(set.exercises.first.caloriesOut, 25.0);

    final plan = TrainingPlanTemplate.fromJson(
      catalogResponseToSnakeCase({
        'id': 'plan-1',
        'name': 'План силы',
        'description': 'Три раза в неделю',
        'trainingFormat': 3,
        'planningHorizon': 2,
        'isPublic': true,
        'createdByName': 'Петров П.',
        'setIds': ['set-2', 'set-1'],
      }),
    );
    expect(plan.description, 'Три раза в неделю');
    expect(plan.trainingFormat, 3);
    expect(plan.planningHorizon, 2);
    expect(plan.isPublic, isTrue);
    expect(plan.createdByName, 'Петров П.');
    expect(plan.setIds, ['set-2', 'set-1']);
  });
}
