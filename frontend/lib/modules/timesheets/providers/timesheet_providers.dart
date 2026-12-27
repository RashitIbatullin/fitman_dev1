import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

/// Параметры запроса табеля; равенство нужно для кэша family-провайдера.
class TimesheetQuery {
  const TimesheetQuery({
    required this.from,
    required this.to,
    required this.grid,
    required this.group,
    this.employeeId,
    this.includeArchived = false,
  });

  final String from;
  final String to;
  final String grid;
  final String group;
  final String? employeeId;
  final bool includeArchived;

  @override
  bool operator ==(Object other) {
    return other is TimesheetQuery &&
        other.from == from &&
        other.to == to &&
        other.grid == grid &&
        other.group == group &&
        other.employeeId == employeeId &&
        other.includeArchived == includeArchived;
  }

  @override
  int get hashCode =>
      Object.hash(from, to, grid, group, employeeId, includeArchived);
}

final timesheetProvider =
    FutureProvider.autoDispose.family<TimesheetData, TimesheetQuery>((
      ref,
      query,
    ) {
      return ApiService.getTimesheet(
        from: query.from,
        to: query.to,
        grid: query.grid,
        group: query.group,
        employeeId: query.employeeId,
        includeArchived: query.includeArchived,
      );
    });
