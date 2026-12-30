import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'auto_schedule_result.g.dart';

/// Предупреждение или причина пропуска клиента при авторасписании.
@JsonSerializable()
class AutoScheduleIssue extends Equatable {
  final String clientId;
  final String clientName;
  final String message;

  const AutoScheduleIssue({
    required this.clientId,
    required this.clientName,
    required this.message,
  });

  factory AutoScheduleIssue.fromJson(Map<String, dynamic> json) =>
      _$AutoScheduleIssueFromJson(json);

  Map<String, dynamic> toJson() => _$AutoScheduleIssueToJson(this);

  @override
  List<Object?> get props => [clientId, clientName, message];
}

/// Итог автоматического составления расписания.
@JsonSerializable()
class AutoScheduleResult extends Equatable {
  final String periodStart;
  final String periodEnd;
  final int sessionsPerWeek;
  final int durationMinutes;
  final bool onlyUnscheduled;
  final bool publish;
  final int clientsConsidered;
  final int clientsScheduled;
  final int clientsSkipped;
  final int slotsCreated;
  final int lessonsCreated;
  final List<AutoScheduleIssue> issues;

  const AutoScheduleResult({
    required this.periodStart,
    required this.periodEnd,
    required this.sessionsPerWeek,
    required this.durationMinutes,
    required this.onlyUnscheduled,
    required this.publish,
    this.clientsConsidered = 0,
    this.clientsScheduled = 0,
    this.clientsSkipped = 0,
    this.slotsCreated = 0,
    this.lessonsCreated = 0,
    this.issues = const [],
  });

  factory AutoScheduleResult.fromJson(Map<String, dynamic> json) =>
      _$AutoScheduleResultFromJson(json);

  Map<String, dynamic> toJson() => _$AutoScheduleResultToJson(this);

  @override
  List<Object?> get props => [
        periodStart,
        periodEnd,
        sessionsPerWeek,
        durationMinutes,
        onlyUnscheduled,
        publish,
        clientsConsidered,
        clientsScheduled,
        clientsSkipped,
        slotsCreated,
        lessonsCreated,
        issues,
      ];
}
