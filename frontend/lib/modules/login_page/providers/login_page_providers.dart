import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

/// Публичные данные страницы входа. Ошибка не блокирует форму:
/// экран входа показывает градиент с логотипом.
final publicLoginPageProvider = FutureProvider.autoDispose<PublicLoginPageData>(
  (ref) => ApiService.getPublicLoginPage(),
);

/// Настройки и активные группы для админского экрана.
final loginPageAdminProvider = FutureProvider.autoDispose<LoginPageAdminData>(
  (ref) => ApiService.getAdminLoginPage(),
);
