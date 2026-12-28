import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// API отчётности: месячные снимки и отчёт «Загрузка тренеров».
class ReportsApiService extends BaseApiService {
  ReportsApiService({super.client});

  Future<TrainerLoadReport> getTrainerLoad({
    required String month,
    String? trainerId,
  }) async {
    final data = await get(
      '/api/reports/trainer-load',
      queryParams: {
        'month': month,
        if (trainerId != null && trainerId.isNotEmpty) 'trainer_id': trainerId,
      },
    );
    return TrainerLoadReport.fromJson(data as Map<String, dynamic>);
  }

  Future<TrainerLoadReport> rebuildTrainerLoad({required String month}) async {
    final data = await post(
      '/api/reports/trainer-load',
      body: {'month': month},
    );
    return TrainerLoadReport.fromJson(data as Map<String, dynamic>);
  }
}
