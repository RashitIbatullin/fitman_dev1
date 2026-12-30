import 'base_api.dart';
import 'package:fitman_common/fitman_common.dart';

/// API обобщённых слотов расписания и занятий.
class TrainingSlotApi extends BaseApiService {
  TrainingSlotApi({super.client});

  Future<AutoScheduleResult> buildAutoSchedule({
    required String startDate,
    required String endDate,
    required int sessionsPerWeek,
    required int durationMinutes,
    required bool onlyUnscheduled,
    required bool publish,
    List<String>? clientIds,
  }) async {
    final data = await post(
      '/api/auto-schedule',
      body: {
        'start_date': startDate,
        'end_date': endDate,
        'sessions_per_week': sessionsPerWeek,
        'duration_minutes': durationMinutes,
        'only_unscheduled': onlyUnscheduled,
        'publish': publish,
        'client_ids': ?clientIds,
      },
    );
    return AutoScheduleResult.fromJson(data as Map<String, dynamic>);
  }

  Future<List<dynamic>> list({bool includeArchived = false}) async {
    final data = await get(
      '/api/training-slots',
      queryParams: {if (includeArchived) 'include_archived': 'true'},
    );
    return data['slots'] as List<dynamic>;
  }

  Future<List<dynamic>> rooms() async {
    final data = await get('/api/training-slots/rooms');
    return data['rooms'] as List<dynamic>;
  }

  Future<List<dynamic>> equipmentTypes() async {
    final data = await get('/api/training-slots/equipment-types');
    return data['equipment_types'] as List<dynamic>;
  }

  Future<Map<String, dynamic>> getSlot(String id) async {
    final data = await get('/api/training-slots/$id');
    return (data['slot'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    final data = await post('/api/training-slots', body: body);
    return (data['slot'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> update(
    String id,
    Map<String, dynamic> body,
  ) async {
    final data = await put('/api/training-slots/$id', body: body);
    return (data['slot'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> archive(String id, {String? reason}) async {
    final data = await post(
      '/api/training-slots/$id/archive',
      body: {'reason': reason},
    );
    return (data['slot'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> restore(String id) async {
    final data = await post('/api/training-slots/$id/restore', body: const {});
    return (data['slot'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> publish(String id) async {
    final data = await post('/api/training-slots/$id/publish', body: const {});
    return (data['slot'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> unpublish(String id) async {
    final data = await post(
      '/api/training-slots/$id/unpublish',
      body: const {},
    );
    return (data['slot'] as Map).cast<String, dynamic>();
  }

  Future<int> cancelAllLessons(String slotId, {required String comment}) async {
    final data = await post(
      '/api/training-slots/$slotId/cancel-lessons',
      body: {'comment': comment},
    );
    return (data['cancelled'] as num?)?.toInt() ?? 0;
  }

  Future<Map<String, dynamic>> applySchedule(String slotId) async {
    final data = await post(
      '/api/training-slots/$slotId/apply-schedule',
      body: const {},
    );
    return data.cast<String, dynamic>();
  }

  Future<List<dynamic>> createLessons(
    String slotId, {
    required List<String> dates,
    List<Map<String, dynamic>> participants = const [],
    int? durationMinutes,
    List<Map<String, dynamic>> schedule = const [],
  }) async {
    final data = await post(
      '/api/training-slots/$slotId/lessons',
      body: {
        'dates': dates,
        'participants': participants,
        'duration_minutes': durationMinutes,
        if (schedule.isNotEmpty) 'schedule': schedule,
      },
    );
    return data['lessons'] as List<dynamic>;
  }

  Future<List<dynamic>> reschedules({DateTime? from, DateTime? to}) async {
    final data = await get(
      '/api/lessons/reschedules',
      queryParams: {
        if (from != null) 'from': from.toIso8601String(),
        if (to != null) 'to': to.toIso8601String(),
      },
    );
    return data['items'] as List<dynamic>;
  }

  Future<List<dynamic>> lessons(String slotId) async {
    final data = await get('/api/training-slots/$slotId/lessons');
    return data['lessons'] as List<dynamic>;
  }

  Future<Map<String, dynamic>> getLesson(String id) async {
    final data = await get('/api/lessons/$id');
    return (data['lesson'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> cancelLesson(
    String id, {
    required String reasonCode,
    String? comment,
  }) async {
    final data = await post(
      '/api/lessons/$id/cancel',
      body: {'reason_code': reasonCode, 'comment': ?comment},
    );
    return (data['lesson'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> markAttendance(
    String id,
    Map<String, int> attendance,
  ) async {
    final data = await post(
      '/api/lessons/$id/attendance',
      body: {'attendance': attendance},
    );
    return (data['lesson'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> completeLesson(
    String id, {
    required Map<String, int> attendance,
    String? note,
  }) async {
    final data = await post(
      '/api/lessons/$id/complete',
      body: {
        'attendance': attendance,
        if (note != null && note.isNotEmpty) 'note': note,
      },
    );
    return (data['lesson'] as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> rescheduleLesson(
    String id, {
    required String startAt,
    int? durationMinutes,
    String? roomId,
    String reasonCode = 'admin',
    String? comment,
  }) async {
    final data = await post(
      '/api/lessons/$id/reschedule',
      body: {
        'start_at': startAt,
        'duration_minutes': durationMinutes,
        'room_id': roomId,
        'reason_code': reasonCode,
        'comment': ?comment,
      },
    );
    return (data['lesson'] as Map).cast<String, dynamic>();
  }
}
