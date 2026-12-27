import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/auth_api.dart';
import '../../../services/api/permissions_api.dart';

/// API матрицы прав.
final permissionsApiProvider = Provider<PermissionApiService>(
  (ref) => PermissionApiService(),
);

/// Матрица «роль × право» с возможностью переключения.
final permissionMatrixProvider =
    AsyncNotifierProvider<PermissionMatrixNotifier, PermissionMatrix>(
  PermissionMatrixNotifier.new,
);

class PermissionMatrixNotifier extends AsyncNotifier<PermissionMatrix> {
  @override
  Future<PermissionMatrix> build() {
    return ref.read(permissionsApiProvider).getMatrix();
  }

  /// Переключает право роли и перечитывает матрицу.
  Future<void> toggle({
    required String role,
    required String permission,
    required bool allowed,
  }) async {
    final api = ref.read(permissionsApiProvider);
    await api.setRolePermission(
      role: role,
      permission: permission,
      allowed: allowed,
    );
    state = AsyncData(await api.getMatrix());
  }
}

/// Права текущего пользователя (итоговый набор из матрицы и исключений).
final myPermissionsProvider = FutureProvider<Set<String>>((ref) {
  return ref.read(permissionsApiProvider).getMyPermissions();
});

/// Права выбранного пользователя.
final userPermissionsProvider =
    FutureProvider.family<UserPermissionView, String>((ref, userId) {
  return ref.read(permissionsApiProvider).getUserPermissions(userId);
});

/// Пользователи для персональных прав: сотрудники или клиенты.
///
/// Сервер отдаёт только нужную группу, чтобы не загружать всех клиентов
/// при работе с правами сотрудников.
final permissionUsersProvider = FutureProvider.family<List<User>, bool>((
  ref,
  clientsOnly,
) {
  return AuthApiService().getUsers(role: clientsOnly ? 'client' : 'staff');
});
