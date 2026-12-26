import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../users/access_policy.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/chat_provider.dart'; // Corrected path within the module
import '../widgets/create_chat_dialog.dart'; // Corrected path within the module
import 'chat_screen.dart'; // Corrected path within the module

class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key, this.clientId});

  /// Клиент, чьи чаты открыты сотрудником из карточки клиента.
  final String? clientId;

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  @override
  void initState() {
    super.initState();
    // Список и признак блокировки чатов запрашиваем при каждом открытии.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(chatProvider.notifier).fetchChats(userId: widget.clientId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final currentUser = ref.watch(authProvider).value?.user;
    // Создавать чаты может только сотрудник: клиенту плюсик не показываем.
    final canCreateChat = AppAccess.isStaff(currentUser);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Чаты'),
      ),
      body: chatState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : chatState.chats.isEmpty
              ? Center(
                  child: Text(
                    chatState.error != null
                        ? 'Не удалось загрузить чаты'
                        : canCreateChat
                            ? 'У вас пока нет чатов. Создайте новый!'
                            : 'Чатов пока нет',
                  ),
                )
              : ListView.builder(
                  itemCount: chatState.chats.length,
                  itemBuilder: (context, index) {
                    final chat = chatState.chats[index];
                    return ListTile(
                      leading: Icon(
                        chat.isBlocked
                            ? Icons.lock_outline
                            : Icons.chat_bubble_outline,
                      ),
                      title: Text(chat.name ?? 'Чат с ${chat.id}'), // TODO: Better name for P2P
                      subtitle: Text(
                        chat.isBlocked
                            ? 'Чат с прошлым сотрудником заблокирован'
                            : chat.lastMessage ?? 'Нет сообщений',
                      ),
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(
                          builder: (context) => ChatScreen(
                            chatId: chat.id,
                            chatTitle: chat.name ?? 'Чат с ${chat.id}',
                            isBlocked: chat.isBlocked,
                            isReadOnly: widget.clientId != null,
                          ),
                        ));
                      },
                    );
                  },
                ),
      floatingActionButton: !canCreateChat
          ? null
          : FloatingActionButton(
              heroTag: 'chat_list_fab',
              onPressed: () async {
                final newChatId = await showDialog<String>(
                  context: context,
                  builder: (context) => const CreateChatDialog(),
                );
                if (newChatId != null && context.mounted) {
                  // After creating a chat, refresh the chat list and navigate to the new chat
                  ref.read(chatProvider.notifier).fetchChats();
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => ChatScreen(chatId: newChatId, chatTitle: 'Новый чат'), // TODO: Get actual chat name
                  ));
                }
              },
              child: const Icon(Icons.add_comment),
            ),
    );
  }
}
