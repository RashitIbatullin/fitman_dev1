import 'package:fitman_app/modules/notifications/providers/notification_providers.dart';
import 'package:fitman_app/modules/chat/screens/chat_screen.dart';
import 'package:fitman_app/modules/leads/screens/lead_detail_screen.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Список уведомлений пользователя.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Уведомления'),
        actions: [
          TextButton(
            onPressed: () async {
              await ApiService.markAllNotificationsRead();
              ref.invalidate(notificationsProvider);
              ref.invalidate(unreadNotificationsCountProvider);
            },
            child: const Text('Прочитать все'),
          ),
        ],
      ),
      body: notifications.when(
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('Уведомлений пока нет'));
          }
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(notificationsProvider);
              await ref.read(notificationsProvider.future);
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return Card(
                  color: item.readAt == null
                      ? Theme.of(context).colorScheme.secondaryContainer
                      : null,
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.primary.withAlpha(30),
                      child: Icon(
                        _icon(item.type),
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    title: Text(
                      item.type == NotificationType.chatMessage
                          ? 'Чат: ${item.title}'
                          : item.title,
                      style: TextStyle(
                        fontWeight: item.readAt == null
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(item.body),
                        if (item.lessonStartAt != null)
                          Text(
                            'Занятие: ${CenterTime.format(item.lessonStartAt!, 'dd.MM.yyyy HH:mm')}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        if (item.oldStartAt != null)
                          Text(
                            'Было: ${CenterTime.format(item.oldStartAt!, 'dd.MM.yyyy HH:mm')}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        const SizedBox(height: 4),
                        Text(
                          CenterTime.format(item.createdAt, 'dd.MM.yyyy HH:mm'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    trailing: item.readAt == null
                        ? const Icon(Icons.circle, size: 10)
                        : null,
                    onTap: () async {
                      if (item.readAt == null) {
                        await ApiService.markNotificationRead(item.id);
                        ref.invalidate(notificationsProvider);
                        ref.invalidate(unreadNotificationsCountProvider);
                      }
                      if (item.leadId != null && context.mounted) {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (context) =>
                                LeadDetailScreen(leadId: item.leadId!),
                          ),
                        );
                      }
                      if (item.chatId != null && context.mounted) {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (context) => ChatScreen(
                              chatId: item.chatId!,
                              chatTitle: item.title,
                            ),
                          ),
                        );
                        if (context.mounted) {
                          ref.invalidate(notificationsProvider);
                          ref.invalidate(unreadNotificationsCountProvider);
                        }
                      }
                    },
                  ),
                );
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Не удалось загрузить уведомления: $error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => ref.invalidate(notificationsProvider),
                  child: const Text('Повторить'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _icon(NotificationType type) => switch (type) {
    NotificationType.lessonScheduled => Icons.event_available,
    NotificationType.lessonCancelled => Icons.event_busy,
    NotificationType.lessonRescheduled => Icons.schedule,
    NotificationType.lessonRoomChanged => Icons.meeting_room_outlined,
    NotificationType.lessonReminder => Icons.alarm,
    NotificationType.closureCancelled => Icons.storefront_outlined,
    NotificationType.groupAnnouncement => Icons.campaign_outlined,
    NotificationType.slotBooking => Icons.event_available,
    NotificationType.loginLead => Icons.person_add_alt_1,
    NotificationType.chatMessage => Icons.chat_bubble_outline,
    NotificationType.integration1cError => Icons.sync_problem_outlined,
    NotificationType.other => Icons.notifications_outlined,
  };
}
