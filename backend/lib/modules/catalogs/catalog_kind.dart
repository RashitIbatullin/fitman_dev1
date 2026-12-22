import 'package:fitman_common/fitman_common.dart';

/// Каталоги, доступные через API `/api/catalog/<path>`.
enum CatalogKind {
  goalsTraining(
    'goals-training',
    'catalog.goals_training',
    'goals_training',
    'Цели тренировок',
  ),
  levelsTraining(
    'levels-training',
    'catalog.levels_training',
    'levels_training',
    'Уровни фитнес-подготовки',
  ),
  exerciseKinds(
    'exercise-kinds',
    'catalog.exercise_kinds',
    'kinds_exercis',
    'Виды упражнений',
  ),
  exerciseTypes(
    'exercise-types',
    'catalog.exercise_types',
    'types_exercis',
    'Типы упражнений',
  ),
  exercises(
    'exercises',
    'catalog.exercises',
    'exercises_templates',
    'Упражнения',
  ),
  exerciseSets(
    'exercise-sets',
    'catalog.exercise_sets',
    'sets_exercises_templates',
    'Наборы упражнений',
  ),
  trainingPlans(
    'training-plans',
    'catalog.training_plans',
    'training_plan_templates',
    'Планы тренировок',
  ),
  dutySchedule(
    'duty-schedule',
    'catalog.duty_schedule',
    'employees_duty',
    'Дежурства сотрудников',
  ),
  qualifications(
    'qualifications',
    'catalog.qualifications',
    'employees_qualifications',
    'Квалификации',
  );

  const CatalogKind(this.path, this.resource, this.table, this.title);

  /// Сегмент маршрута `/api/catalog/<path>`.
  final String path;

  /// Код сущности в матрице прав.
  final String resource;

  /// Имя таблицы для SQL и аудита.
  final String table;

  /// Русское название для сообщений.
  final String title;

  /// Тренер может менять только собственные шаблоны упражнений и планов.
  bool get hasTrainerOwnership =>
      this == CatalogKind.exerciseSets || this == CatalogKind.trainingPlans;

  /// Клонирование поддерживается для наборов упражнений и планов тренировок.
  bool get supportsClone =>
      this == CatalogKind.exerciseSets || this == CatalogKind.trainingPlans;

  /// Запись, созданная не администратором, изначально не публична.
  bool get privateForNonAdminCreate =>
      this == CatalogKind.exercises ||
      this == CatalogKind.exerciseTypes ||
      this == CatalogKind.exerciseSets ||
      this == CatalogKind.trainingPlans;

  static CatalogKind? byPath(String path) {
    for (final kind in CatalogKind.values) {
      if (kind.path == path) return kind;
    }
    return null;
  }
}

/// Проверка владельца записи для каталогов с тренерскими шаблонами.
abstract final class CatalogAccess {
  static bool isAdmin(User user) {
    return user.roles.any((role) => role.name == 'admin');
  }

  static bool isPrivileged(User user) {
    final roles = user.roles.map((role) => role.name).toSet();
    return roles.contains('admin') || roles.contains('manager');
  }

  static bool isTrainer(User user) =>
      user.roles.any((role) => role.name == 'trainer');

  static bool supportsVisibility(CatalogKind kind) =>
      kind == CatalogKind.exerciseTypes ||
      kind == CatalogKind.exercises ||
      kind == CatalogKind.exerciseSets ||
      kind == CatalogKind.trainingPlans;

  /// Можно ли видеть запись: администратор видит всё, автор — свою
  /// непубличную запись, остальные — только доступные всем.
  static bool canSee(
    CatalogKind kind,
    User user, {
    required bool isPublic,
    required String? createdBy,
  }) {
    if (!supportsVisibility(kind)) return true;
    if (isAdmin(user)) return true;
    if (isPublic) return true;
    return createdBy != null && createdBy == user.id;
  }

  /// Можно ли менять запись: руководители — любую, тренер — только свою.
  ///
  /// Остальные роли (например, инструктор с выданным правом изменения)
  /// ограничены только матрицей прав, проверяемой middleware.
  static bool canModify(
    CatalogKind kind,
    User user, {
    required String? createdBy,
  }) {
    if (!kind.hasTrainerOwnership) return true;
    if (isPrivileged(user)) return true;
    if (!isTrainer(user)) return true;
    return createdBy != null && createdBy == user.id;
  }
}
