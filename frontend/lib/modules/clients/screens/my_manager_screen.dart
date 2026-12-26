import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:flutter/material.dart'; // Import for ScrollDirection
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart'; // Import file_picker
import '../../../modules/chat/providers/chat_provider.dart'; // Adjusted relative path
import '../../../modules/chat/widgets/message_bubble.dart';
import '../../users/providers/auth_provider.dart'; // Adjusted relative path

// Removed: import '../../../modules/chat/screens/chat_screen.dart'; // Import ChatScreen

final managerProvider = FutureProvider<User?>((ref) async {
  // getManagerForClient now returns User?
  return ApiService.getManagerForClient();
});

class MyManagerScreen extends ConsumerStatefulWidget {
  const MyManagerScreen({super.key});

  @override
  ConsumerState<MyManagerScreen> createState() => _MyManagerScreenState();
}

class _MyManagerScreenState extends ConsumerState<MyManagerScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _connectAndLoadChat();
    _scrollController.addListener(_onScroll);
  }

  Future<void> _connectAndLoadChat() async {
    final manager = await ref.read(managerProvider.future);
    if (manager == null) {
      // No manager, so no chat to load.
      return;
    }
    final chatNotifier = ref.read(chatProvider.notifier);

    await chatNotifier.connect();

    await chatNotifier.openPrivateChat(manager.id);

    // Initial read status update after chat is active
    _sendReadStatusUpdates();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    // Only disconnect if we were connected
    if (ref.read(managerProvider).value != null) {
      ref.read(chatProvider.notifier).disconnect();
    }
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      ref.read(chatProvider.notifier).fetchMoreMessages();
    }
  }

  void _sendReadStatusUpdates() {
    final chatState = ref.read(chatProvider);
    final currentUser = ref.read(authProvider).value?.user;
    if (chatState.activeChatId == null) return;
    final messages = chatState.messages[chatState.activeChatId!] ?? [];

    for (final message in messages) {
      if (message.senderId != currentUser?.id) {
        ref
            .read(chatProvider.notifier)
            .sendReadStatus(message.chatId, message.id);
      }
    }
  }

  void _sendMessage({
    List<int>? fileBytes,
    String? fileName,
    String? mimeType,
  }) {
    final messageText = _messageController.text.trim();
    if (messageText.isNotEmpty || fileBytes != null) {
      ref
          .read(chatProvider.notifier)
          .sendMessage(
            messageText,
            fileBytes: fileBytes,
            fileName: fileName,
            mimeType: mimeType,
          );
      _messageController.clear();
      // Scroll to bottom when new message is sent
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(type: FileType.any);

    if (result.isNotEmpty) {
      final platformFile = result.first;
      String? inferredMimeType;
      if (platformFile.extension != null) {
        switch (platformFile.extension!.toLowerCase()) {
          case 'jpg':
          case 'jpeg':
            inferredMimeType = 'image/jpeg';
            break;
          case 'png':
            inferredMimeType = 'image/png';
            break;
          case 'gif':
            inferredMimeType = 'image/gif';
            break;
          case 'pdf':
            inferredMimeType = 'application/pdf';
            break;
          case 'mp4':
            inferredMimeType = 'video/mp4';
            break;
          case 'mp3':
            inferredMimeType = 'audio/mpeg';
            break;
          default:
            inferredMimeType = 'application/octet-stream';
        }
      } else {
        inferredMimeType = 'application/octet-stream';
      }
      _sendMessage(
        fileBytes: await platformFile.readAsBytes(),
        fileName: platformFile.name,
        mimeType: inferredMimeType,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final managerAsyncValue = ref.watch(managerProvider);
    final chatState = ref.watch(chatProvider);
    final currentUser = ref.watch(authProvider).value?.user;

    return managerAsyncValue.when(
      data: (manager) {
        if (manager == null) {
          return const Center(
            child: Text(
              'Менеджер не назначен',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
          );
        }

        final currentChatMessages = chatState.activeChatId != null
            ? chatState.messages[chatState.activeChatId!] ?? []
            : [];

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundImage: manager.photoUrl != null
                        ? NetworkImage(manager.photoUrl!)
                        : null,
                    child: manager.photoUrl == null
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          manager.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          manager.phone ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(
                child: Card(
                  elevation: 2,
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Чат с менеджером',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        if (chatState.isLoading || chatState.isFetchingMore)
                          const LinearProgressIndicator(),
                        Expanded(
                          child: chatState.error != null
                              ? Center(
                                  child: Text(
                                    'Ошибка чата: ${chatState.error}',
                                  ),
                                )
                              : ListView.builder(
                                  reverse: true,
                                  controller: _scrollController,
                                  itemCount:
                                      currentChatMessages.length +
                                      (chatState.isFetchingMore ? 1 : 0),
                                  itemBuilder: (context, index) {
                                    if (index == currentChatMessages.length &&
                                        chatState.isFetchingMore) {
                                      return const Center(
                                        child: CircularProgressIndicator(),
                                      );
                                    }
                                    final message = currentChatMessages[index];
                                    final isMe =
                                        message.senderId == currentUser?.id;
                                    final userName = isMe
                                        ? 'You'
                                        : '${message.firstName ?? ''} ${message.lastName ?? ''}'
                                              .trim();
                                    return MessageBubble(
                                      message: message,
                                      isMe: isMe,
                                      userName: userName,
                                    );
                                  },
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.attach_file),
                                onPressed: _pickFile,
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _messageController,
                                  decoration: InputDecoration(
                                    hintText: 'Введите сообщение...',
                                    suffixIcon: IconButton(
                                      icon: const Icon(Icons.send),
                                      onPressed: () => _sendMessage(),
                                    ),
                                  ),
                                  onSubmitted: (_) => _sendMessage(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => Center(child: Text('Ошибка: $error')),
    );
  }
}
