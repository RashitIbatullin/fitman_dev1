import 'package:fitman_common/modules/chat/chat_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../users/access_policy.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/chat_provider.dart'; // Corrected path within the module
import '../widgets/create_chat_dialog.dart'; // Corrected path within the module
import 'chat_screen.dart'; // Corrected path within the module

/// Список чатов: вкладки «Индивидуальные» / «Групповые» и поиск по тексту.
class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key, this.clientId});

  /// Клиент, чьи чаты открыты сотрудником из карточки клиента.
  final String? clientId;

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  late final TabController _tabController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(_onSearchChanged);
    // Список и признак блокировки чатов запрашиваем при каждом открытии.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(chatProvider.notifier).fetchChats(userId: widget.clientId);
      }
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final query = _searchController.text.trim().toLowerCase();
    if (query == _query) return;
    setState(() => _query = query);
  }

  List<Chat> _filterChats(List<Chat> chats, ChatType type) {
    return chats.where((chat) {
      if (chat.type != type) return false;
      if (_query.isEmpty) return true;
      return (chat.name ?? '').toLowerCase().contains(_query) ||
          (chat.lastMessage ?? '').toLowerCase().contains(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatProvider);
    final selectedRole = ref.watch(authProvider).value?.selectedRole;
    // Создавать чаты может только сотрудник: клиенту плюсик не показываем.
    final canCreateChat = AppAccess.isStaffSelected(selectedRole);
    final individual = _filterChats(chatState.chats, ChatType.peerToPeer);
    final group = _filterChats(chatState.chats, ChatType.group);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Чаты'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Индивидуальные'),
            Tab(text: 'Групповые'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Поиск по названию или сообщению',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Очистить поиск',
                        icon: const Icon(Icons.clear),
                        onPressed: _searchController.clear,
                      ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTab(
                  context,
                  chats: individual,
                  type: ChatType.peerToPeer,
                  chatState: chatState,
                ),
                _buildTab(
                  context,
                  chats: group,
                  type: ChatType.group,
                  chatState: chatState,
                ),
              ],
            ),
          ),
        ],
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
                  ref
                      .read(chatProvider.notifier)
                      .fetchChats(userId: widget.clientId);
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => ChatScreen(chatId: newChatId, chatTitle: 'Новый чат'), // TODO: Get actual chat name
                  ));
                }
              },
              child: const Icon(Icons.add_comment),
            ),
    );
  }

  Widget _buildTab(
    BuildContext context, {
    required List<Chat> chats,
    required ChatType type,
    required ChatState chatState,
  }) {
    if (chatState.isLoading && chats.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (chats.isEmpty) {
      final text = _query.isNotEmpty
          ? 'Ничего не найдено'
          : chatState.error != null
              ? 'Не удалось загрузить чаты'
              : type == ChatType.peerToPeer
                  ? 'Индивидуальных чатов пока нет'
                  : 'Групповых чатов пока нет';
      return Center(child: Text(text));
    }
    return RefreshIndicator(
      onRefresh: () => ref
          .read(chatProvider.notifier)
          .fetchChats(userId: widget.clientId),
      child: ListView.builder(
        itemCount: chats.length,
        itemBuilder: (context, index) => _buildChatTile(context, chats[index]),
      ),
    );
  }

  Widget _buildChatTile(BuildContext context, Chat chat) {
    final title = chat.name ?? 'Чат с ${chat.id}';
    return ListTile(
      leading: Icon(
        chat.isBlocked
            ? Icons.lock_outline
            : chat.type == ChatType.group
                ? Icons.groups_outlined
                : Icons.chat_bubble_outline,
      ),
      title: Text(title),
      subtitle: Text(
        chat.isBlocked
            ? 'Чат с прошлым сотрудником заблокирован'
            : chat.lastMessage ?? 'Нет сообщений',
      ),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ChatScreen(
              chatId: chat.id,
              chatTitle: title,
              isBlocked: chat.isBlocked,
              isReadOnly: widget.clientId != null,
            ),
          ),
        );
      },
    );
  }
}
