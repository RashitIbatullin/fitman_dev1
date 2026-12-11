import 'base_api.dart';

/// API разовых закрытий центра.
class CenterClosureApi extends BaseApiService {
  CenterClosureApi({super.client});

  Future<List<dynamic>> list() async {
    final data = await get('/api/center-closures');
    return data['closures'] as List<dynamic>;
  }

  Future<List<dynamic>> preview({
    required String startAt,
    String? endsAt,
  }) async {
    final data = await get(
      '/api/center-closures/preview',
      queryParams: {
        'start_at': startAt,
        'end_at': ?endsAt,
      },
    );
    return data['lessons'] as List<dynamic>;
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    final data = await post('/api/center-closures', body: body);
    return {
      'closure': (data['closure'] as Map).cast<String, dynamic>(),
      'cancelled_lessons': data['cancelled_lessons'] as List<dynamic>? ?? const [],
    };
  }

  Future<Map<String, dynamic>> cancel(
    String id, {
    required String reason,
  }) async {
    final data = await post(
      '/api/center-closures/$id/cancel',
      body: {'reason': reason},
    );
    return (data['closure'] as Map).cast<String, dynamic>();
  }

  /// Отменённые закрытием занятия и возможность их восстановления.
  Future<List<dynamic>> restorePreview(String id) async {
    final data = await get('/api/center-closures/$id/restore-preview');
    return data['lessons'] as List<dynamic>? ?? const [];
  }

  /// Восстанавливает занятия после снятия закрытия.
  Future<Map<String, dynamic>> restore(
    String id, {
    List<String>? lessonIds,
    String? comment,
  }) async {
    final data = await post(
      '/api/center-closures/$id/restore-lessons',
      body: {
        if (lessonIds != null && lessonIds.isNotEmpty) 'lesson_ids': lessonIds,
        if (comment != null && comment.trim().isNotEmpty)
          'comment': comment.trim(),
      },
    );
    return {
      'closure': (data['closure'] as Map).cast<String, dynamic>(),
      'restored': data['restored'] as List<dynamic>? ?? const [],
      'skipped': data['skipped'] as List<dynamic>? ?? const [],
    };
  }
}
