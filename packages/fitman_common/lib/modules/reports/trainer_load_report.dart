import 'package:freezed_annotation/freezed_annotation.dart';

part 'trainer_load_report.freezed.dart';
part 'trainer_load_report.g.dart';

/// Строка отчёта «Загрузка тренеров» за месяц.
@freezed
class TrainerLoadRow with _$TrainerLoadRow {
  const TrainerLoadRow._();

  const factory TrainerLoadRow({
    required String trainerId,
    required String trainerName,
    @Default(false) bool archived,
    @Default(0) int completedLessons,
    @Default(0) int completedMinutes,
    @Default(0) int plannedLessons,
    @Default(0) int cancelledLessons,
    @Default(0) int individualLessons,
    @Default(0) int groupLessons,
    @Default(0) int clientsStart,
    @Default(0) int clientsEnd,
    @Default(0) int activeClients,
    @Default(0.0) double serviceRevenue,
    @Default(0.0) double clubCardRevenue,
    @Default(0.0) double totalRevenue,
    @Default(0.0) double avgRevenuePerClient,
  }) = _TrainerLoadRow;

  factory TrainerLoadRow.fromJson(Map<String, dynamic> json) =>
      _$TrainerLoadRowFromJson(json);

  /// Рабочие часы по табелю: минуты проведённых занятий / 60.
  double get completedHours => completedMinutes / 60;

  /// Доля проведённых занятий от неотменённых плановых, в процентах.
  double get loadPercent {
    if (plannedLessons <= 0) return 0;
    return completedLessons * 100 / plannedLessons;
  }
}

/// Итоги по видимым строкам отчёта.
@freezed
class TrainerLoadTotals with _$TrainerLoadTotals {
  const factory TrainerLoadTotals({
    @Default(0) int trainers,
    @Default(0) int completedLessons,
    @Default(0) int completedMinutes,
    @Default(0) int plannedLessons,
    @Default(0) int cancelledLessons,
    @Default(0) int individualLessons,
    @Default(0) int groupLessons,
    @Default(0) int clientsStart,
    @Default(0) int clientsEnd,
    @Default(0) int activeClients,
    @Default(0.0) double serviceRevenue,
    @Default(0.0) double clubCardRevenue,
    @Default(0.0) double totalRevenue,
    @Default(0.0) double avgRevenuePerClient,
  }) = _TrainerLoadTotals;

  factory TrainerLoadTotals.fromJson(Map<String, dynamic> json) =>
      _$TrainerLoadTotalsFromJson(json);
}

/// Ответ API отчёта «Загрузка тренеров по месяцам».
@freezed
class TrainerLoadReport with _$TrainerLoadReport {
  const factory TrainerLoadReport({
    /// Месяц в формате `YYYY-MM`.
    required String month,

    /// Первый день месяца включительно (`YYYY-MM-DD`).
    required String periodStart,

    /// Последний день месяца включительно (`YYYY-MM-DD`).
    required String periodEnd,

    /// Часовой пояс центра, в котором считались границы месяца.
    required String timezone,

    /// Когда построен снимок.
    required DateTime generatedAt,

    /// Кто построил снимок; `null` — системный фоновый расчёт.
    String? generatedBy,

    /// Текущий месяц ещё не закрыт, данные предварительные.
    @Default(false) bool isProvisional,

    /// Пользователь может пересчитать снимок (`reports.create`).
    @Default(false) bool canRebuild,

    @Default(<TrainerLoadRow>[]) List<TrainerLoadRow> rows,
    required TrainerLoadTotals totals,
  }) = _TrainerLoadReport;

  factory TrainerLoadReport.fromJson(Map<String, dynamic> json) =>
      _$TrainerLoadReportFromJson(json);
}
