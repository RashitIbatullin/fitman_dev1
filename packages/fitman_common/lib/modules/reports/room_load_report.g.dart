// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'room_load_report.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$RoomLoadRoomImpl _$$RoomLoadRoomImplFromJson(Map<String, dynamic> json) =>
    _$RoomLoadRoomImpl(
      roomId: json['room_id'] as String,
      roomName: json['room_name'] as String,
      capacity: (json['capacity'] as num?)?.toInt() ?? 0,
      lessonCount: (json['lesson_count'] as num?)?.toInt() ?? 0,
      lessonMinutes: (json['lesson_minutes'] as num?)?.toDouble() ?? 0.0,
      participants: (json['participants'] as num?)?.toInt() ?? 0,
      occupancyPercent: (json['occupancy_percent'] as num?)?.toDouble() ?? 0.0,
      sharePercent: (json['share_percent'] as num?)?.toDouble() ?? 0.0,
    );

Map<String, dynamic> _$$RoomLoadRoomImplToJson(_$RoomLoadRoomImpl instance) =>
    <String, dynamic>{
      'room_id': instance.roomId,
      'room_name': instance.roomName,
      'capacity': instance.capacity,
      'lesson_count': instance.lessonCount,
      'lesson_minutes': instance.lessonMinutes,
      'participants': instance.participants,
      'occupancy_percent': instance.occupancyPercent,
      'share_percent': instance.sharePercent,
    };

_$RoomLoadMetricsImpl _$$RoomLoadMetricsImplFromJson(
  Map<String, dynamic> json,
) => _$RoomLoadMetricsImpl(
  totalLessons: (json['total_lessons'] as num?)?.toInt() ?? 0,
  totalMinutes: (json['total_minutes'] as num?)?.toDouble() ?? 0.0,
  totalParticipants: (json['total_participants'] as num?)?.toInt() ?? 0,
  averageOccupancyPercent:
      (json['average_occupancy_percent'] as num?)?.toDouble() ?? 0.0,
  roomsUsed: (json['rooms_used'] as num?)?.toInt() ?? 0,
  roomsTotal: (json['rooms_total'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$$RoomLoadMetricsImplToJson(
  _$RoomLoadMetricsImpl instance,
) => <String, dynamic>{
  'total_lessons': instance.totalLessons,
  'total_minutes': instance.totalMinutes,
  'total_participants': instance.totalParticipants,
  'average_occupancy_percent': instance.averageOccupancyPercent,
  'rooms_used': instance.roomsUsed,
  'rooms_total': instance.roomsTotal,
};

_$RoomLoadReportImpl _$$RoomLoadReportImplFromJson(Map<String, dynamic> json) =>
    _$RoomLoadReportImpl(
      periodStart: json['period_start'] as String,
      periodEnd: json['period_end'] as String,
      timezone: json['timezone'] as String,
      generatedAt: DateTime.parse(json['generated_at'] as String),
      isProvisional: json['is_provisional'] as bool? ?? false,
      canRebuild: json['can_rebuild'] as bool? ?? false,
      metrics: RoomLoadMetrics.fromJson(
        json['metrics'] as Map<String, dynamic>,
      ),
      rooms:
          (json['rooms'] as List<dynamic>?)
              ?.map((e) => RoomLoadRoom.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <RoomLoadRoom>[],
    );

Map<String, dynamic> _$$RoomLoadReportImplToJson(
  _$RoomLoadReportImpl instance,
) => <String, dynamic>{
  'period_start': instance.periodStart,
  'period_end': instance.periodEnd,
  'timezone': instance.timezone,
  'generated_at': instance.generatedAt.toIso8601String(),
  'is_provisional': instance.isProvisional,
  'can_rebuild': instance.canRebuild,
  'metrics': instance.metrics,
  'rooms': instance.rooms,
};
