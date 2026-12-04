import 'base_api.dart';

/// API обобщённых слотов расписания.
class TrainingSlotApi extends BaseApiService {
  TrainingSlotApi({super.client});

  Future<List<dynamic>> list() async {
    final data = await get('/api/training-slots');
    return data['slots'] as List<dynamic>;
  }

  Future<List<dynamic>> rooms() async {
    final data = await get('/api/training-slots/rooms');
    return data['rooms'] as List<dynamic>;
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    final data = await post('/api/training-slots', body: body);
    return (data['slot'] as Map).cast<String, dynamic>();
  }

  Future<List<dynamic>> createLessons(
    String slotId, {
    required List<String> dates,
    List<Map<String, dynamic>> participants = const [],
    int? durationMinutes,
  }) async {
    final data = await post(
      '/api/training-slots/$slotId/lessons',
      body: {
        'dates': dates,
        'participants': participants,
        'duration_minutes': durationMinutes,
      },
    );
    return data['lessons'] as List<dynamic>;
  }
}
