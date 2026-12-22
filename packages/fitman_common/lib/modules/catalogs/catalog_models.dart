import 'package:freezed_annotation/freezed_annotation.dart';

part 'catalog_models.freezed.dart';
part 'catalog_models.g.dart';

/// Вид упражнения (каталог `kinds_exercis`).
@freezed
class ExerciseKind with _$ExerciseKind {
  const factory ExerciseKind({
    required String id,
    required String name,
    String? note,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  }) = _ExerciseKind;

  factory ExerciseKind.fromJson(Map<String, dynamic> json) =>
      _$ExerciseKindFromJson(json);
}

/// Тип упражнения (каталог `types_exercis`).
@freezed
class ExerciseType with _$ExerciseType {
  const factory ExerciseType({
    required String id,
    required String name,
    String? kindId,
    String? kindName,
    String? equipmentTypeId,
    String? equipmentTypeName,
    @Default(true) bool isPublic,
    String? note,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  }) = _ExerciseType;

  factory ExerciseType.fromJson(Map<String, dynamic> json) =>
      _$ExerciseTypeFromJson(json);
}

/// Упражнение шаблона (каталог `exercises_templates`).
@freezed
class ExerciseTemplate with _$ExerciseTemplate {
  const factory ExerciseTemplate({
    required String id,
    required String name,
    int? repeatQty,
    double? durationExec,
    double? durationRest,
    double? caloriesOut,
    @Default(false) bool isGroup,
    String? typeId,
    String? typeName,
    @Default(true) bool isPublic,
    String? note,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  }) = _ExerciseTemplate;

  factory ExerciseTemplate.fromJson(Map<String, dynamic> json) =>
      _$ExerciseTemplateFromJson(json);
}

/// Набор упражнений шаблона (каталог `sets_exercises_templates`).
@freezed
class ExerciseSet with _$ExerciseSet {
  const factory ExerciseSet({
    required String id,
    required String name,
    String? levelTrainingId,
    String? levelName,
    String? description,
    String? note,
    @Default(true) bool isPublic,
    double? calorieMultiplier,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
    @Default([]) List<String> exerciseIds,
    @Default([]) List<SetExercise> exercises,
    @Default(0) int exerciseQty,
    @Default(0) double durationExecSum,
    @Default(0) double durationRestSum,
    @Default(0) double durationSum,
    @Default(0) double caloriesOutSum,
  }) = _ExerciseSet;

  factory ExerciseSet.fromJson(Map<String, dynamic> json) =>
      _$ExerciseSetFromJson(json);
}

/// Упражнение в наборе с собственными параметрами.
///
/// Значения — эффективные (собственные или из шаблона упражнения);
/// при сохранении набора отправляются в связку «набор — упражнение».
@freezed
class SetExercise with _$SetExercise {
  const factory SetExercise({
    required String exerciseId,
    String? exerciseName,
    int? repeatQty,
    double? durationExec,
    double? durationRest,
    double? caloriesOut,
  }) = _SetExercise;

  factory SetExercise.fromJson(Map<String, dynamic> json) =>
      _$SetExerciseFromJson(json);
}

/// План тренировок шаблона (каталог `training_plan_templates`).
@freezed
class TrainingPlanTemplate with _$TrainingPlanTemplate {
  const factory TrainingPlanTemplate({
    required String id,
    required String name,
    String? goalTrainingId,
    String? goalName,
    String? description,
    @Default(0) int trainingFormat,
    @Default(1) int planningHorizon,
    String? note,
    @Default(true) bool isPublic,
    String? createdByName,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
    @Default([]) List<String> setIds,
    @Default(0) int setQty,
    @Default(0) int exerciseQty,
    @Default(0) double durationExecSum,
    @Default(0) double durationRestSum,
    @Default(0) double durationSum,
    @Default(0) double caloriesOutSum,
  }) = _TrainingPlanTemplate;

  factory TrainingPlanTemplate.fromJson(Map<String, dynamic> json) =>
      _$TrainingPlanTemplateFromJson(json);
}

/// Дежурство сотрудника (каталог `employees_duty`).
@freezed
class EmployeeDuty with _$EmployeeDuty {
  const factory EmployeeDuty({
    required String id,
    required String userId,
    String? userName,
    String? dutyStartAt,
    String? dutyFinishAt,
    String? note,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  }) = _EmployeeDuty;

  factory EmployeeDuty.fromJson(Map<String, dynamic> json) =>
      _$EmployeeDutyFromJson(json);
}

/// Квалификация сотрудника (каталог `employees_qualifications`).
@freezed
class EmployeeQualification with _$EmployeeQualification {
  const factory EmployeeQualification({
    required String id,
    required String userId,
    String? userName,
    @Default(0) int educationLevel,
    @Default(0) int specialization,
    String? qualificationDate,
    String? educationDocument,
    String? note,
    String? archivedAt,
    String? createdBy,
    String? createdAt,
    String? updatedAt,
  }) = _EmployeeQualification;

  factory EmployeeQualification.fromJson(Map<String, dynamic> json) =>
      _$EmployeeQualificationFromJson(json);
}

/// Расчёт расхода калорий (ккал) по видам упражнений.
///
/// Ставка задана в ккал/мин; калории упражнения — ставка × время
/// выполнения. Для неизвестного вида используется запасная ставка.
abstract final class ExerciseCalories {
  static const double defaultRatePerMinute = 5;

  static const Map<String, double> ratePerMinuteByKind = {
    'Силовые упражнения': 6,
    'Кардиоупражнения': 9,
    'Упражнения на гибкость': 3,
    'Упражнения на баланс': 4,
    'Функциональные упражнения': 7,
    'Спортивно-ориентированные упражнения': 8,
  };

  static double ratePerMinute(String? kindName) {
    return ratePerMinuteByKind[kindName] ?? defaultRatePerMinute;
  }

  /// Калории за время выполнения; без времени — null.
  static double? caloriesOut({
    required String? kindName,
    required double? durationExec,
  }) {
    if (durationExec == null) return null;
    final value = ratePerMinute(kindName) * durationExec;
    return double.parse(value.toStringAsFixed(1));
  }

  /// Ставка из уже сохранённых значений — запасной вариант, если вид
  /// упражнения неизвестен.
  static double? rateFromValues({
    required double? durationExec,
    required double? caloriesOut,
  }) {
    if (durationExec == null || durationExec <= 0 || caloriesOut == null) {
      return null;
    }
    return caloriesOut / durationExec;
  }
}
