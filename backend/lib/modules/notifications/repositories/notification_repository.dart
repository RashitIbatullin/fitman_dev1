import 'package:fitman_backend/config/database.dart';
import 'package:postgres/postgres.dart';

/// Уведомления пользователя: чтение и отметка о прочтении.
abstract class NotificationRepository {
  Future<void> insertMany(
    Session session, {
    required Iterable<String> userIds,
    required String type,
    required String title,
    required String body,
    String? lessonId,
    DateTime? lessonStartAt,
    DateTime? oldStartAt,
    String? groupId,
    String? leadId,
  });

  Future<List<Map<String, dynamic>>> list(
    String userId, {
    bool unreadOnly = false,
    int limit = 50,
    Session? session,
  });

  Future<int> unreadCount(String userId, {Session? session});

  Future<bool> markRead(String id, String userId, {Session? session});

  Future<int> markAllRead(String userId, {Session? session});

  Future<int> markGroupAnnouncementsRead({
    required String userId,
    required String groupId,
    Session? session,
  });

  /// Создаёт одно непрочитанное уведомление о сообщении в чате или обновляет
  /// уже существующее непрочитанное уведомление этого чата.
  Future<void> upsertChatNotification(
    Session session, {
    required String userId,
    required String chatId,
    required String title,
    required String body,
  });

  Future<int> markChatRead({
    required String userId,
    required String chatId,
    Session? session,
  });
}

class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl(this._db);

  final Database _db;

  Map<String, dynamic> _toJson(Map<String, dynamic> row) {
    final result = Map<String, dynamic>.from(row);
    result['id'] = result['id'].toString();
    for (final field in ['lesson_id', 'lead_id', 'chat_id']) {
      if (result[field] != null) result[field] = result[field].toString();
    }
    for (final field in [
      'lesson_start_at',
      'old_start_at',
      'read_at',
      'created_at',
    ]) {
      final value = result[field];
      if (value is DateTime) {
        result[field] = value.toUtc().toIso8601String();
      }
    }
    return result;
  }

  @override
  Future<void> insertMany(
    Session session, {
    required Iterable<String> userIds,
    required String type,
    required String title,
    required String body,
    String? lessonId,
    DateTime? lessonStartAt,
    DateTime? oldStartAt,
    String? groupId,
    String? leadId,
  }) async {
    for (final userId in userIds) {
      await session.execute(
        Sql.named('''
          INSERT INTO notifications (
            user_id, type, title, body, lesson_id, lesson_start_at,
            old_start_at, group_id, lead_id
          ) VALUES (
            CAST(@userId AS uuid), @type, @title, @body,
            CAST(@lessonId AS uuid), CAST(@lessonStartAt AS timestamptz),
            CAST(@oldStartAt AS timestamptz), CAST(@groupId AS uuid),
            CAST(@leadId AS uuid)
          )
        '''),
        parameters: {
          'userId': userId,
          'type': type,
          'title': title,
          'body': body,
          'lessonId': lessonId,
          'lessonStartAt': lessonStartAt,
          'oldStartAt': oldStartAt,
          'groupId': groupId,
          'leadId': leadId,
        },
      );
    }
  }

  @override
  Future<List<Map<String, dynamic>>> list(
    String userId, {
    bool unreadOnly = false,
    int limit = 50,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT id, type, title, body, lesson_id, lesson_start_at,
               old_start_at, lead_id, chat_id, read_at, created_at
        FROM notifications
        WHERE user_id = CAST(@userId AS uuid)
          ${unreadOnly ? 'AND read_at IS NULL' : ''}
          AND (
            type <> 'lesson_reminder'
            OR lesson_start_at IS NULL
            OR lesson_start_at > NOW()
          )
        ORDER BY created_at DESC
        LIMIT @limit
      '''),
      parameters: {'userId': userId, 'limit': limit},
    );
    return result.map((row) => _toJson(row.toColumnMap())).toList();
  }

  @override
  Future<int> unreadCount(String userId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT COUNT(*) FROM notifications
        WHERE user_id = CAST(@userId AS uuid) AND read_at IS NULL
          AND (
            type <> 'lesson_reminder'
            OR lesson_start_at IS NULL
            OR lesson_start_at > NOW()
          )
      '''),
      parameters: {'userId': userId},
    );
    return (result.first.first as num).toInt();
  }

  @override
  Future<bool> markRead(String id, String userId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        UPDATE notifications
           SET read_at = NOW()
         WHERE id = CAST(@id AS uuid)
           AND user_id = CAST(@userId AS uuid)
           AND read_at IS NULL
        RETURNING id
      '''),
      parameters: {'id': id, 'userId': userId},
    );
    return result.isNotEmpty;
  }

  @override
  Future<int> markAllRead(String userId, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        UPDATE notifications
           SET read_at = NOW()
         WHERE user_id = CAST(@userId AS uuid)
           AND read_at IS NULL
        RETURNING id
      '''),
      parameters: {'userId': userId},
    );
    return result.length;
  }

  @override
  Future<int> markGroupAnnouncementsRead({
    required String userId,
    required String groupId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        UPDATE notifications
           SET read_at = NOW()
         WHERE user_id = CAST(@userId AS uuid)
           AND group_id = CAST(@groupId AS uuid)
           AND type = 'group_announcement'
           AND read_at IS NULL
         RETURNING id
      '''),
      parameters: {'userId': userId, 'groupId': groupId},
    );
    return result.length;
  }

  @override
  Future<void> upsertChatNotification(
    Session session, {
    required String userId,
    required String chatId,
    required String title,
    required String body,
  }) async {
    final updated = await session.execute(
      Sql.named('''
        UPDATE notifications
           SET title = @title, body = @body, created_at = NOW()
         WHERE user_id = CAST(@userId AS uuid)
           AND chat_id = CAST(@chatId AS uuid)
           AND type = 'chat_message'
           AND read_at IS NULL
        RETURNING id
      '''),
      parameters: {
        'userId': userId,
        'chatId': chatId,
        'title': title,
        'body': body,
      },
    );
    if (updated.isNotEmpty) return;

    await session.execute(
      Sql.named('''
        INSERT INTO notifications (user_id, type, title, body, chat_id)
        VALUES (
          CAST(@userId AS uuid), 'chat_message', @title, @body,
          CAST(@chatId AS uuid)
        )
      '''),
      parameters: {
        'userId': userId,
        'chatId': chatId,
        'title': title,
        'body': body,
      },
    );
  }

  @override
  Future<int> markChatRead({
    required String userId,
    required String chatId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        UPDATE notifications
           SET read_at = NOW()
         WHERE user_id = CAST(@userId AS uuid)
           AND chat_id = CAST(@chatId AS uuid)
           AND read_at IS NULL
        RETURNING id
      '''),
      parameters: {'userId': userId, 'chatId': chatId},
    );
    return result.length;
  }
}
