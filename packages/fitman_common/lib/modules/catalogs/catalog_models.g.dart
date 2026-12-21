// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'catalog_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$ExerciseKindImpl _$$ExerciseKindImplFromJson(Map<String, dynamic> json) =>
    _$ExerciseKindImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      note: json['note'] as String?,
      archivedAt: json['archived_at'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );

Map<String, dynamic> _$$ExerciseKindImplToJson(_$ExerciseKindImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'note': instance.note,
      'archived_at': instance.archivedAt,
      'created_by': instance.createdBy,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
    };

_$ExerciseTypeImpl _$$ExerciseTypeImplFromJson(Map<String, dynamic> json) =>
    _$ExerciseTypeImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      kindId: json['kind_id'] as String?,
      kindName: json['kind_name'] as String?,
      equipmentTypeId: json['equipment_type_id'] as String?,
      equipmentTypeName: json['equipment_type_name'] as String?,
      isPublic: json['is_public'] as bool? ?? true,
      note: json['note'] as String?,
      createdByName: json['created_by_name'] as String?,
      archivedAt: json['archived_at'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );

Map<String, dynamic> _$$ExerciseTypeImplToJson(_$ExerciseTypeImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'kind_id': instance.kindId,
      'kind_name': instance.kindName,
      'equipment_type_id': instance.equipmentTypeId,
      'equipment_type_name': instance.equipmentTypeName,
      'is_public': instance.isPublic,
      'note': instance.note,
      'created_by_name': instance.createdByName,
      'archived_at': instance.archivedAt,
      'created_by': instance.createdBy,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
    };

_$ExerciseTemplateImpl _$$ExerciseTemplateImplFromJson(
  Map<String, dynamic> json,
) => _$ExerciseTemplateImpl(
  id: json['id'] as String,
  name: json['name'] as String,
  repeatQty: (json['repeat_qty'] as num?)?.toInt(),
  durationExec: (json['duration_exec'] as num?)?.toDouble(),
  durationRest: (json['duration_rest'] as num?)?.toDouble(),
  caloriesOut: (json['calories_out'] as num?)?.toDouble(),
  isGroup: json['is_group'] as bool? ?? false,
  typeId: json['type_id'] as String?,
  typeName: json['type_name'] as String?,
  isPublic: json['is_public'] as bool? ?? true,
  note: json['note'] as String?,
  createdByName: json['created_by_name'] as String?,
  archivedAt: json['archived_at'] as String?,
  createdBy: json['created_by'] as String?,
  createdAt: json['created_at'] as String?,
  updatedAt: json['updated_at'] as String?,
);

Map<String, dynamic> _$$ExerciseTemplateImplToJson(
  _$ExerciseTemplateImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'repeat_qty': instance.repeatQty,
  'duration_exec': instance.durationExec,
  'duration_rest': instance.durationRest,
  'calories_out': instance.caloriesOut,
  'is_group': instance.isGroup,
  'type_id': instance.typeId,
  'type_name': instance.typeName,
  'is_public': instance.isPublic,
  'note': instance.note,
  'created_by_name': instance.createdByName,
  'archived_at': instance.archivedAt,
  'created_by': instance.createdBy,
  'created_at': instance.createdAt,
  'updated_at': instance.updatedAt,
};

_$ExerciseSetImpl _$$ExerciseSetImplFromJson(Map<String, dynamic> json) =>
    _$ExerciseSetImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      levelTrainingId: json['level_training_id'] as String?,
      levelName: json['level_name'] as String?,
      description: json['description'] as String?,
      note: json['note'] as String?,
      isPublic: json['is_public'] as bool? ?? true,
      calorieMultiplier: (json['calorie_multiplier'] as num?)?.toDouble(),
      createdByName: json['created_by_name'] as String?,
      archivedAt: json['archived_at'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      exerciseIds:
          (json['exercise_ids'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      exercises:
          (json['exercises'] as List<dynamic>?)
              ?.map((e) => SetExercise.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      exerciseQty: (json['exercise_qty'] as num?)?.toInt() ?? 0,
      durationExecSum: (json['duration_exec_sum'] as num?)?.toDouble() ?? 0,
      durationRestSum: (json['duration_rest_sum'] as num?)?.toDouble() ?? 0,
      durationSum: (json['duration_sum'] as num?)?.toDouble() ?? 0,
      caloriesOutSum: (json['calories_out_sum'] as num?)?.toDouble() ?? 0,
    );

Map<String, dynamic> _$$ExerciseSetImplToJson(_$ExerciseSetImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'level_training_id': instance.levelTrainingId,
      'level_name': instance.levelName,
      'description': instance.description,
      'note': instance.note,
      'is_public': instance.isPublic,
      'calorie_multiplier': instance.calorieMultiplier,
      'created_by_name': instance.createdByName,
      'archived_at': instance.archivedAt,
      'created_by': instance.createdBy,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
      'exercise_ids': instance.exerciseIds,
      'exercises': instance.exercises,
      'exercise_qty': instance.exerciseQty,
      'duration_exec_sum': instance.durationExecSum,
      'duration_rest_sum': instance.durationRestSum,
      'duration_sum': instance.durationSum,
      'calories_out_sum': instance.caloriesOutSum,
    };

_$SetExerciseImpl _$$SetExerciseImplFromJson(Map<String, dynamic> json) =>
    _$SetExerciseImpl(
      exerciseId: json['exercise_id'] as String,
      exerciseName: json['exercise_name'] as String?,
      repeatQty: (json['repeat_qty'] as num?)?.toInt(),
      durationExec: (json['duration_exec'] as num?)?.toDouble(),
      durationRest: (json['duration_rest'] as num?)?.toDouble(),
      caloriesOut: (json['calories_out'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$$SetExerciseImplToJson(_$SetExerciseImpl instance) =>
    <String, dynamic>{
      'exercise_id': instance.exerciseId,
      'exercise_name': instance.exerciseName,
      'repeat_qty': instance.repeatQty,
      'duration_exec': instance.durationExec,
      'duration_rest': instance.durationRest,
      'calories_out': instance.caloriesOut,
    };

_$TrainingPlanTemplateImpl _$$TrainingPlanTemplateImplFromJson(
  Map<String, dynamic> json,
) => _$TrainingPlanTemplateImpl(
  id: json['id'] as String,
  name: json['name'] as String,
  goalTrainingId: json['goal_training_id'] as String?,
  goalName: json['goal_name'] as String?,
  description: json['description'] as String?,
  trainingFormat: (json['training_format'] as num?)?.toInt() ?? 0,
  planningHorizon: (json['planning_horizon'] as num?)?.toInt() ?? 1,
  note: json['note'] as String?,
  isPublic: json['is_public'] as bool? ?? true,
  createdByName: json['created_by_name'] as String?,
  archivedAt: json['archived_at'] as String?,
  createdBy: json['created_by'] as String?,
  createdAt: json['created_at'] as String?,
  updatedAt: json['updated_at'] as String?,
  setIds:
      (json['set_ids'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const [],
  setQty: (json['set_qty'] as num?)?.toInt() ?? 0,
  exerciseQty: (json['exercise_qty'] as num?)?.toInt() ?? 0,
  durationExecSum: (json['duration_exec_sum'] as num?)?.toDouble() ?? 0,
  durationRestSum: (json['duration_rest_sum'] as num?)?.toDouble() ?? 0,
  durationSum: (json['duration_sum'] as num?)?.toDouble() ?? 0,
  caloriesOutSum: (json['calories_out_sum'] as num?)?.toDouble() ?? 0,
);

Map<String, dynamic> _$$TrainingPlanTemplateImplToJson(
  _$TrainingPlanTemplateImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'goal_training_id': instance.goalTrainingId,
  'goal_name': instance.goalName,
  'description': instance.description,
  'training_format': instance.trainingFormat,
  'planning_horizon': instance.planningHorizon,
  'note': instance.note,
  'is_public': instance.isPublic,
  'created_by_name': instance.createdByName,
  'archived_at': instance.archivedAt,
  'created_by': instance.createdBy,
  'created_at': instance.createdAt,
  'updated_at': instance.updatedAt,
  'set_ids': instance.setIds,
  'set_qty': instance.setQty,
  'exercise_qty': instance.exerciseQty,
  'duration_exec_sum': instance.durationExecSum,
  'duration_rest_sum': instance.durationRestSum,
  'duration_sum': instance.durationSum,
  'calories_out_sum': instance.caloriesOutSum,
};

_$EmployeeDutyImpl _$$EmployeeDutyImplFromJson(Map<String, dynamic> json) =>
    _$EmployeeDutyImpl(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      userName: json['user_name'] as String?,
      dutyStartAt: json['duty_start_at'] as String?,
      dutyFinishAt: json['duty_finish_at'] as String?,
      note: json['note'] as String?,
      archivedAt: json['archived_at'] as String?,
      createdBy: json['created_by'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );

Map<String, dynamic> _$$EmployeeDutyImplToJson(_$EmployeeDutyImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'user_name': instance.userName,
      'duty_start_at': instance.dutyStartAt,
      'duty_finish_at': instance.dutyFinishAt,
      'note': instance.note,
      'archived_at': instance.archivedAt,
      'created_by': instance.createdBy,
      'created_at': instance.createdAt,
      'updated_at': instance.updatedAt,
    };

_$EmployeeQualificationImpl _$$EmployeeQualificationImplFromJson(
  Map<String, dynamic> json,
) => _$EmployeeQualificationImpl(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  userName: json['user_name'] as String?,
  educationLevel: (json['education_level'] as num?)?.toInt() ?? 0,
  specialization: (json['specialization'] as num?)?.toInt() ?? 0,
  qualificationDate: json['qualification_date'] as String?,
  educationDocument: json['education_document'] as String?,
  note: json['note'] as String?,
  archivedAt: json['archived_at'] as String?,
  createdBy: json['created_by'] as String?,
  createdAt: json['created_at'] as String?,
  updatedAt: json['updated_at'] as String?,
);

Map<String, dynamic> _$$EmployeeQualificationImplToJson(
  _$EmployeeQualificationImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'user_name': instance.userName,
  'education_level': instance.educationLevel,
  'specialization': instance.specialization,
  'qualification_date': instance.qualificationDate,
  'education_document': instance.educationDocument,
  'note': instance.note,
  'archived_at': instance.archivedAt,
  'created_by': instance.createdBy,
  'created_at': instance.createdAt,
  'updated_at': instance.updatedAt,
};
