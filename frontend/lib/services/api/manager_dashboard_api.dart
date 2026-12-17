import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// HTTP-клиент сводки главного экрана менеджера.
class ManagerDashboardApi extends BaseApiService {
  ManagerDashboardApi({super.client});

  Future<AdminDashboardSummary> getSummary() async {
    final data = await get('/api/manager/dashboard');
    return AdminDashboardSummary.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }
}
