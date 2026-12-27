import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// API дашборда «Табели».
class TimesheetsApiService extends BaseApiService {
  TimesheetsApiService({super.client});

  Future<TimesheetData> getTimesheet({
    required String from,
    required String to,
    required String grid,
    String group = 'all',
    String? employeeId,
    bool includeArchived = false,
  }) async {
    final data = await get(
      '/api/timesheets',
      queryParams: {
        'from': from,
        'to': to,
        'grid': grid,
        'group': group,
        if (employeeId != null && employeeId.isNotEmpty)
          'employee_id': employeeId,
        if (includeArchived) 'include_archived': 'true',
      },
    );
    return TimesheetData.fromJson(data as Map<String, dynamic>);
  }
}
