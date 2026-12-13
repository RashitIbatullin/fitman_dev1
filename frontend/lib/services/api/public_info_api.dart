import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// Публичные данные страницы входа: загрузка центра и расписание.
class PublicInfoApiService extends BaseApiService {
  PublicInfoApiService({super.client});

  Future<CenterLoad> getCenterLoad() async {
    final data = await get('/api/public/center-load');
    return CenterLoad.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<PublicSchedule> getSchedule(DateTime date) async {
    final data = await get(
      '/api/public/schedule',
      queryParams: {'date': _dateKey(date)},
    );
    return PublicSchedule.fromJson(Map<String, dynamic>.from(data as Map));
  }

  String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
