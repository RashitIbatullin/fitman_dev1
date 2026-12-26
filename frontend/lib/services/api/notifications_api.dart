import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// Личные уведомления пользователя.
class NotificationsApi extends BaseApiService {
  NotificationsApi({super.client});

  Future<List<AppNotification>> getAll({
    bool unreadOnly = false,
    int limit = 50,
  }) async {
    final data = await get(
      '/api/notifications',
      queryParams: {
        if (unreadOnly) 'unread': 'true',
        'limit': '$limit',
      },
    );
    return (data as List)
        .map(
          (json) => AppNotification.fromJson(
            (json as Map).cast<String, dynamic>(),
          ),
        )
        .toList();
  }

  Future<int> unreadCount() async {
    final data = await get('/api/notifications/unread-count');
    return (data['count'] as num?)?.toInt() ?? 0;
  }

  Future<void> markRead(String id) async {
    await post('/api/notifications/$id/read', body: const {});
  }

  Future<int> markAllRead() async {
    final data = await post(
      '/api/notifications/read-all',
      body: const {},
    );
    return (data['updated'] as num?)?.toInt() ?? 0;
  }

  /// Помечает прочитанными уведомления о сообщениях в чате [chatId].
  Future<int> markChatRead(String chatId) async {
    final data = await post(
      '/api/notifications/chat/$chatId/read',
      body: const {},
    );
    return (data['updated'] as num?)?.toInt() ?? 0;
  }
}
