import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitman_app/modules/notifications/providers/notification_providers.dart';
import '../../../../services/api_service.dart';
import '../../../../utils/center_time.dart';
import '../../providers/group_providers.dart';

/// Вкладка «Объявления» карточки группы.
///
/// Список закреплённых и свежих объявлений, публикация и скрытие.
class GroupAnnouncementsTab extends ConsumerStatefulWidget {
  const GroupAnnouncementsTab({
    super.key,
    required this.groupId,
    required this.canPublish,
    required this.canManage,
    this.currentUserId,
  });

  final String groupId;

  /// Публиковать могут администратор, менеджер, тренер и инструктор группы.
  final bool canPublish;

  /// Скрывать чужие объявления могут администратор и менеджер группы.
  final bool canManage;

  final String? currentUserId;

  @override
  ConsumerState<GroupAnnouncementsTab> createState() =>
      _GroupAnnouncementsTabState();
}

class _GroupAnnouncementsTabState extends ConsumerState<GroupAnnouncementsTab> {
  @override
  void initState() {
    super.initState();
    _markRead();
  }

  /// Открытие вкладки считается прочтением объявлений этой группы.
  Future<void> _markRead() async {
    try {
      await ApiService.markGroupAnnouncementsRead(widget.groupId);
      if (!mounted) return;
      ref.invalidate(unreadNotificationsCountProvider);
      ref.invalidate(notificationsProvider);
      ref.invalidate(trainingGroupsProvider);
    } catch (_) {
      // Не критично: счётчики обновятся при следующем открытии.
    }
  }

  Future<void> _createAnnouncement() async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const _AnnouncementDialog(),
    );
    if (data == null || !mounted) return;
    try {
      await ApiService.createGroupAnnouncement(
        widget.groupId,
        title: data['title'] as String?,
        body: data['body'] as String,
        isPinned: data['is_pinned'] == true,
      );
      ref.invalidate(groupAnnouncementsProvider(widget.groupId));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Объявление опубликовано')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось опубликовать объявление: $error')),
      );
    }
  }

  Future<void> _hideAnnouncement(GroupAnnouncement announcement) async {
    try {
      await ApiService.hideGroupAnnouncement(widget.groupId, announcement.id);
      ref.invalidate(groupAnnouncementsProvider(widget.groupId));
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Объявление скрыто')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось скрыть объявление: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ref
        .watch(groupAnnouncementsProvider(widget.groupId))
        .when(
          data: (announcements) {
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(groupAnnouncementsProvider(widget.groupId));
                await ref.read(
                  groupAnnouncementsProvider(widget.groupId).future,
                );
              },
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (widget.canPublish)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _createAnnouncement,
                        icon: const Icon(Icons.campaign_outlined, size: 18),
                        label: const Text('Добавить объявление'),
                      ),
                    ),
                  if (announcements.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: Text('Объявлений пока нет')),
                    )
                  else
                    for (final announcement in announcements)
                      Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                          child: _AnnouncementTile(
                            announcement: announcement,
                            canHide:
                                widget.canManage ||
                                announcement.authorId == widget.currentUserId,
                            onHide: () => _hideAnnouncement(announcement),
                          ),
                        ),
                      ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) =>
              Center(child: Text('Не удалось загрузить объявления: $error')),
        );
  }
}

class _AnnouncementTile extends StatelessWidget {
  const _AnnouncementTile({
    required this.announcement,
    required this.canHide,
    required this.onHide,
  });

  final GroupAnnouncement announcement;
  final bool canHide;
  final VoidCallback onHide;

  @override
  Widget build(BuildContext context) {
    final title = announcement.title?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (announcement.isPinned)
              const Padding(
                padding: EdgeInsets.only(top: 2, right: 4),
                child: Icon(Icons.push_pin, size: 16, color: Colors.orange),
              ),
            Expanded(
              child: Text(
                title == null || title.isEmpty ? 'Объявление' : title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (canHide)
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.more_vert, size: 18),
                onSelected: (_) => onHide(),
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'hide', child: Text('Скрыть')),
                ],
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(announcement.body),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            [
              if (announcement.authorName != null) announcement.authorName!,
              CenterTime.format(announcement.publishedAt, 'dd.MM.yyyy HH:mm'),
            ].join(' · '),
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

class _AnnouncementDialog extends StatefulWidget {
  const _AnnouncementDialog();

  @override
  State<_AnnouncementDialog> createState() => _AnnouncementDialogState();
}

class _AnnouncementDialogState extends State<_AnnouncementDialog> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _isPinned = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  void _submit() {
    final body = _bodyController.text.trim();
    if (body.isEmpty) {
      setState(() => _error = 'Введите текст объявления');
      return;
    }
    Navigator.pop(context, {
      'title': _titleController.text.trim(),
      'body': body,
      'is_pinned': _isPinned,
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      title: const Text('Новое объявление'),
      content: SizedBox(
        width: width > 640 ? 520 : width - 48,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _titleController,
                maxLength: 255,
                decoration: const InputDecoration(
                  labelText: 'Заголовок',
                  helperText: 'Необязательно',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _bodyController,
                maxLines: 5,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Текст объявления',
                  errorText: _error,
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isPinned,
                onChanged: (value) => setState(() => _isPinned = value),
                title: const Text('Закрепить сверху'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Назад'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Опубликовать')),
      ],
    );
  }
}
