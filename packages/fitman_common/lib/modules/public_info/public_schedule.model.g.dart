// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'public_schedule.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PublicScheduleLesson _$PublicScheduleLessonFromJson(
  Map<String, dynamic> json,
) => PublicScheduleLesson(
  id: json['id'] as String,
  title: json['title'] as String,
  groupName: json['group_name'] as String? ?? '',
  roomName: json['room_name'] as String?,
  trainerName: json['trainer_name'] as String?,
  startAt: const CustomDateTimeConverter().fromJson(json['start_at'] as Object),
  finishAt: const CustomDateTimeConverter().fromJson(
    json['finish_at'] as Object,
  ),
  capacity: (json['capacity'] as num?)?.toInt() ?? 0,
  participants: (json['participants'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$PublicScheduleLessonToJson(
  PublicScheduleLesson instance,
) => <String, dynamic>{
  'id': instance.id,
  'title': instance.title,
  'group_name': instance.groupName,
  'room_name': instance.roomName,
  'trainer_name': instance.trainerName,
  'start_at': const CustomDateTimeConverter().toJson(instance.startAt),
  'finish_at': const CustomDateTimeConverter().toJson(instance.finishAt),
  'capacity': instance.capacity,
  'participants': instance.participants,
};

PublicTodaySchedule _$PublicTodayScheduleFromJson(Map<String, dynamic> json) =>
    PublicTodaySchedule(
      date: json['date'] as String,
      timezone: json['timezone'] as String,
      lessons:
          (json['lessons'] as List<dynamic>?)
              ?.map(
                (e) => PublicScheduleLesson.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
    );

Map<String, dynamic> _$PublicTodayScheduleToJson(
  PublicTodaySchedule instance,
) => <String, dynamic>{
  'date': instance.date,
  'timezone': instance.timezone,
  'lessons': instance.lessons,
};
