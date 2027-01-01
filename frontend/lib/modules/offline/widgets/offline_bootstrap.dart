import 'package:fitman_app/modules/notifications/services/push_registration_service.dart';
import 'package:fitman_app/modules/offline/providers/offline_sync_provider.dart';
import 'package:fitman_app/modules/offline/services/local_reminder_service.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/services/api/notification_settings_api.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final GlobalKey<ScaffoldMessengerState> rootScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

/// Слушает жизненный цикл, регистрирует FCM-токен и перепланирует локальные
/// напоминания. Оборачивает приложение внутри MaterialApp.builder.
class OfflineBootstrap extends ConsumerStatefulWidget {
  const OfflineBootstrap({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<OfflineBootstrap> createState() => _OfflineBootstrapState();
}

class _OfflineBootstrapState extends ConsumerState<OfflineBootstrap>
    with WidgetsBindingObserver {
  String? _lastUserId;
  bool _planning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authProvider).value?.user;
      _onUserChanged(user);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(offlineSyncProvider.notifier).onAppResumed();
    }
  }

  Future<void> _onUserChanged(User? user) async {
    if (user == null) {
      _lastUserId = null;
      await LocalReminderService.instance.cancelAll();
      return;
    }
    final changed = _lastUserId != user.id;
    _lastUserId = user.id;
    if (changed) {
      await _registerPushAndPlan(user);
    }
  }

  Future<void> _registerPushAndPlan(User user) async {
    // При отсутствии Firebase/Google-services метод вернёт false, и тогда
    // локальные напоминания остаются доступны офлайн.
    final pushAvailable = await PushRegistrationService.instance
        .ensureRegistered();
    await _planReminders(user, pushAvailable: pushAvailable);
  }

  Future<void> _planReminders(User user, {bool? pushAvailable}) async {
    if (_planning) return;
    _planning = true;
    try {
      var minutes = 15;
      try {
        final preferences = await NotificationSettingsApi()
            .getPreferences()
            .timeout(const Duration(seconds: 5));
        minutes = preferences.lessonReminderMinutes ?? 15;
      } catch (_) {
        // Офлайн: используем значение по умолчанию, кэш расписания доступен.
      }
      final push =
          pushAvailable ?? PushRegistrationService.instance.isRegistered;
      await LocalReminderService.instance.reschedule(
        userId: user.id,
        user: user,
        minutesBefore: minutes,
        pushAvailable: push,
      );
    } finally {
      _planning = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<OfflineSyncState>(offlineSyncProvider, (previous, next) {
      if (next.completionCounter > (previous?.completionCounter ?? 0) &&
          next.pendingCount == 0 &&
          next.manualCount == 0) {
        rootScaffoldMessengerKey.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Все данные синхронизированы')),
          );
      }
      if (next.dataVersion > (previous?.dataVersion ?? 0)) {
        final user = ref.read(authProvider).value?.user;
        if (user != null) {
          // После успешного обновления кэша перепланируем локальные
          // напоминания: расписание могло измениться или отмениться.
          Future<void>.microtask(() => _registerPushAndPlan(user));
        }
      }
    });
    ref.listen<AsyncValue<AuthState>>(authProvider, (previous, next) {
      final previousId = previous?.value?.user?.id;
      final nextId = next.value?.user?.id;
      if (previousId != nextId) {
        Future<void>.microtask(() => _onUserChanged(next.value?.user));
      }
    });
    return widget.child;
  }
}
