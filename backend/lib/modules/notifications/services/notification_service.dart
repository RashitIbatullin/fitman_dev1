import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_backend/modules/notifications/services/notification_delivery_service.dart';
import 'package:fitman_common/modules/notifications/app_notification.model.dart';
import 'package:postgres/postgres.dart';

/// Уведомления в приложении и рассылка по событию занятия.
class NotificationService {
  NotificationService(
    this._repository, {
    NotificationDeliveryService? deliveryService,
  }) : _deliveryService = deliveryService ?? NotificationDeliveryService();

  final NotificationRepository _repository;
  final NotificationDeliveryService _deliveryService;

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
    String? eventKey,
    String? lessonId,
    DateTime? lessonStartAt,
    Map<String, dynamic> metadata = const {},
    bool marketing = false,
    Set<String>? externalChannels,
    String? campaignId,
  }) async {
    final recipients = <String>{for (final id in userIds) id}
      ..removeWhere((id) => id.isEmpty)
      ..remove(excludeUserId);
    if (recipients.isEmpty) return;

    final allowed = await _deliveryService.filterInAppRecipients(
      session,
      userIds: recipients,
      eventType: type.code,
    );
    if (allowed.isNotEmpty) {
      await _repository.insertMany(
        session,
        userIds: allowed,
        type: type.code,
        title: title,
        body: body,
        groupId: groupId,
        leadId: leadId,
        lessonId: lessonId,
        lessonStartAt: lessonStartAt,
      );
    }
    if (externalChannels != null && externalChannels.isEmpty) return;
    await _deliveryService.enqueueForRecipients(
      session,
      userIds: recipients,
      eventType: type.code,
      title: title,
      body: body,
      eventKey: eventKey,
      marketing: marketing,
      channels: externalChannels,
      campaignId: campaignId,
      metadata: {
        ...metadata,
        if (lessonId != null) 'lesson_id': lessonId,
        if (lessonStartAt != null)
          'training_time': lessonStartAt.toUtc().toIso8601String(),
        if (groupId != null) 'group_id': groupId,
        if (leadId != null) 'lead_id': leadId,
      },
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
    String? eventKey,
    Map<String, dynamic> metadata = const {},
  }) async {
    final recipients = <String>{for (final id in userIds) id}
      ..removeWhere((id) => id.isEmpty)
      ..remove(excludeUserId);
    if (recipients.isEmpty) return;
    final allowed = await _deliveryService.filterInAppRecipients(
      session,
      userIds: recipients,
      eventType: NotificationType.chatMessage.code,
    );
    for (final userId in allowed) {
      await _repository.upsertChatNotification(
        session,
        userId: userId,
        chatId: chatId,
        title: title,
        body: body,
      );
    }
    await _deliveryService.enqueueForRecipients(
      session,
      userIds: recipients,
      eventType: NotificationType.chatMessage.code,
      title: title,
      body: body,
      eventKey: eventKey,
      metadata: {
        ...metadata,
        'chat_id': chatId,
        'deep_link': 'fitman://chats/$chatId',
      },
    );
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

    final allowed = await _deliveryService.filterInAppRecipients(
      session,
      userIds: recipients,
      eventType: type.code,
    );
    if (allowed.isNotEmpty) {
      await _repository.insertMany(
        session,
        userIds: allowed,
        type: type.code,
        title: title,
        body: body,
        lessonId: lesson['id']?.toString(),
        lessonStartAt: lesson['start_plan_at'] as DateTime?,
        oldStartAt: oldStartAt,
      );
    }
    final lessonId = lesson['id']?.toString();
    await _deliveryService.enqueueForRecipients(
      session,
      userIds: recipients,
      eventType: type.code,
      title: title,
      body: body,
      metadata: {
        if (lessonId != null) 'lesson_id': lessonId,
        'lesson_title':
            lesson['title']?.toString() ??
            lesson['name']?.toString() ??
            'Тренировка',
        if (lesson['start_plan_at'] is DateTime)
          'training_time': (lesson['start_plan_at'] as DateTime)
              .toUtc()
              .toIso8601String(),
        if (oldStartAt != null)
          'old_training_time': oldStartAt.toUtc().toIso8601String(),
        if (lessonId != null) 'deep_link': 'fitman://lessons/$lessonId',
      },
    );
  }
}
