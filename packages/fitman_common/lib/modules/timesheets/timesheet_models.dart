import 'package:freezed_annotation/freezed_annotation.dart';

part 'timesheet_models.freezed.dart';
part 'timesheet_models.g.dart';

/// Колонка табеля — день, неделя или месяц выбранного периода.
@freezed
class TimesheetColumn with _$TimesheetColumn {
  const factory TimesheetColumn({
    required String key,
    required String label,
    required String startDate,
    required String endDate,
  }) = _TimesheetColumn;

  factory TimesheetColumn.fromJson(Map<String, dynamic> json) =>
      _$TimesheetColumnFromJson(json);
}

/// Занятие в раскрытии строки клиента одиночного табеля.
@freezed
class TimesheetLesson with _$TimesheetLesson {
  const factory TimesheetLesson({
    required String id,
    required String title,
    required String startAt,
    required String endAt,
    required int minutes,
  }) = _TimesheetLesson;

  factory TimesheetLesson.fromJson(Map<String, dynamic> json) =>
      _$TimesheetLessonFromJson(json);
}

/// Строка табеля: сотрудник в групповом режиме или клиент в одиночном.
@freezed
class TimesheetRow with _$TimesheetRow {
  const factory TimesheetRow({
    required String id,
    required String title,
    String? subtitle,
    @Default(0) int totalMinutes,
    @Default(0) int lessonCount,
    required Map<String, int> cells,
    @Default(false) bool archived,
    @Default(<TimesheetLesson>[]) List<TimesheetLesson> lessons,
  }) = _TimesheetRow;

  factory TimesheetRow.fromJson(Map<String, dynamic> json) =>
      _$TimesheetRowFromJson(json);
}

/// Сотрудник, чей одиночный табель открыт.
@freezed
class TimesheetEmployee with _$TimesheetEmployee {
  const factory TimesheetEmployee({
    required String id,
    required String title,
    String? subtitle,
    @Default(false) bool archived,
  }) = _TimesheetEmployee;

  factory TimesheetEmployee.fromJson(Map<String, dynamic> json) =>
      _$TimesheetEmployeeFromJson(json);
}

/// Результат табеля за период: строки, колонки и итоги.
@freezed
class TimesheetData with _$TimesheetData {
  const factory TimesheetData({
    required String mode,
    required String from,
    required String to,
    required String grid,
    required String timezone,
    required List<TimesheetColumn> columns,
    required List<TimesheetRow> rows,
    required int totalMinutes,
    required int totalLessons,
    required Map<String, int> columnTotals,
    required List<TimesheetEmployee> employees,
    TimesheetEmployee? employee,
  }) = _TimesheetData;

  factory TimesheetData.fromJson(Map<String, dynamic> json) =>
      _$TimesheetDataFromJson(json);
}
