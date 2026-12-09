import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Список уведомлений текущего пользователя.
final notificationsProvider =
    FutureProvider.autoDispose<List<AppNotification>>((ref) {
  return ApiService.getNotifications();
});

/// Число непрочитанных уведомлений для колокольчика.
final unreadNotificationsCountProvider =
    FutureProvider.autoDispose<int>((ref) {
  return ApiService.getUnreadNotificationsCount();
});
