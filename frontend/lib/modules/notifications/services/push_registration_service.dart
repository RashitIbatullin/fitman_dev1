import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:fitman_app/services/api/notification_settings_api.dart';
import 'package:flutter/foundation.dart';

/// Регистрация FCM-токена устройства.
///
/// Если Firebase/Google-services не настроены, приложение продолжает
/// работать без push: метод возвращает false, а локальные напоминания
/// остаются доступными. Web push в этой версии не подключается.
class PushRegistrationService {
  PushRegistrationService._();

  static final PushRegistrationService instance = PushRegistrationService._();

  final NotificationSettingsApi _api = NotificationSettingsApi();
  bool _registered = false;
  StreamSubscription<String>? _refreshSubscription;

  bool get isRegistered => _registered;

  Future<bool> ensureRegistered() async {
    if (kIsWeb) return false;
    if (_registered) return true;
    if (defaultTargetPlatform != TargetPlatform.android &&
        defaultTargetPlatform != TargetPlatform.iOS) {
      return false;
    }
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return false;
      }
      final token = await messaging.getToken();
      if (token == null || token.isEmpty) return false;
      final pushEnabled = await _api.registerDevice(
        platform: defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
        token: token,
      );
      if (!pushEnabled) {
        // Токен сохранён, но канал Push выключен администратором. Локальные
        // напоминания в этом случае остаются доступны офлайн.
        return false;
      }
      await _refreshSubscription?.cancel();
      _refreshSubscription = messaging.onTokenRefresh.listen((newToken) {
        _api
            .registerDevice(
              platform: defaultTargetPlatform == TargetPlatform.iOS
                  ? 'ios'
                  : 'android',
              token: newToken,
            )
            .catchError((_) => false);
      });
      _registered = true;
      return true;
    } catch (error) {
      debugPrint('Push не настроен: $error');
      return false;
    }
  }
}
