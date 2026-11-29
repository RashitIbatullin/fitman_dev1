import 'package:fitman_backend/modules/permissions/repositories/permission_repository.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_backend/security/permission_catalog.dart';
import 'package:postgres/postgres.dart';

/// Стартовое заполнение матрицы прав из `AccessPolicy`.
///
/// Единственный источник стартовых прав — код, поэтому SQL-сид не нужен.
/// Заполнение идёт в переданной транзакции: миграции вызывают его после
/// создания таблиц, а `PermissionService` — при первом изменении матрицы.
class PermissionSeeder {
  const PermissionSeeder(this._repository);

  final PermissionRepository _repository;

  /// Пишет права всех ролей сотрудников; возвращает число записей.
  Future<int> seed(Session session, {String? updatedBy}) async {
    var count = 0;
    for (final role in RoleCatalog.staff) {
      final defaults = AccessPolicy.defaultsForRole(role.name);
      for (final entry in defaults.entries) {
        for (final action in entry.value) {
          await _repository.upsertRolePermission(
            roleName: role.name,
            permission: '${entry.key}.${action.name}',
            allowed: true,
            updatedBy: updatedBy,
            session: session,
          );
          count++;
        }
      }
    }
    return count;
  }
}
