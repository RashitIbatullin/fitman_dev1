import 'package:freezed_annotation/freezed_annotation.dart';

part 'group_activity_report.freezed.dart';
part 'group_activity_report.g.dart';

/// Строка тренировочной группы в отчёте.
@freezed
class GroupActivityRow with _$GroupActivityRow {
  const factory GroupActivityRow({
    required String groupId,
    required String groupName,
    @Default(0) int maxParticipants,
    @Default(0) int membersCount,
    @Default(0) int joinedCount,
    @Default(0) int leftCount,
    @Default(0) int lessonCount,
    @Default(0) int completedLessons,
    @Default(0) int attendedCount,
    @Default(0.0) double fillPercent,
    @Default(0.0) double attendancePercent,
  }) = _GroupActivityRow;

  factory GroupActivityRow.fromJson(Map<String, dynamic> json) =>
      _$GroupActivityRowFromJson(json);
}

/// Итоги отчёта по группам.
@freezed
class GroupActivityMetrics with _$GroupActivityMetrics {
  const factory GroupActivityMetrics({
    @Default(0) int totalGroups,
    @Default(0) int totalMembers,
    @Default(0) int totalSeats,
    @Default(0.0) double averageFillPercent,
    @Default(0) int totalLessons,
    @Default(0) int completedLessons,
    @Default(0) int attendedCount,
    @Default(0.0) double attendancePercent,
  }) = _GroupActivityMetrics;

  factory GroupActivityMetrics.fromJson(Map<String, dynamic> json) =>
      _$GroupActivityMetricsFromJson(json);
}

/// Ответ API отчёта «Группы: состав и посещаемость».
@freezed
class GroupActivityReport with _$GroupActivityReport {
  const factory GroupActivityReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required GroupActivityMetrics metrics,
    @Default(<GroupActivityRow>[]) List<GroupActivityRow> groups,
  }) = _GroupActivityReport;

  factory GroupActivityReport.fromJson(Map<String, dynamic> json) =>
      _$GroupActivityReportFromJson(json);
}
