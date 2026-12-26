import 'package:fitman_common/modules/chat/chat_models.dart';
import 'package:http/http.dart' as http;

import 'base_api.dart';

/// Сводка по чатам текущего пользователя для плитки дашборда.
class ChatStats {
  const ChatStats({required this.total, required this.unreadChats});

  /// Всего чатов, где пользователь — участник.
  final int total;

  /// Чатов с непрочитанными уведомлениями о сообщениях.
  final int unreadChats;

  factory ChatStats.fromJson(Map<String, dynamic> json) {
    return ChatStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      unreadChats: (json['unread_chats'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Service class for chat-related APIs.
class ChatApiService extends BaseApiService {
  ChatApiService({super.client});

  /// Fetches the list of chats for the current user.
  Future<List<Chat>> getChats({String? userId}) async {
    final data = await get(
      '/api/chats',
      queryParams: userId == null ? null : {'user_id': userId},
    );
    return (data as List).map((chatJson) => Chat.fromJson(chatJson)).toList();
  }

  /// Краткая сводка по чатам текущего пользователя.
  Future<ChatStats> getStats() async {
    final data = await get('/api/chats/stats');
    return ChatStats.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Fetches messages for a specific chat.
  Future<List<Message>> getMessages(String chatId, {int limit = 50, int offset = 0}) async {
    final data = await get('/api/chats/$chatId/messages', queryParams: {
      'limit': limit.toString(),
      'offset': offset.toString(),
    });
    return (data as List).map((msgJson) => Message.fromJson(msgJson)).toList();
  }

  /// Creates a new private chat with a peer or retrieves the existing one.
  Future<String> createOrGetPrivateChat(String peerId) async {
    final data = await post('/api/chats/private', body: {'peerId': peerId});
    return data['chat_id'].toString();
  }

  /// Creates a new group chat.
  Future<Chat> createGroupChat(String name, List<String> memberIds) async {
    final data = await post('/api/chats/group', body: {
      'name': name,
      'member_ids': memberIds,
    });
    return Chat.fromJson(data);
  }

  /// Uploads an attachment to a chat.
  Future<Message> uploadChatAttachment({
    required String chatId,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    final file = http.MultipartFile.fromBytes('attachment', fileBytes, filename: fileName);
    final data = await multipartPost(
      '/api/chats/$chatId/attachments',
      fields: {},
      file: file,
    );
    return Message.fromJson(data);
  }
}
