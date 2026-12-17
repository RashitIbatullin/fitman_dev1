import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// HTTP-клиент сводки главного экрана тренера.
class TrainerDashboardApi extends BaseApiService {
  TrainerDashboardApi({super.client});

  Future<AdminDashboardSummary> getSummary({required String trainerId}) async {
    final data = await get(
      '/api/trainer/dashboard',
      queryParams: {'trainer_id': trainerId},
    );
    return AdminDashboardSummary.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }
}
