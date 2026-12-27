import 'package:http/http.dart' as http;

import 'package:fitman_common/fitman_common.dart';
import 'base_api.dart';

/// Service class for client-specific APIs.
class ClientApiService extends BaseApiService {
  ClientApiService({super.client});

  Future<Map<String, dynamic>> getClientDashboardData(String userId) async {
    return await get('/api/dashboard/client/$userId');
  }

  Future<User?> getInstructorForClient() async {
    final data = await getAllow404('/api/client/instructor');
    if (data == null) return null;
    return User.fromJson(data['instructor']);
  }

  Future<User?> getManagerForClient() async {
    final data = await getAllow404('/api/client/manager');
    if (data == null) return null;
    return User.fromJson(data['manager']);
  }

  Future<User?> getTrainerForClient() async {
    final data = await getAllow404('/api/client/trainer');
    if (data == null) return null;
    return User.fromJson(data['trainer']);
  }

  Future<List<AnthropometryMeasurement>> getAnthropometryMeasurements({
    bool? includeArchived,
  }) async {
    var endpoint = '/api/client/anthropometry';
    if (includeArchived != null) {
      endpoint += '?includeArchived=$includeArchived';
    }
    final data = await get(endpoint) as List;
    return data.map((item) => AnthropometryMeasurement.fromJson(item)).toList();
  }

  Future<AnthropometryMeasurement> saveAnthropometryMeasurement(
    AnthropometryMeasurement measurement,
  ) async {
    final data = await post(
      '/api/client/anthropometry',
      body: measurement.toJson(),
    );
    return AnthropometryMeasurement.fromJson(data);
  }

  Future<AnthropometryFixed?> getFixedAnthropometry() async {
    final data = await getAllow404('/api/client/anthropometry/fixed');
    if (data == null) return null;
    return AnthropometryFixed.fromJson(data);
  }

  Future<AnthropometryFixed> saveFixedAnthropometry(
    AnthropometryFixed fixedData,
  ) async {
    final data = await post(
      '/api/client/anthropometry/fixed',
      body: fixedData.toJson(),
    );
    return AnthropometryFixed.fromJson(data);
  }

  Future<Map<String, dynamic>> getSomatotypeProfile() async {
    final data = await get('/api/client/anthropometry/somatotype');
    return data;
  }

  Future<WhtrProfiles> getWhtrProfiles() async {
    final data = await get('/api/client/anthropometry/whtr-profiles');
    return WhtrProfiles.fromJson(data);
  }

  Future<Map<String, dynamic>> uploadAnthropometryPhoto({
    required List<int> photoBytes,
    required String fileName,
  }) async {
    final file = http.MultipartFile.fromBytes(
      'photo',
      photoBytes,
      filename: fileName,
    );
    return await multipartPost(
      '/api/client/anthropometry/photo',
      fields: {},
      file: file,
    );
  }

  Future<User> updateClientProfile(Map<String, dynamic> profileData) async {
    final data = await put('/api/client/profile', body: profileData);
    return User.fromJson(data);
  }

  Future<List<dynamic>> getCalorieTrackingData({String? clientId}) async {
    final endpoint = clientId == null
        ? '/api/client/calorie-tracking'
        : '/api/client/calorie-tracking?clientId=$clientId';
    return await get(endpoint);
  }

  Future<void> addCalorieTrackingEntry({
    required DateTime date,
    required String training,
    required int consumed,
    required int burned,
    String? lessonId,
    String? clientId,
  }) async {
    await post(
      '/api/client/calorie-tracking',
      body: {
        'date': date.toUtc().toIso8601String(),
        'training': training,
        'consumed': consumed,
        'burned': burned,
        'lessonId': ?lessonId,
        'clientId': ?clientId,
      },
    );
  }

  /// Изменяет запись учёта калорий. Доступно сотрудникам с правом изменения.
  Future<void> updateCalorieTrackingEntry({
    required String id,
    required DateTime date,
    required String training,
    required int consumed,
    required int burned,
    String? lessonId,
  }) async {
    await put(
      '/api/client/calorie-tracking/$id',
      body: {
        'date': date.toUtc().toIso8601String(),
        'training': training,
        'consumed': consumed,
        'burned': burned,
        'lessonId': ?lessonId,
      },
    );
  }

  /// Удаляет запись учёта калорий в архив. Примечание обязательно.
  Future<void> deleteCalorieTrackingEntry({
    required String id,
    required String reason,
  }) async {
    await delete('/api/client/calorie-tracking/$id', body: {'reason': reason});
  }

  /// Предпочтения по времени.
  ///
  /// Без [clientId] возвращаются свои предпочтения (просмотр для клиента),
  /// с [clientId] — предпочтения выбранного клиента (просмотр для сотрудника).
  Future<Map<String, dynamic>> getClientPreferences({String? clientId}) async {
    final endpoint = clientId == null
        ? '/api/client/preferences'
        : '/api/clients/$clientId/preferences';
    return await get(endpoint);
  }

  /// Полная замена предпочтений клиента. Доступно администратору и менеджеру.
  Future<Map<String, dynamic>> saveClientPreferences(
    String clientId,
    Map<String, dynamic> preferences,
  ) async {
    return await put('/api/clients/$clientId/preferences', body: preferences);
  }

  Future<Map<String, dynamic>> getProgressData() async {
    return await get('/api/client/progress');
  }

  Future<WhtrProfile> getWhtrForMeasurement(String measurementId) async {
    final data = await get(
      '/api/client/anthropometry/measurements/$measurementId/whtr',
    );
    return WhtrProfile.fromJson(data);
  }

  Future<List<VisualizationDataPoint>> getVisualizationData(
    List<String> measurementIds,
  ) async {
    final response = await post(
      '/api/measurements/visualize',
      body: {'measurement_ids': measurementIds},
    );
    final data = response['data'] as List;
    return data.map((item) => VisualizationDataPoint.fromJson(item)).toList();
  }
}
