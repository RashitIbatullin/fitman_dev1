import 'package:fitman_common/fitman_common.dart';
import 'base_api.dart';

/// Service class for schedule-related APIs.
class ScheduleApiService extends BaseApiService {
  ScheduleApiService({super.client});

  /// Fetches the main schedule.
  Future<List<ScheduleItem>> getSchedule({
    DateTime? from,
    DateTime? to,
    String? userId,
    String? managerId,
  }) async {
    final data = await get(
      '/api/schedule',
      queryParams: {
        if (from != null) 'from': from.toUtc().toIso8601String(),
        if (to != null) 'to': to.toUtc().toIso8601String(),
        'user_id': ?userId,
        'manager_id': ?managerId,
      },
    );
    final scheduleList = data['schedule'] as List;
    return scheduleList.map((item) => ScheduleItem.fromJson(item)).toList();
  }

  /// Fetches work schedules.
  Future<List<dynamic>> getWorkSchedules() async {
    return await get('/api/work-schedules');
  }

  /// Updates a work schedule.
  Future<void> updateWorkSchedule(Map<String, dynamic> schedule) async {
    await put('/api/work-schedules', body: schedule);
  }

  /// Коллизии предлагаемого расписания с помещениями и группами.
  Future<Map<String, dynamic>> getWorkScheduleConflicts(
    String id, {
    required String startTime,
    required String endTime,
    required bool isDayOff,
  }) async {
    return await get(
      '/api/work-schedules/$id/conflicts',
      queryParams: {
        'start_time': startTime,
        'end_time': endTime,
        'is_day_off': isDayOff.toString(),
      },
    );
  }
}
