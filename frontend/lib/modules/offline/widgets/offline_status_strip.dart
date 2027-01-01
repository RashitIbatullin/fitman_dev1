import 'package:fitman_app/modules/offline/providers/offline_sync_provider.dart';
import 'package:fitman_app/modules/offline/data/offline_models.dart';
import 'package:fitman_app/modules/offline/screens/offline_hub_screen.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Глобальная полоса статуса над содержимым приложения.
///
/// Зелёный — online, жёлтый — синхронизация, красный — offline,
/// оранжевый — ошибка синхронизации. Рядом счётчик очереди и время
/// последней успешной синхронизации.
class OfflineStatusStrip extends ConsumerWidget {
  const OfflineStatusStrip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value?.user;
    if (user == null) return const SizedBox.shrink();
    final state = ref.watch(offlineSyncProvider);
    final (color, icon, label) = switch (state.status) {
      OfflineNetworkStatus.online => (
        const Color(0xFF2E7D32),
        Icons.cloud_done_outlined,
        'Online',
      ),
      OfflineNetworkStatus.syncing => (
        const Color(0xFFF9A825),
        Icons.sync,
        'Синхронизация…',
      ),
      OfflineNetworkStatus.offline => (
        const Color(0xFFC62828),
        Icons.cloud_off_outlined,
        'Офлайн',
      ),
      OfflineNetworkStatus.error => (
        const Color(0xFFE65100),
        Icons.sync_problem_outlined,
        'Ошибка синхронизации',
      ),
    };
    final last = state.lastSyncedAt?.toLocal();
    final lastText = last == null
        ? 'ещё не синхронизировано'
        : 'обновлено ${_two(last.day)}.${_two(last.month)} '
              '${_two(last.hour)}:${_two(last.minute)}';
    return Material(
      color: color,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const OfflineHubScreen()),
        ),
        child: SafeArea(
          bottom: false,
          child: SizedBox(
            height: 30,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(icon, size: 16, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  if (state.pendingCount > 0) ...[
                    const SizedBox(width: 8),
                    _Chip(text: 'Очередь: ${state.pendingCount}'),
                  ],
                  if (state.manualCount > 0) ...[
                    const SizedBox(width: 6),
                    _Chip(text: 'Требуют решения: ${state.manualCount}'),
                  ],
                  if (state.cacheStale) ...[
                    const SizedBox(width: 6),
                    const Tooltip(
                      message: 'Кэш старше 24 часов',
                      child: Icon(
                        Icons.warning_amber_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                    ),
                  ],
                  const Spacer(),
                  Flexible(
                    child: Text(
                      lastText,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _two(int value) => value.toString().padLeft(2, '0');
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white24,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 11),
      ),
    );
  }
}
