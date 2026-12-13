/// Входные модели расписания: слот, повторяемость и участники.
///
/// Модели не зависят от HTTP: контроллер разбирает JSON, сервис работает
/// с этими классами, репозиторий — с параметрами SQL.
library;

/// Окно повторяемости слота: день недели и интервал.
class SlotScheduleInput {
  const SlotScheduleInput({
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
  });

  final int dayOfWeek;
  final String startTime;
  final String endTime;

  Map<String, Object?> toJson() => {
    'day_of_week': dayOfWeek,
    'start_time': startTime,
    'end_time': endTime,
    'is_active': true,
  };
}

/// Участник занятия: клиент, его план и оформленная услуга.
class SlotParticipantInput {
  const SlotParticipantInput({
    required this.clientId,
    this.planId,
    this.serviceId,
    this.subgroup,
  });

  final String clientId;
  final String? planId;
  final String? serviceId;
  final int? subgroup;
}

/// Проверенный слот: формат, тренер, место, вместимость и требуемое
/// оборудование.
/// Интервал использования оборудования внутри занятия.
class EquipmentUsageInterval {
  const EquipmentUsageInterval({
    required this.equipmentTypeId,
    required this.offsetMinutes,
    required this.durationMinutes,
  });

  final String equipmentTypeId;
  final int offsetMinutes;
  final int durationMinutes;

  Map<String, Object?> toJson() => {
    'equipment_type_id': equipmentTypeId,
    'offset_minutes': offsetMinutes,
    'duration_minutes': durationMinutes,
  };
}

class TrainingSlotInput {
  const TrainingSlotInput({
    required this.format,
    required this.trainerId,
    required this.instructorId,
    required this.venueType,
    required this.roomId,
    required this.roomZoneId,
    required this.meetingPoint,
    required this.locationNote,
    required this.capacityMin,
    required this.capacityMax,
    required this.durationMinutes,
    required this.groupId,
    required this.planId,
    this.programMode = 1,
    this.subgroupCount = 1,
    this.isTrial = false,
    required this.equipmentTypeIds,
    this.equipmentIntervals = const [],
    required this.schedule,
  });

  final int format;
  final String trainerId;
  final String? instructorId;
  final int venueType;
  final String? roomId;
  final String? roomZoneId;
  final String? meetingPoint;
  final String? locationNote;
  final int capacityMin;
  final int capacityMax;
  final int durationMinutes;
  final String? groupId;
  final String? planId;
  final int programMode;
  final int subgroupCount;
  final bool isTrial;
  final List<String> equipmentTypeIds;
  final List<EquipmentUsageInterval> equipmentIntervals;
  final List<SlotScheduleInput> schedule;

  /// Снимок для аудита: без HTTP-полей и с читаемыми значениями.
  Map<String, Object?> toSnapshot() => {
    'format': format,
    'trainer_id': trainerId,
    'instructor_id': instructorId,
    'venue_type': venueType,
    'room_id': roomId,
    'room_zone_id': roomZoneId,
    'meeting_point': meetingPoint,
    'location_note': locationNote,
    'capacity_min': capacityMin,
    'capacity_max': capacityMax,
    'duration_minutes': durationMinutes,
    'group_id': groupId,
    'plan_id': planId,
    'program_mode': programMode,
    'subgroup_count': subgroupCount,
    'is_trial': isTrial,
    'equipment_type_ids': equipmentTypeIds,
    'equipment_intervals': [
      for (final interval in equipmentIntervals) interval.toJson(),
    ],
    'schedule': [for (final item in schedule) item.toJson()],
  };
}

/// Результат создания серии: занятия, конфликты и некритичные предупреждения.
class LessonSeriesResult {
  const LessonSeriesResult({
    required this.lessons,
    required this.conflicts,
    required this.warnings,
  });

  final List<Map<String, dynamic>> lessons;
  final List<Map<String, dynamic>> conflicts;
  final List<Map<String, dynamic>> warnings;

  bool get hasConflicts => conflicts.isNotEmpty;
}
