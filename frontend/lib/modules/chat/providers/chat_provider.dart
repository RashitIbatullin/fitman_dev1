import 'dart:async';
import 'dart:convert';
import 'package:fitman_common/modules/chat/chat_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../services/api_service.dart';
import '../../../services/api/chat_api.dart';
import '../../offline/data/offline_database.dart';
import '../../offline/providers/offline_sync_provider.dart';
import '../../offline/services/offline_repository.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../users/providers/auth_provider.dart'; // Adjusted relative path

@immutable
class ChatState {
  final List<Chat> chats;
  final Map<String, List<Message>> messages;
  final Map<String, MessagePaginationMetadata> messagesMetadata;
  final String? activeChatId;
  final bool isLoading;
  final bool isFetchingMore; // New field for loading more messages
  final String? error;
  final WebSocketChannel? webSocketChannel;

  const ChatState({
    this.chats = const [],
    this.messages = const {},
    this.messagesMetadata = const {},
    this.activeChatId,
    this.isLoading = false,
    this.isFetchingMore = false,
    this.error,
    this.webSocketChannel,
  });

  ChatState copyWith({
    List<Chat>? chats,
    Map<String, List<Message>>? messages,
    Map<String, MessagePaginationMetadata>? messagesMetadata, // Fixed type
    String? activeChatId,
    bool? isLoading,
    bool? isFetchingMore,
    String? error,
    WebSocketChannel? webSocketChannel,
    bool clearActiveChatId = false,
    bool clearWebSocketChannel = false, // Added for explicit clearing
  }) {
    return ChatState(
      chats: chats ?? this.chats,
      messages: messages ?? this.messages,
      messagesMetadata: messagesMetadata ?? this.messagesMetadata,
      activeChatId: clearActiveChatId ? null : activeChatId ?? this.activeChatId,
      isLoading: isLoading ?? this.isLoading,
      isFetchingMore: isFetchingMore ?? this.isFetchingMore,
      error: error ?? this.error,
      webSocketChannel: clearWebSocketChannel ? null : webSocketChannel ?? this.webSocketChannel,
    );
  }
}

@immutable
class MessagePaginationMetadata {
  final int offset;
  final int limit;
  final bool hasMore;

  const MessagePaginationMetadata({
    this.offset = 0,
    this.limit = 50,
    this.hasMore = true,
  });

  MessagePaginationMetadata copyWith({
    int? offset,
    int? limit,
    bool? hasMore,
  }) {
    return MessagePaginationMetadata(
      offset: offset ?? this.offset,
      limit: limit ?? this.limit,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

/// Сводка по чатам для плитки «Чаты» на дашборде сотрудника.
final chatStatsProvider = FutureProvider.autoDispose<ChatStats>((ref) {
  return ApiService.getChatStats();
});

class ChatNotifier extends Notifier<ChatState> {
  /// Канал храним отдельно от состояния: читать [state] в `onDispose` нельзя —
  /// это заново запускает `build` и добавляет `onDispose` в перебираемый
  /// список Riverpod, из-за чего возникает `ConcurrentModificationError`.
  WebSocketChannel? _channel;
  /// Провайдер освобождён: обработчики закрытого канала не должны менять state.
  bool _disposed = false;

  @override
  ChatState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      final channel = _channel;
      _channel = null;
      // sync-канал может сразу вызвать onDone; _disposed не даёт ему
      // обратиться к state во время обхода onDispose-слушателей Riverpod.
      channel?.sink.close();
    });
    return const ChatState();
  }

  Future<void> connect() async {
    if (_channel != null && _channel!.closeCode == null) return;

    final token = ApiService.currentToken; // Changed to ApiService.currentToken
    if (token == null) {
      state = state.copyWith(error: 'Not authenticated', isLoading: false); // Added isLoading
      return;
    }
    
    final wsUrl = Uri.parse('${ApiService.baseUrl.replaceFirst('http', 'ws')}/api/chat/ws?token=$token');
    
    try {
      final channel = WebSocketChannel.connect(wsUrl);
      _channel = channel;
      state = state.copyWith(webSocketChannel: channel, isLoading: false, error: null); // Added isLoading, error
      
      channel.stream.listen(
        (data) {
          if (_disposed || !identical(_channel, channel)) return;
          final decodedData = jsonDecode(data);
          final type = decodedData['type'] as String?;

          switch (type) {
            case 'new_message':
              _addMessage(Message.fromJson(decodedData));
              break;
            case 'status_update':
              // TODO: Handle status updates on frontend
              print('Received status update: $decodedData');
              break;
            default:
              print('Received unknown message type: $decodedData');
          }
        },
        onError: (error) {
          if (_disposed || !identical(_channel, channel)) return;
          _channel = null;
          state = state.copyWith(error: error.toString(), clearWebSocketChannel: true, isLoading: false); // clearWebSocketChannel
        },
        onDone: () {
          if (_disposed || !identical(_channel, channel)) return;
          _channel = null;
          state = state.copyWith(clearWebSocketChannel: true, isLoading: false); // clearWebSocketChannel
        },
      );
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false); // Added isLoading
    }
  }

  void disconnect() {
    final channel = _channel;
    _channel = null;
    channel?.sink.close();
    state = state.copyWith(clearWebSocketChannel: true); // Using clearWebSocketChannel
  }

  Future<void> fetchChats({String? userId}) async {
    try {
      state = state.copyWith(isLoading: true);
      final chats = await ApiService.getChats(userId: userId);
      state = state.copyWith(chats: chats, isLoading: false, error: null);
      ref.invalidate(chatStatsProvider);
    } catch (e) {
      try {
        final userId =
            ref.read(authProvider).value?.user?.id;
        if (userId != null) {
          final entry = await OfflineDatabase.instance.loadDataset(
            userId,
            'chats',
          );
          final cached = [
            for (final item in entry.payload)
              Chat.fromJson({
                ...item,
                'type': (item['type'] as num?)?.toInt() ?? 0,
                'updated_at':
                    item['updated_at']?.toString() ??
                    DateTime.now().toUtc().toIso8601String(),
              }),
          ];
          if (cached.isNotEmpty) {
            state = state.copyWith(
              chats: cached,
              isLoading: false,
              error: e.toString(),
            );
            return;
          }
        }
      } catch (_) {
        // Ниже покажем исходную сетевую ошибку.
      }
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  Future<void> setActiveChat(String chatId) async {
    if (state.activeChatId == chatId && state.messages.containsKey(chatId)) {
      // If already active and messages loaded, no need to refetch
      _sendActiveChat(chatId);
      _markChatNotificationsRead(chatId);
      return;
    }
    
    state = state.copyWith(activeChatId: chatId, isLoading: true, error: null);
    _sendActiveChat(chatId);
    _markChatNotificationsRead(chatId);
    try {
      // Reset pagination metadata for the new active chat
      final newMetadata = Map<String, MessagePaginationMetadata>.from(state.messagesMetadata);
      newMetadata[chatId] = const MessagePaginationMetadata();

      final messages = await ApiService.getMessages(chatId, limit: newMetadata[chatId]!.limit, offset: 0);
      
      final currentMessages = Map<String, List<Message>>.from(state.messages);
      currentMessages[chatId] = messages;

      newMetadata[chatId] = newMetadata[chatId]!.copyWith(
        offset: messages.length,
        hasMore: messages.length == newMetadata[chatId]!.limit,
      );

      state = state.copyWith(messages: currentMessages, messagesMetadata: newMetadata, isLoading: false, error: null);
    } catch (e) {
      var restored = false;
      try {
        final userId = ref.read(authProvider).value?.user?.id;
        if (userId != null) {
          final entry = await OfflineDatabase.instance.loadDataset(
            userId,
            'messages',
          );
          final cached = [
            for (final item in entry.payload)
              if (item['chat_id']?.toString() == chatId)
                Message.fromJson({
                  ...item,
                  'first_name':
                      item['first_name'] ?? item['sender_name'],
                  'created_at':
                      item['created_at']?.toString() ??
                      DateTime.now().toUtc().toIso8601String(),
                }),
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          if (cached.isNotEmpty) {
            restored = true;
            state = state.copyWith(
              messages: {
                ...state.messages,
                chatId: cached,
              },
              isLoading: false,
              error: e.toString(),
            );
          }
        }
      } catch (_) {
        // Оставляем исходную ошибку загрузки.
      }
      if (!restored) {
        state = state.copyWith(error: e.toString(), isLoading: false);
      }
    }
  }

  /// Сообщает серверу, какой чат открыт, чтобы не слать уведомления о нём.
  void _sendActiveChat(String? chatId) {
    final channel = _channel;
    if (channel == null) return;
    try {
      channel.sink.add(
        jsonEncode({'type': 'active_chat', 'chat_id': chatId}),
      );
    } catch (_) {
      // Канал мог закрыться — тогда уведомления просто придут в колокольчик.
    }
  }

  /// Экран чата закрыт: снова разрешаем уведомления по этому чату.
  void clearActiveChat() {
    _sendActiveChat(null);
  }

  /// Открыли чат — уведомления о нём в колокольчике считаем прочитанными.
  Future<void> _markChatNotificationsRead(String chatId) async {
    try {
      await ApiService.markChatNotificationsRead(chatId);
      ref.invalidate(unreadNotificationsCountProvider);
      ref.invalidate(notificationsProvider);
      ref.invalidate(chatStatsProvider);
    } catch (_) {
      // Уведомления прочитаются при следующем открытии чата.
    }
  }

  Future<void> fetchMoreMessages() async {
    if (state.activeChatId == null || state.isFetchingMore) return;

    final chatId = state.activeChatId!;
    final metadata = state.messagesMetadata[chatId] ?? const MessagePaginationMetadata();

    if (!metadata.hasMore) return;

    state = state.copyWith(isFetchingMore: true);

    try {
      final newMessages = await ApiService.getMessages(
        chatId,
        limit: metadata.limit,
        offset: metadata.offset,
      );

      final currentMessages = Map<String, List<Message>>.from(state.messages);
      final chatMessages = List<Message>.from(currentMessages[chatId] ?? []);
      chatMessages.addAll(newMessages); // Add new messages to the end (bottom of scroll)
      currentMessages[chatId] = chatMessages;

      final newMetadata = Map<String, MessagePaginationMetadata>.from(state.messagesMetadata);
      newMetadata[chatId] = metadata.copyWith(
        offset: metadata.offset + newMessages.length,
        hasMore: newMessages.length == metadata.limit,
      );

      state = state.copyWith(
        messages: currentMessages,
        messagesMetadata: newMetadata,
        isFetchingMore: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(error: e.toString(), isFetchingMore: false);
    }
  }
  
  Future<String> openPrivateChat(String peerId) async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      final chatId = await ApiService.createOrGetPrivateChat(peerId);
      await setActiveChat(chatId);
      return chatId;
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
      rethrow;
    }
  }

  Future<void> sendMessage(String content, {List<int>? fileBytes, String? fileName, String? mimeType}) async {
    if (state.activeChatId == null) return;
    // Канал могли ещё не открыть (например, чат открыли из общего списка).
    if (_channel == null || _channel!.closeCode != null) {
      await connect();
    }
    if (state.webSocketChannel == null) {
      if (fileBytes != null) {
        state = state.copyWith(
          error:
              'Вложения нельзя отправить офлайн. Текст сообщения будет '
              'отправлен после подключения к сети.',
        );
        return;
      }
      final currentUser = ref.read(authProvider).value?.user;
      if (currentUser == null) return;
      try {
        final operation = await OfflineRepository().sendChatMessage(
          userId: currentUser.id,
          currentUserId: currentUser.id,
          chatId: state.activeChatId!,
          content: content,
          senderName: currentUser.fullName.trim().isEmpty
              ? 'Я'
              : currentUser.fullName.trim(),
        );
        _addMessage(
          Message(
            id: operation.entityId,
            chatId: state.activeChatId!,
            senderId: currentUser.id,
            content: content,
            createdAt: operation.createdAt,
            firstName: currentUser.firstName,
            lastName: currentUser.lastName,
          ),
        );
        unawaited(ref.read(offlineSyncProvider.notifier).syncNow(manual: false));
      } catch (e) {
        state = state.copyWith(error: 'Не удалось сохранить сообщение: $e');
      }
      return;
    }
    
    String? attachmentUrl;
    String? attachmentType;

    if (fileBytes != null && fileName != null) {
      try {
        final uploadResult = await ApiService.uploadChatAttachment(
          chatId: state.activeChatId!,
          fileBytes: fileBytes,
          fileName: fileName,
        );
        attachmentUrl = uploadResult.attachmentUrl;
        attachmentType = uploadResult.attachmentType;
      } catch (e) {
        state = state.copyWith(error: e.toString(), isLoading: false);
        return;
      }
    }

    final message = {
      'chat_id': state.activeChatId,
      'content': content,
      'attachment_url': attachmentUrl,
      'attachment_type': attachmentType,
    };

    try {
      state.webSocketChannel!.sink.add(jsonEncode(message));
    } catch (e) {
      state = state.copyWith(error: 'Не удалось отправить сообщение: $e');
    }
  }
  
  void _addMessage(Message message) {
    final currentMessages = Map<String, List<Message>>.from(state.messages);
    final chatMessages = List<Message>.from(currentMessages[message.chatId] ?? []);
    
    if (!chatMessages.any((m) => m.id == message.id)) {
        chatMessages.insert(0, message); // New messages appear at the top
        currentMessages[message.chatId] = chatMessages;
        
        final newMetadata = Map<String, MessagePaginationMetadata>.from(state.messagesMetadata);
        final currentMeta = newMetadata[message.chatId] ?? const MessagePaginationMetadata();
        newMetadata[message.chatId] = currentMeta.copyWith(
          offset: currentMeta.offset + 1, // Increment offset for new message
        );

        state = state.copyWith(messages: currentMessages, messagesMetadata: newMetadata);

        // Колокольчик обновляем сразу по событию WebSocket, не дожидаясь таймера.
        ref.invalidate(unreadNotificationsCountProvider);
        ref.invalidate(notificationsProvider);
        ref.invalidate(chatStatsProvider);

        // Send 'delivered' status for the message if it's not from current user
        final currentUser = ref.read(authProvider).value?.user;
        if (message.senderId != currentUser?.id) {
          sendDeliveredStatus(message.chatId, message.id);
        }
    }
  }

  void sendDeliveredStatus(String chatId, String messageId) {
    if (state.webSocketChannel == null) return;
    final statusUpdate = {
      'type': 'status_update',
      'chat_id': chatId,
      'message_id': messageId,
      'status': 'delivered',
    };
    state.webSocketChannel!.sink.add(jsonEncode(statusUpdate));
  }

  void sendReadStatus(String chatId, String messageId) {
    if (state.webSocketChannel == null) return;
    final statusUpdate = {
      'type': 'status_update',
      'chat_id': chatId,
      'message_id': messageId,
      'status': 'read',
    };
    state.webSocketChannel!.sink.add(jsonEncode(statusUpdate));
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(ChatNotifier.new);
