// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'payroll_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$PayrollEmployeeRowImpl _$$PayrollEmployeeRowImplFromJson(
  Map<String, dynamic> json,
) => _$PayrollEmployeeRowImpl(
  employeeId: json['employee_id'] as String,
  employeeName: json['employee_name'] as String,
  workedMinutes: (json['worked_minutes'] as num?)?.toInt() ?? 0,
  lessonCount: (json['lesson_count'] as num?)?.toInt() ?? 0,
  individualLessons: (json['individual_lessons'] as num?)?.toInt() ?? 0,
  groupLessons: (json['group_lessons'] as num?)?.toInt() ?? 0,
  sharePercent: (json['share_percent'] as num?)?.toDouble() ?? 0.0,
);

Map<String, dynamic> _$$PayrollEmployeeRowImplToJson(
  _$PayrollEmployeeRowImpl instance,
) => <String, dynamic>{
  'employee_id': instance.employeeId,
  'employee_name': instance.employeeName,
  'worked_minutes': instance.workedMinutes,
  'lesson_count': instance.lessonCount,
  'individual_lessons': instance.individualLessons,
  'group_lessons': instance.groupLessons,
  'share_percent': instance.sharePercent,
};

_$PayrollMetricsImpl _$$PayrollMetricsImplFromJson(Map<String, dynamic> json) =>
    _$PayrollMetricsImpl(
      totalEmployees: (json['total_employees'] as num?)?.toInt() ?? 0,
      totalWorkedMinutes: (json['total_worked_minutes'] as num?)?.toInt() ?? 0,
      totalLessons: (json['total_lessons'] as num?)?.toInt() ?? 0,
      totalIndividualLessons:
          (json['total_individual_lessons'] as num?)?.toInt() ?? 0,
      totalGroupLessons: (json['total_group_lessons'] as num?)?.toInt() ?? 0,
    );

Map<String, dynamic> _$$PayrollMetricsImplToJson(
  _$PayrollMetricsImpl instance,
) => <String, dynamic>{
  'total_employees': instance.totalEmployees,
  'total_worked_minutes': instance.totalWorkedMinutes,
  'total_lessons': instance.totalLessons,
  'total_individual_lessons': instance.totalIndividualLessons,
  'total_group_lessons': instance.totalGroupLessons,
};

_$PayrollReportImpl _$$PayrollReportImplFromJson(Map<String, dynamic> json) =>
    _$PayrollReportImpl(
      periodStart: json['period_start'] as String,
      periodEnd: json['period_end'] as String,
      timezone: json['timezone'] as String,
      generatedAt: DateTime.parse(json['generated_at'] as String),
      isProvisional: json['is_provisional'] as bool? ?? false,
      canRebuild: json['can_rebuild'] as bool? ?? false,
      metrics: PayrollMetrics.fromJson(json['metrics'] as Map<String, dynamic>),
      employees:
          (json['employees'] as List<dynamic>?)
              ?.map(
                (e) => PayrollEmployeeRow.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const <PayrollEmployeeRow>[],
    );

Map<String, dynamic> _$$PayrollReportImplToJson(_$PayrollReportImpl instance) =>
    <String, dynamic>{
      'period_start': instance.periodStart,
      'period_end': instance.periodEnd,
      'timezone': instance.timezone,
      'generated_at': instance.generatedAt.toIso8601String(),
      'is_provisional': instance.isProvisional,
      'can_rebuild': instance.canRebuild,
      'metrics': instance.metrics,
      'employees': instance.employees,
    };
