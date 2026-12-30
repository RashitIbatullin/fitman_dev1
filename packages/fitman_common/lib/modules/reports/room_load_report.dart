import 'package:freezed_annotation/freezed_annotation.dart';

part 'room_load_report.freezed.dart';
part 'room_load_report.g.dart';

/// Строка зала в отчёте «Загрузка залов».
@freezed
class RoomLoadRoom with _$RoomLoadRoom {
  const factory RoomLoadRoom({
    required String roomId,
    required String roomName,
    @Default(0) int capacity,
    @Default(0) int lessonCount,
    @Default(0.0) double lessonMinutes,
    @Default(0) int participants,
    @Default(0.0) double occupancyPercent,
    @Default(0.0) double sharePercent,
  }) = _RoomLoadRoom;

  factory RoomLoadRoom.fromJson(Map<String, dynamic> json) =>
      _$RoomLoadRoomFromJson(json);
}

/// Итоги отчёта «Загрузка залов».
@freezed
class RoomLoadMetrics with _$RoomLoadMetrics {
  const factory RoomLoadMetrics({
    @Default(0) int totalLessons,
    @Default(0.0) double totalMinutes,
    @Default(0) int totalParticipants,
    @Default(0.0) double averageOccupancyPercent,
    @Default(0) int roomsUsed,
    @Default(0) int roomsTotal,
  }) = _RoomLoadMetrics;

  factory RoomLoadMetrics.fromJson(Map<String, dynamic> json) =>
      _$RoomLoadMetricsFromJson(json);
}

/// Ответ API отчёта «Загрузка залов».
@freezed
class RoomLoadReport with _$RoomLoadReport {
  const factory RoomLoadReport({
    required String periodStart,
    required String periodEnd,
    required String timezone,
    required DateTime generatedAt,
    @Default(false) bool isProvisional,
    @Default(false) bool canRebuild,
    required RoomLoadMetrics metrics,
    @Default(<RoomLoadRoom>[]) List<RoomLoadRoom> rooms,
  }) = _RoomLoadReport;

  factory RoomLoadReport.fromJson(Map<String, dynamic> json) =>
      _$RoomLoadReportFromJson(json);
}
