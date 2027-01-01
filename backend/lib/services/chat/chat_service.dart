import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:postgres/postgres.dart';
import 'package:fitman_common/modules/chat/chat_models.dart';
import '../../../config/database.dart'; // Assuming database connection for user checks or message storage
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';

class ChatService {
  ChatService(this._db);

  final Database _db;
  final _connections =
      <String, WebSocketChannel>{}; // Maps userId to WebSocketChannel
  /// Какой чат пользователь держит открытым сейчас (id чата).
  final _activeChatByUser = <String, String>{};

  // When a user connects, store their connection
  void handleConnection(String userId, WebSocketChannel channel) {
    appLog.info('[ChatService] User connected: $userId');
    _connections[userId] = channel;

    channel.stream.listen(
      (data) => _handleMessage(userId, data),
      onDone: () => removeConnection(userId),
      onError: (error) {
        appLog.error('[ChatService] Error for user $userId: $error');
        removeConnection(userId);
      },
    );
  }

  // When a user disconnects, remove their connection
  void removeConnection(String userId) {
    appLog.info('[ChatService] User disconnected: $userId');
    _connections.remove(userId);
    _activeChatByUser.remove(userId);
  }

  // Handle incoming messages from a user
  Future<void> _handleMessage(String senderId, dynamic data) async {
    try {
      final messageData = jsonDecode(data as String);

      // Клиент сообщает, какой чат открыт на экране: такой чат не шлёт
      // своему зрителю уведомления в колокольчик.
      if (messageData['type'] == 'active_chat') {
        final activeChatId = messageData['chat_id'] as String?;
        if (activeChatId == null || activeChatId.isEmpty) {
          _activeChatByUser.remove(senderId);
        } else {
          _activeChatByUser[senderId] = activeChatId;
        }
        return;
      }

      final chatId = messageData['chat_id'] as String?;
      final content = messageData['content'] as String?;
      final attachmentUrl = messageData['attachment_url'] as String?;
      final attachmentType = messageData['attachment_type'] as String?;

      if (chatId == null) return;
      if (content == null && attachmentUrl == null) return;

      // Чат с сотрудником, который уже не назначен клиенту, заблокирован.
      if (await isChatBlocked(chatId)) {
        appLog.info(
          '[ChatService] Чат $chatId заблокирован: сотрудник не назначен клиенту',
        );
        _connections[senderId]?.sink.add(
          jsonEncode({
            'type': 'error',
            'message': 'Чат заблокирован: сотрудник больше не назначен клиенту',
          }),
        );
        return;
      }

      // 1. Save the message to the database
      final savedMessage = await _saveMessageToDb(
        chatId: chatId,
        senderId: senderId,
        content: content,
        attachmentUrl: attachmentUrl,
        attachmentType: attachmentType,
      );

      // 2. Get all participants of the chat
      final participants = await _getChatParticipants(chatId);

      // 2.1. Уведомления в колокольчик участникам, кроме автора и тех,
      // у кого этот чат сейчас открыт на экране.
      try {
        await _notifyNewMessage(savedMessage, participants);
      } catch (e) {
        appLog.error('[ChatService] Не удалось создать уведомления: $e');
      }

      // 3. Broadcast the message to all online participants
      for (final participantId in participants) {
        final recipientSocket = _connections[participantId];
        if (recipientSocket != null) {
          // Manually construct the JSON to match Message.fromJson
          recipientSocket.sink.add(
            jsonEncode({
              'type': 'new_message',
              'id': savedMessage.id,
              'chat_id': savedMessage.chatId,
              'sender_id': savedMessage.senderId,
              'content': savedMessage.content,
              'attachment_url': savedMessage.attachmentUrl,
              'attachment_type': savedMessage.attachmentType,
              'created_at': savedMessage.createdAt.toIso8601String(),
              'first_name': savedMessage.firstName,
              'last_name': savedMessage.lastName,
            }),
          );
        }
      }
    } catch (e) {
      appLog.error('[ChatService] Error handling message: $e');
    }
  }

  /// Одно непрочитанное уведомление на чат для каждого получателя.
  Future<void> _notifyNewMessage(
    Message message,
    List<String> participants,
  ) async {
    final recipients = participants
        .where(
          (id) =>
              id != message.senderId && _activeChatByUser[id] != message.chatId,
        )
        .toList();
    if (recipients.isEmpty) return;

    final conn = await _db.connection;
    final sender = await _db.users.getUserById(message.senderId);
    final senderName = (sender?.fullName ?? '').trim().isNotEmpty
        ? sender!.fullName.trim()
        : [
            message.firstName ?? '',
            message.lastName ?? '',
          ].where((part) => part.trim().isNotEmpty).join(' ').trim();

    var title = senderName.isEmpty ? 'Новое сообщение' : senderName;
    final chatResult = await conn.execute(
      Sql.named('SELECT name, type FROM chats WHERE id = @chatId'),
      parameters: {'chatId': message.chatId},
    );
    if (chatResult.isNotEmpty) {
      final row = chatResult.first.toColumnMap();
      final type = row['type'];
      final name = row['name']?.toString().trim() ?? '';
      if (type is num && type == 1 && name.isNotEmpty) title = name;
    }

    final text = (message.content ?? '').trim();
    final body =
        '${senderName.isEmpty ? 'Новое сообщение' : senderName}: '
        '${text.isEmpty ? 'Вложение' : text}';

    final service = NotificationService(NotificationRepositoryImpl(_db));
    await conn.runTx((session) async {
      await service.notifyChatMessage(
        session,
        userIds: recipients,
        chatId: message.chatId,
        title: title,
        body: body,
        eventKey: 'chat_message:${message.id}',
        metadata: {
          'sender_name': senderName,
          'chat_fragment': body,
          'chat_message_id': message.id,
        },
      );
    });
  }

  Future<Message> _saveMessageToDb({
    required String chatId,
    required String senderId,
    String? content,
    String? attachmentUrl,
    String? attachmentType,
  }) async {
    final conn = await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO messages (chat_id, sender_id, content, attachment_url, attachment_type)
        VALUES (@chatId, @senderId, @content, @attachmentUrl, @attachmentType)
        RETURNING id, chat_id, sender_id, content, attachment_url, attachment_type, created_at
      '''),
      parameters: {
        'chatId': chatId,
        'senderId': senderId,
        'content': content,
        'attachmentUrl': attachmentUrl,
        'attachmentType': attachmentType,
      },
    );

    final savedRow = result.first.toColumnMap();
    final sender = await _db.users.getUserById(senderId);

    return Message(
      id: savedRow['id'],
      chatId: savedRow['chat_id'],
      senderId: savedRow['sender_id'],
      content: savedRow['content'],
      createdAt: savedRow['created_at'],
      attachmentUrl: savedRow['attachment_url'],
      attachmentType: savedRow['attachment_type'],
      firstName: sender?.firstName,
      lastName: sender?.lastName,
    );
  }

  Future<List<String>> _getChatParticipants(String chatId) async {
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named(
        'SELECT user_id FROM chat_participants WHERE chat_id = @chatId',
      ),
      parameters: {'chatId': chatId},
    );
    return results.map((row) => row[0] as String).toList();
  }

  /// Заблокирован ли личный чат клиента с прошлым сотрудником.
  ///
  /// Групповые чаты и чаты без клиента не блокируются. Личный чат клиента
  /// доступен, только пока второй участник назначен клиенту менеджером,
  /// тренером или инструктором.
  Future<bool> isChatBlocked(String chatId) async {
    final conn = await _db.connection;
    final chatResult = await conn.execute(
      Sql.named('SELECT type FROM chats WHERE id = @chatId'),
      parameters: {'chatId': chatId},
    );
    if (chatResult.isEmpty) return false;
    final type = chatResult.first[0];
    if (type is! num || type != 0) return false;

    final participantsResult = await conn.execute(
      Sql.named('''
        SELECT cp.user_id,
               EXISTS (
                 SELECT 1
                 FROM user_roles ur
                 JOIN roles r ON r.id = ur.role_id
                 WHERE ur.user_id = cp.user_id AND r.name = 'client'
               ) AS is_client
        FROM chat_participants cp
        WHERE cp.chat_id = @chatId
      '''),
      parameters: {'chatId': chatId},
    );
    final participants = participantsResult
        .map((row) => row.toColumnMap())
        .toList();
    if (participants.length != 2) return false;
    final clients = participants
        .where((row) => row['is_client'] == true)
        .toList();
    if (clients.length != 1) return false;

    final clientId = clients.first['user_id'];
    final staffId = participants.firstWhere(
      (row) => row['user_id'] != clientId,
    )['user_id'];

    final allowed = await conn.execute(
      Sql.named('''
        SELECT 1
        FROM client_profiles
        WHERE user_id = @clientId
          AND CAST(@staffId AS uuid) IN (manager_id, trainer_id, instructor_id)
        LIMIT 1
      '''),
      parameters: {'clientId': clientId, 'staffId': staffId},
    );
    return allowed.isEmpty;
  }

  // A static instance for singleton access
  static final ChatService _instance = ChatService(Database());
  static ChatService get instance => _instance;
}
