import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../users/providers/auth_provider.dart';
import '../providers/chat_provider.dart'; // Adjusted relative path
import '../widgets/message_bubble.dart'; // Corrected path within the module

class ChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  final String chatTitle;
  /// Чат с прошлым сотрудником: история видна, но отправка заблокирована.
  final bool isBlocked;
  /// Сотрудник смотрит чат клиента: история видна, отправка недоступна.
  final bool isReadOnly;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.chatTitle,
    this.isBlocked = false,
    this.isReadOnly = false,
  });

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController =
      ScrollController(); // Add ScrollController

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final chatNotifier = ref.read(chatProvider.notifier);
      // Без подключения к WebSocket отправка молча теряется.
      chatNotifier.connect();
      chatNotifier.setActiveChat(widget.chatId);
      _sendReadStatusUpdates(); // Send read status after setting active chat and messages are loaded
    });
  }

  @override
  void dispose() {
    try {
      ref.read(chatProvider.notifier).clearActiveChat();
    } catch (_) {
      // Провайдер мог быть уже освобождён (например, при выходе из аккаунта).
    }
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _sendReadStatusUpdates() {
    // В чужом (просматриваемом) и заблокированном чате статусы не отправляем.
    if (widget.isReadOnly || widget.isBlocked) return;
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

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      ref
          .read(chatProvider.notifier)
          .fetchMoreMessages()
          .then((_) => _sendReadStatusUpdates());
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
    // Слушатель должен жить в build, а не в initState: ref.listen вне build
    // нарушает контракт Riverpod.
    ref.listen<ChatState>(chatProvider, (prev, next) {
      if (next.activeChatId == widget.chatId &&
          !next.isLoading &&
          (prev?.isLoading ?? true)) {
        _sendReadStatusUpdates();
      }
    });
    final chatState = ref.watch(chatProvider);
    final currentUser = ref.watch(authProvider).value?.user;
    final messages = chatState.messages[widget.chatId] ?? [];

    return Scaffold(
      appBar: AppBar(title: Text('Чат: ${widget.chatTitle}')),
      body: Column(
        children: [
          if (widget.isBlocked || widget.isReadOnly)
            Container(
              width: double.infinity,
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    widget.isBlocked
                        ? Icons.lock_outline
                        : Icons.visibility_outlined,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.isBlocked
                          ? 'Чат с прошлым сотрудником заблокирован'
                          : 'Просмотр чата клиента: отправка сообщений недоступна',
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: messages.isEmpty && chatState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    reverse: true,
                    controller: _scrollController, // Assign scroll controller
                    itemCount:
                        messages.length + (chatState.isFetchingMore ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == messages.length &&
                          chatState.isFetchingMore) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final message = messages[index];
                      final isMe = message.senderId == currentUser?.id;
                      final userName = isMe
                          ? 'You'
                          : '${message.firstName ?? ''} ${message.lastName ?? ''}'
                                .trim();
                      return MessageBubble(
                        // Use MessageBubble
                        message: message,
                        isMe: isMe,
                        userName: userName,
                      );
                    },
                  ),
          ),
          if (!widget.isBlocked && !widget.isReadOnly)
            Padding(
              padding: const EdgeInsets.all(8.0),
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
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _sendMessage,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
