import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:fitman_common/fitman_common.dart';

import '../../../services/api_service.dart';
import '../../offline/data/offline_database.dart';
import '../../offline/services/local_reminder_service.dart';
import '../../../utils/app_exit.dart';
import '../../../theme/theme_mode_provider.dart';
import 'viewing_as_provider.dart';

// 1. Единый класс состояния аутентификации
@immutable
class AuthState {
  final User? user;
  final Role? selectedRole;

  const AuthState({this.user, this.selectedRole});

  AuthState copyWith({User? user, Role? selectedRole}) {
    return AuthState(
      user: user ?? this.user,
      selectedRole: selectedRole ?? this.selectedRole,
    );
  }
}

// 2. Notifier управляет единым состоянием AuthState
class AuthNotifier extends StateNotifier<AsyncValue<AuthState>> {
  AuthNotifier(this._ref, {bool loadStoredUser = true})
    : super(const AsyncValue.loading()) {
    if (loadStoredUser) {
      _loadStoredUser();
    } else {
      state = const AsyncValue.data(AuthState());
    }
  }

  final Ref _ref;

  /// Сбрасывает кэш всех провайдеров, кроме самого auth и выбранной темы,
  /// чтобы после смены аккаунта или роли не оставались чужие данные.
  void _clearSessionCache() {
    final origins = {
      for (final element in _ref.container.getAllProviderElements())
        if (!identical(element.origin, authProvider) &&
            !identical(element.origin, appThemeModeProvider))
          element.origin,
    };
    for (final origin in origins) {
      // Идём через контейнер, а не через ref.invalidate: провайдеры,
      // зависящие от authProvider, в debug-режиме дают
      // CircularDependencyError на проверке зависимостей, хотя их нужно
      // именно сбросить при смене пользователя или роли.
      _ref.container.invalidate(origin);
    }
  }

  /// Безопасно сбрасывает кэш при смене auth-состояния.
  ///
  /// Если инвалидация всё же не удалась, ошибку очистки кэша не показываем
  /// пользователю, а повторяем сброс в следующем микротаске.
  void _clearSessionCacheSafely() {
    try {
      _clearSessionCache();
    } catch (error, stackTrace) {
      print(
        '[AuthNotifier] Не удалось сбросить кэш при смене auth-состояния: '
        '$error\n$stackTrace',
      );
      Future<void>.microtask(() {
        try {
          _clearSessionCache();
        } catch (retryError, retryStackTrace) {
          print(
            '[AuthNotifier] Повторный сброс кэша не удался: '
            '$retryError\n$retryStackTrace',
          );
        }
      });
    }
  }

  Future<void> _loadStoredUser() async {
    try {
      // First, ensure the token is loaded from prefs into the ApiService
      await ApiService.init();

      // If there's no token, we are not logged in.
      if (ApiService.currentToken == null) {
        state = AsyncValue.data(
          const AuthState(user: null, selectedRole: null),
        );
        return;
      }

      // Validate the token and get fresh user data
      final user = await ApiService.checkTokenAndGetUser();

      // If validation is successful, update user data in storage
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_data', jsonEncode(user.toJson()));

      Role? selectedRole;
      if (user.roles.length == 1) {
        selectedRole = user.roles.first;
      }

      state = AsyncValue.data(
        AuthState(user: user, selectedRole: selectedRole),
      );
    } catch (e) {
      // This catch block is CRUCIAL. If checkTokenAndGetUser fails (e.g., 401 error),
      // we land here. We must log out the user.
      print('[_loadStoredUser] Token validation failed: $e. Logging out.');
      // Don't call logout() directly as it might cause state issues during build.
      // Just set the state to unauthenticated. The logout method will clear storage.
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_data');
      state = AsyncValue.data(const AuthState(user: null, selectedRole: null));
    }
  }

  Future<void> login(String phone, String password) async {
    print('[AuthNotifier] Login called for $phone');
    // Не переводим весь authProvider в loading: иначе форма входа
    // размонтируется и пользователь теряет введённые данные после ошибки.
    _ref.read(loginInProgressProvider.notifier).state = true;
    _ref.read(loginErrorProvider.notifier).state = null;
    try {
      final authResponse = await ApiService.login(phone, password);
      await _storeAuthData(authResponse);
      _ref.read(loginFailedAttemptsProvider.notifier).state = 0;
      _ref.read(loginErrorProvider.notifier).state = null;

      Role? selectedRole;
      if (authResponse.user.roles.length == 1) {
        selectedRole = authResponse.user.roles.first;
      }

      print(
        '[AuthNotifier] Login success. User: ${authResponse.user.email}, Roles: ${authResponse.user.roles.map((r) => r.name)}, SelectedRole: ${selectedRole?.name}',
      );

      // Атомарно обновляем состояние с пользователем и выбранной ролью
      state = AsyncValue.data(
        AuthState(user: authResponse.user, selectedRole: selectedRole),
      );
      _clearSessionCacheSafely();
    } catch (e) {
      print('[AuthNotifier] Login error: $e');
      // Не переводим authProvider в AsyncError: иначе интерфейс уходит
      // с формы входа на полноэкранную ошибку. Оставляем пользователя
      // на форме и показываем понятное сообщение с числом попыток.
      state = const AsyncValue.data(AuthState(user: null, selectedRole: null));
      final attempts = _ref.read(loginFailedAttemptsProvider) + 1;
      _ref.read(loginFailedAttemptsProvider.notifier).state = attempts;
      final baseMessage = e is ApiException
          ? e.message
          : 'Неверные учётные данные';
      final remaining = 3 - attempts;
      _ref.read(loginErrorProvider.notifier).state = remaining > 0
          ? '$baseMessage. Осталось попыток: $remaining'
          : '$baseMessage. Попытки исчерпаны';
      if (attempts >= 3) {
        await exitApp();
      }
    } finally {
      _ref.read(loginInProgressProvider.notifier).state = false;
    }
  }

  Future<void> logout() async {
    print('[AuthNotifier] Logout called.');
    print('[AuthNotifier] State before logout: ${state.value}');
    final userId = state.value?.user?.id;
    _ref.read(viewingAsProvider.notifier).state = null;
    state = const AsyncValue.loading();
    try {
      await LocalReminderService.instance.cancelAll();
      if (userId != null) {
        // Кэш, очередь и курсоры принадлежат пользователю: при выходе
        // удаляем их, чтобы следующий аккаунт не увидел чужие данные.
        await OfflineDatabase.instance.clearUser(userId);
      }
      await ApiService.clearToken();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_data');
      state = AsyncValue.data(const AuthState(user: null, selectedRole: null));
      _clearSessionCacheSafely();
      print('[AuthNotifier] Logout successful.');
      print('[AuthNotifier] State after logout: ${state.value}');
    } catch (e, st) {
      print('[AuthNotifier] Logout error: $e');
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  // Метод для установки роли, выбранной на экране RoleSelectionScreen
  void setSelectedRole(Role role) {
    state = state.whenData((value) => value.copyWith(selectedRole: role));
    _clearSessionCacheSafely();
  }

  // Метод для обновления данных пользователя в состоянии
  Future<void> updateUser(User user) async {
    state = state.whenData((value) {
      // Сохраняем обновленного пользователя в SharedPreferences
      SharedPreferences.getInstance().then((prefs) {
        prefs.setString('user_data', jsonEncode(user.toJson()));
      });
      // Возвращаем новое состояние, сохраняя выбранную роль
      return value.copyWith(user: user);
    });
  }

  Future<void> _storeAuthData(AuthResponse authResponse) async {
    await ApiService.saveToken(authResponse.token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_data', jsonEncode(authResponse.user.toJson()));
  }

  Future<void> register(
    String? email,
    String password,
    String firstName,
    String lastName,
    List<String> roles,
    String? phone,
    String? gender,
    DateTime? dateOfBirth,
  ) async {
    state = const AsyncValue.loading();
    try {
      final authResponse = await ApiService.register(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        roles: roles,
        phone: phone,
        gender: gender,
        dateOfBirth: dateOfBirth,
      );
      await _storeAuthData(authResponse);

      Role? selectedRole;
      if (authResponse.user.roles.length == 1) {
        selectedRole = authResponse.user.roles.first;
      }

      state = AsyncValue.data(
        AuthState(user: authResponse.user, selectedRole: selectedRole),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// 3. Провайдер теперь предоставляет AsyncValue<AuthState>
final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<AuthState>>(
  (ref) => AuthNotifier(ref),
);

/// Последняя ошибка входа; сбрасывается после успешного входа.
final loginErrorProvider = StateProvider<String?>((ref) => null);

/// Число неудачных попыток входа в текущей сессии приложения.
final loginFailedAttemptsProvider = StateProvider<int>((ref) => 0);

/// Идёт запрос входа; нужен для индикатора на кнопке, не ломая форму.
final loginInProgressProvider = StateProvider<bool>((ref) => false);
