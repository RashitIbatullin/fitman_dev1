import 'base_api.dart';

/// API разовых закрытий помещений.
class RoomClosureApi extends BaseApiService {
  RoomClosureApi({super.client});

  Future<List<dynamic>> list() async {
    final data = await get('/api/room-closures');
    return data['closures'] as List<dynamic>;
  }

  Future<List<dynamic>> preview({
    required String roomId,
    required String startAt,
    String? endsAt,
  }) async {
    final data = await get(
      '/api/room-closures/preview',
      queryParams: {
        'room_id': roomId,
        'start_at': startAt,
        'end_at': ?endsAt,
      },
    );
    return data['lessons'] as List<dynamic>;
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    final data = await post('/api/room-closures', body: body);
    return {
      'closure': (data['closure'] as Map).cast<String, dynamic>(),
      'cancelled_lessons':
          data['cancelled_lessons'] as List<dynamic>? ?? const [],
    };
  }

  Future<Map<String, dynamic>> cancel(
    String id, {
    required String reason,
  }) async {
    final data = await post(
      '/api/room-closures/$id/cancel',
      body: {'reason': reason},
    );
    return (data['closure'] as Map).cast<String, dynamic>();
  }
}
