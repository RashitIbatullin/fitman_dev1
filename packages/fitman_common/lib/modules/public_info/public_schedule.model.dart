import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:json_annotation/json_annotation.dart';

part 'public_schedule.model.g.dart';

/// Публичное занятие: без клиентов, состава групп и служебных полей.
@JsonSerializable()
class PublicScheduleLesson extends Equatable {
  final String id;
  final String title;
  final String groupName;
  final String? roomName;
  final String? trainerName;

  @CustomDateTimeConverter()
  final DateTime startAt;

  @CustomDateTimeConverter()
  final DateTime finishAt;

  final int capacity;
  final int participants;

  const PublicScheduleLesson({
    required this.id,
    required this.title,
    this.groupName = '',
    this.roomName,
    this.trainerName,
    required this.startAt,
    required this.finishAt,
    this.capacity = 0,
    this.participants = 0,
  });

  int get freeSpots {
    final free = capacity - participants;
    return free > 0 ? free : 0;
  }

  factory PublicScheduleLesson.fromJson(Map<String, dynamic> json) =>
      _$PublicScheduleLessonFromJson(json);

  Map<String, dynamic> toJson() => _$PublicScheduleLessonToJson(this);

  @override
  List<Object?> get props => [
    id,
    title,
    groupName,
    roomName,
    trainerName,
    startAt,
    finishAt,
    capacity,
    participants,
  ];
}

/// Расписание центра на сегодня.
@JsonSerializable()
class PublicTodaySchedule extends Equatable {
  final String date;
  final String timezone;
  final List<PublicScheduleLesson> lessons;

  const PublicTodaySchedule({
    required this.date,
    required this.timezone,
    this.lessons = const [],
  });

  factory PublicTodaySchedule.fromJson(Map<String, dynamic> json) =>
      _$PublicTodayScheduleFromJson(json);

  Map<String, dynamic> toJson() => _$PublicTodayScheduleToJson(this);

  @override
  List<Object?> get props => [date, timezone, lessons];
}
