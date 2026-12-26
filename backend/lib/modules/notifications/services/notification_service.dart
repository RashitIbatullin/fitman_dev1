import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_common/modules/notifications/app_notification.model.dart';
import 'package:postgres/postgres.dart';

/// Уведомления в приложении и рассылка по событию занятия.
class NotificationService {
  const NotificationService(this._repository);

  final NotificationRepository _repository;

  Future<List<AppNotification>> list(
    String userId, {
    bool unreadOnly = false,
    int limit = 50,
  }) async {
    final rows = await _repository.list(
      userId,
      unreadOnly: unreadOnly,
      limit: limit,
    );
    return [for (final row in rows) AppNotification.fromJson(row)];
  }

  Future<int> unreadCount(String userId) {
    return _repository.unreadCount(userId);
  }

  Future<bool> markRead(String id, String userId) {
    return _repository.markRead(id, userId);
  }

  Future<int> markAllRead(String userId) {
    return _repository.markAllRead(userId);
  }

  Future<int> markGroupAnnouncementsRead(String userId, String groupId) {
    return _repository.markGroupAnnouncementsRead(
      userId: userId,
      groupId: groupId,
    );
  }

  /// Прочитаны все уведомления о сообщениях в чате [chatId].
  Future<int> markChatRead(String userId, String chatId) {
    return _repository.markChatRead(userId: userId, chatId: chatId);
  }

  /// Уведомляет произвольный набор пользователей внутри транзакции.
  ///
  /// Нужен для событий без занятия: объявления группы, организационные
  /// сообщения. Автор действия исключается из получателей.
  Future<void> notifyUsers(
    Session session, {
    required Iterable<String> userIds,
    required NotificationType type,
    required String title,
    required String body,
    String? excludeUserId,
    String? groupId,
    String? leadId,
  }) async {
    final recipients = <String>{for (final id in userIds) id}
      ..removeWhere((id) => id.isEmpty)
      ..remove(excludeUserId);
    if (recipients.isEmpty) return;

    await _repository.insertMany(
      session,
      userIds: recipients,
      type: type.code,
      title: title,
      body: body,
      groupId: groupId,
      leadId: leadId,
    );
  }

  /// Уведомляет получателей о новом сообщении чата.
  ///
  /// На одного пользователя и чат держится одно непрочитанное уведомление:
  /// следующее сообщение обновляет его, а не создаёт новую запись.
  Future<void> notifyChatMessage(
    Session session, {
    required Iterable<String> userIds,
    required String chatId,
    required String title,
    required String body,
    String? excludeUserId,
  }) async {
    final recipients = <String>{for (final id in userIds) id}
      ..removeWhere((id) => id.isEmpty)
      ..remove(excludeUserId);
    for (final userId in recipients) {
      await _repository.upsertChatNotification(
        session,
        userId: userId,
        chatId: chatId,
        title: title,
        body: body,
      );
    }
  }

  /// Уведомляет участников, тренера и инструктора занятия.
  ///
  /// Вызывается внутри транзакции отмены/переноса: уведомление и изменение
  /// занятия коммитятся или откатываются вместе.
  Future<void> notifyLesson(
    Session session, {
    required Map<String, dynamic> lesson,
    required List<Map<String, dynamic>> participants,
    required NotificationType type,
    required String title,
    required String body,
    String? excludeUserId,
    Iterable<String> extraUserIds = const [],
    DateTime? oldStartAt,
  }) async {
    final recipients =
        <String>{
            for (final participant in participants)
              if (participant['client_id'] != null)
                participant['client_id'].toString(),
            if (lesson['trainer_id'] != null) lesson['trainer_id'].toString(),
            if (lesson['instructor_id'] != null)
              lesson['instructor_id'].toString(),
            if (lesson['client_id'] != null) lesson['client_id'].toString(),
            ...extraUserIds,
          }
          ..removeWhere((id) => id.isEmpty)
          ..remove(excludeUserId);
    if (recipients.isEmpty) return;

    await _repository.insertMany(
      session,
      userIds: recipients,
      type: type.code,
      title: title,
      body: body,
      lessonId: lesson['id']?.toString(),
      lessonStartAt: lesson['start_plan_at'] as DateTime?,
      oldStartAt: oldStartAt,
    );
  }
}
