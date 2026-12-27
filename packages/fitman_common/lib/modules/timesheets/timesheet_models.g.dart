// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'timesheet_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$TimesheetColumnImpl _$$TimesheetColumnImplFromJson(
  Map<String, dynamic> json,
) => _$TimesheetColumnImpl(
  key: json['key'] as String,
  label: json['label'] as String,
  startDate: json['start_date'] as String,
  endDate: json['end_date'] as String,
);

Map<String, dynamic> _$$TimesheetColumnImplToJson(
  _$TimesheetColumnImpl instance,
) => <String, dynamic>{
  'key': instance.key,
  'label': instance.label,
  'start_date': instance.startDate,
  'end_date': instance.endDate,
};

_$TimesheetLessonImpl _$$TimesheetLessonImplFromJson(
  Map<String, dynamic> json,
) => _$TimesheetLessonImpl(
  id: json['id'] as String,
  title: json['title'] as String,
  startAt: json['start_at'] as String,
  endAt: json['end_at'] as String,
  minutes: (json['minutes'] as num).toInt(),
);

Map<String, dynamic> _$$TimesheetLessonImplToJson(
  _$TimesheetLessonImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'start_at': instance.startAt,
  'end_at': instance.endAt,
  'minutes': instance.minutes,
};

_$TimesheetRowImpl _$$TimesheetRowImplFromJson(Map<String, dynamic> json) =>
    _$TimesheetRowImpl(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String?,
      totalMinutes: (json['total_minutes'] as num?)?.toInt() ?? 0,
      lessonCount: (json['lesson_count'] as num?)?.toInt() ?? 0,
      cells: Map<String, int>.from(json['cells'] as Map),
      archived: json['archived'] as bool? ?? false,
      lessons:
          (json['lessons'] as List<dynamic>?)
              ?.map((e) => TimesheetLesson.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <TimesheetLesson>[],
    );

Map<String, dynamic> _$$TimesheetRowImplToJson(_$TimesheetRowImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'subtitle': instance.subtitle,
      'total_minutes': instance.totalMinutes,
      'lesson_count': instance.lessonCount,
      'cells': instance.cells,
      'archived': instance.archived,
      'lessons': instance.lessons,
    };

_$TimesheetEmployeeImpl _$$TimesheetEmployeeImplFromJson(
  Map<String, dynamic> json,
) => _$TimesheetEmployeeImpl(
  id: json['id'] as String,
  title: json['title'] as String,
  subtitle: json['subtitle'] as String?,
  archived: json['archived'] as bool? ?? false,
);

Map<String, dynamic> _$$TimesheetEmployeeImplToJson(
  _$TimesheetEmployeeImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'subtitle': instance.subtitle,
  'archived': instance.archived,
};

_$TimesheetDataImpl _$$TimesheetDataImplFromJson(Map<String, dynamic> json) =>
    _$TimesheetDataImpl(
      mode: json['mode'] as String,
      from: json['from'] as String,
      to: json['to'] as String,
      grid: json['grid'] as String,
      timezone: json['timezone'] as String,
      columns: (json['columns'] as List<dynamic>)
          .map((e) => TimesheetColumn.fromJson(e as Map<String, dynamic>))
          .toList(),
      rows: (json['rows'] as List<dynamic>)
          .map((e) => TimesheetRow.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalMinutes: (json['total_minutes'] as num).toInt(),
      totalLessons: (json['total_lessons'] as num).toInt(),
      columnTotals: Map<String, int>.from(json['column_totals'] as Map),
      employees: (json['employees'] as List<dynamic>)
          .map((e) => TimesheetEmployee.fromJson(e as Map<String, dynamic>))
          .toList(),
      employee: json['employee'] == null
          ? null
          : TimesheetEmployee.fromJson(
              json['employee'] as Map<String, dynamic>,
            ),
    );

Map<String, dynamic> _$$TimesheetDataImplToJson(_$TimesheetDataImpl instance) =>
    <String, dynamic>{
      'mode': instance.mode,
      'from': instance.from,
      'to': instance.to,
      'grid': instance.grid,
      'timezone': instance.timezone,
      'columns': instance.columns,
      'rows': instance.rows,
      'total_minutes': instance.totalMinutes,
      'total_lessons': instance.totalLessons,
      'column_totals': instance.columnTotals,
      'employees': instance.employees,
      'employee': instance.employee,
    };
