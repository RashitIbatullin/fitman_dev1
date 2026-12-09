import 'package:fitman_app/modules/notifications/providers/notification_providers.dart';
import 'package:fitman_app/modules/notifications/screens/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Колокольчик с числом непрочитанных уведомлений.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;
    return IconButton(
      tooltip: 'Уведомления',
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 99 ? '99+' : '$count'),
        child: const Icon(Icons.notifications_outlined),
      ),
      onPressed: () async {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => const NotificationsScreen(),
          ),
        );
        ref.invalidate(unreadNotificationsCountProvider);
        ref.invalidate(notificationsProvider);
      },
    );
  }
}
