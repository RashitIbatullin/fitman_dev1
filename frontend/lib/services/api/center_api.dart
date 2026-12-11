import 'package:fitman_app/services/api/base_api.dart';

/// Публичный конфиг и настройки центра.
class CenterApiService extends BaseApiService {
  CenterApiService({super.client});

  Future<Map<String, dynamic>> getPublicConfig() async {
    return await get('/api/config');
  }

  Future<Map<String, dynamic>> getCenterSettings() async {
    return await get('/api/settings/center');
  }

  Future<Map<String, dynamic>> updateCenterSettings(
    String timezone, {
    required int bufferMinutes,
  }) async {
    return await put(
      '/api/settings/center',
      body: {
        'timezone': timezone,
        'buffer_minutes': bufferMinutes,
      },
    );
  }
}
