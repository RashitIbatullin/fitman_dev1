import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:fitman_app/modules/offline/data/offline_database.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Результат планирования локальных напоминаний.
class LocalReminderPlanResult {
  const LocalReminderPlanResult({
    required this.scheduled,
    required this.disabledReason,
  });

  final int scheduled;
  final String? disabledReason;
}

/// Локальные напоминания о занятиях из кэшированного расписания.
///
/// Работают без сети. На web и неподдерживаемых платформах корректно
/// отключаются. Если зарегистрирован FCM-токен (pushAvailable = true),
/// локальные напоминания не планируются: доставку напоминания берёт на себя
/// сервер, что исключает дубль. Для устройств без push локальное напоминание
/// является основным и работает офлайн.
class LocalReminderService {
  LocalReminderService._();

  static final LocalReminderService instance = LocalReminderService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  bool get isSupported {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Future<bool> _ensureInitialized() async {
    if (!isSupported) return false;
    if (_initialized) return true;
    try {
      tzdata.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        // Если плагин часового пояса недоступен, остаётся локальная зона
        // timezone-пакета (UTC); напоминание всё равно будет создано.
      }
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );
      await _plugin.initialize(settings: settings);
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.requestNotificationsPermission();
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      await ios?.requestPermissions(alert: true, badge: true, sound: true);
      _initialized = true;
      return true;
    } catch (error) {
      debugPrint('Локальные напоминания недоступны: $error');
      return false;
    }
  }

  /// Перепланирует напоминания из кэша расписания пользователя.
  Future<LocalReminderPlanResult> reschedule({
    required String userId,
    required User user,
    int minutesBefore = 15,
    bool pushAvailable = false,
  }) async {
    if (!isSupported) {
      return const LocalReminderPlanResult(
        scheduled: 0,
        disabledReason:
            'Локальные напоминания не поддерживаются на web/платформе',
      );
    }
    if (!await _ensureInitialized()) {
      return const LocalReminderPlanResult(
        scheduled: 0,
        disabledReason: 'Разрешение ОС или плагин напоминаний недоступен',
      );
    }
    try {
      await _plugin.cancelAllPendingNotifications();
      if (pushAvailable) {
        return const LocalReminderPlanResult(
          scheduled: 0,
          disabledReason:
              'Push-канал активен: напоминания доставляет сервер, '
              'локальный дубль не создаётся',
        );
      }
      final cache = await OfflineDatabase.instance.loadDataset(
        userId,
        'schedule',
      );
      final now = DateTime.now().toUtc();
      var scheduled = 0;
      for (final lesson in cache.payload) {
        final lessonId = lesson['id']?.toString();
        final start = DateTime.tryParse(
          lesson['start_plan_at']?.toString() ?? '',
        );
        if (lessonId == null || start == null) continue;
        if (((lesson['complete'] as num?)?.toInt() ?? 0) != 0) continue;
        final reminderAt = start.toUtc().subtract(
          Duration(minutes: minutesBefore),
        );
        if (!reminderAt.isAfter(now)) continue;
        // Для сотрудника имеет смысл только напоминание о его занятии.
        // Серверные правила (клиент 24ч/2ч/15м, сотрудник 15м) не ломаем:
        // локально планируется один ближайший этап, выбранный пользователем
        // или значением по умолчанию 15 минут.
        final eventKey = 'lesson_$lessonId';
        final id = eventKey.hashCode & 0x7fffffff;
        final details = NotificationDetails(
          android: AndroidNotificationDetails(
            'fitman_lesson_reminders',
            'Напоминания о занятиях',
            channelDescription: 'Локальные напоминания из расписания',
            importance: Importance.high,
            priority: Priority.high,
            tag:
                'lesson_reminder_${lessonId}_${start.millisecondsSinceEpoch}_$minutesBefore',
          ),
          iOS: const DarwinNotificationDetails(),
        );
        await _plugin.zonedSchedule(
          id: id,
          title: 'Напоминание о занятии',
          body: 'Занятие начнётся в ${_formatTime(start)}',
          scheduledDate: tz.TZDateTime.from(reminderAt, tz.local),
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: 'fitman://lessons/$lessonId',
        );
        scheduled++;
      }
      return LocalReminderPlanResult(
        scheduled: scheduled,
        disabledReason: null,
      );
    } catch (error) {
      debugPrint('Не удалось перепланировать локальные напоминания: $error');
      return const LocalReminderPlanResult(
        scheduled: 0,
        disabledReason: 'Ошибка планирования напоминаний',
      );
    }
  }

  /// Отменяет все локальные напоминания при выходе из аккаунта.
  Future<void> cancelAll() async {
    if (!isSupported || !_initialized) return;
    try {
      await _plugin.cancelAllPendingNotifications();
      await _plugin.cancelAll();
    } catch (_) {
      // Плагин мог быть недоступен в тестовой среде.
    }
  }

  String _formatTime(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
