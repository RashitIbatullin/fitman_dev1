import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// Публичные данные страницы входа: загрузка центра и расписание.
class PublicInfoApiService extends BaseApiService {
  PublicInfoApiService({super.client});

  Future<CenterLoad> getCenterLoad() async {
    final data = await get('/api/public/center-load');
    return CenterLoad.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<PublicTodaySchedule> getTodaySchedule() async {
    final data = await get('/api/public/schedule/today');
    return PublicTodaySchedule.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
