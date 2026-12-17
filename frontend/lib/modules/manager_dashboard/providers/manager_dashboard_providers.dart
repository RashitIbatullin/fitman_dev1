import 'package:fitman_app/services/api/manager_dashboard_api.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// HTTP-клиент сводки менеджера.
final managerDashboardApiProvider = Provider<ManagerDashboardApi>((ref) {
  return ManagerDashboardApi();
});

/// Сводка для вкладки «Главное» менеджера.
final managerDashboardSummaryProvider = FutureProvider.autoDispose
    .family<AdminDashboardSummary, String>((ref, managerId) {
      return ref
          .read(managerDashboardApiProvider)
          .getSummary(managerId: managerId);
    });
