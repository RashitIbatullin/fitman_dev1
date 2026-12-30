import 'package:freezed_annotation/freezed_annotation.dart';

part 'lesson_stats_report.freezed.dart';
part 'lesson_stats_report.g.dart';

/// Элемент распределения занятий по типу или направлению.
@freezed
class LessonStatsBreakdown with _$LessonStatsBreakdown {
  const factory LessonStatsBreakdown({
    required String key,
    required String label,
    @Default(0) int count,
    @Default(0.0) double sharePercent,
  }) = _LessonStatsBreakdown;

  factory LessonStatsBreakdown.fromJson(Map<String, dynamic> json) =>
      _$LessonStatsBreakdownFromJson(json);
}

/// Ячейка тепловой карты загрузки: день недели × время суток.
@freezed
class LessonStatsHeatCell with _$LessonStatsHeatCell {
  const factory LessonStatsHeatCell({
    required int weekday,
    required int timeSlot,
    @Default(0) int lessons,
  }) = _LessonStatsHeatCell;

  factory LessonStatsHeatCell.fromJson(Map<String, dynamic> json) =>
      _$LessonStatsHeatCellFromJson(json);
}

/// Итоги отчёта «Статистика занятий».
@freezed
class LessonStatsMetrics with _$LessonStatsMetrics {
  const factory LessonStatsMetrics({
    @Default(0) int totalLessons,
    @Default(0) int canceledLessons,
    @Default(0) int rescheduledLessons,
    @Default(0) int canceledOrRescheduledLessons,
    @Default(0.0) double canceledOrRescheduledPercent,
    @Default(0) int completedGroupLessons,
    @Default(0) int groupParticipants,
    @Default(0.0) double averageGroupParticipants,
  }) = _LessonStatsMetrics;

  factory LessonStatsMetrics.fromJson(Map<String, dynamic> json) =>
      _$LessonStatsMetricsFromJson(json);
}

/// Ответ API отчёта «Статистика занятий».
@freezed
class LessonStatsReport with _$LessonStatsReport {
  const factory LessonStatsReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required LessonStatsMetrics metrics,
    @Default(<LessonStatsBreakdown>[]) List<LessonStatsBreakdown> formatDistribution,
    @Default(<LessonStatsBreakdown>[]) List<LessonStatsBreakdown> goalDistribution,
    @Default(<LessonStatsHeatCell>[]) List<LessonStatsHeatCell> heatmap,
  }) = _LessonStatsReport;

  factory LessonStatsReport.fromJson(Map<String, dynamic> json) =>
      _$LessonStatsReportFromJson(json);
}
