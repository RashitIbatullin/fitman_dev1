import 'package:fitman_app/modules/offline/data/offline_database.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Предупреждает о несинхронизированных операциях перед выходом.
///
/// Возвращает true, если выход разрешён. При отказе пользователя кэш и
/// очередь сохраняются до повторной попытки.
Future<bool> confirmOfflineLogout(BuildContext context, WidgetRef ref) async {
  final user = ref.read(authProvider).value?.user;
  if (user == null) return true;
  final database = OfflineDatabase.instance;
  final pending = await database.pendingCount(user.id);
  final manual = await database.manualCount(user.id);
  if (pending == 0 && manual == 0) return true;
  if (!context.mounted) return false;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Есть несинхронизированные данные'),
      content: Text(
        'Ожидают отправки: $pending. Требуют решения: $manual.\n\n'
        'Если выйти сейчас, локальный кэш и очередь будут удалены без '
        'отправки на сервер. Рекомендуется подключиться к сети и выполнить '
        'синхронизацию.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Остаться'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: const Text('Выйти и удалить'),
        ),
      ],
    ),
  );
  return confirmed == true;
}
