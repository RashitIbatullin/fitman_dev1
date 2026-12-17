import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// HTTP-клиент сводки главного экрана администратора.
class AdminDashboardApi extends BaseApiService {
  AdminDashboardApi({super.client});

  Future<AdminDashboardSummary> getSummary() async {
    final data = await get('/api/admin/dashboard');
    return AdminDashboardSummary.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }
}
