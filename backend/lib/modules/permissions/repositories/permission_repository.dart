import 'package:fitman_backend/config/database.dart';
import 'package:postgres/postgres.dart';

/// Право роли из `role_permissions`.
class RolePermissionRow {
  const RolePermissionRow({
    required this.id,
    required this.roleName,
    required this.permission,
    required this.allowed,
  });

  final String id;
  final String roleName;
  final String permission;
  final bool allowed;

  factory RolePermissionRow.fromRow(Map<String, dynamic> row) {
    return RolePermissionRow(
      id: row['id'].toString(),
      roleName: row['role_name'] as String,
      permission: row['permission'] as String,
      allowed: row['allowed'] as bool,
    );
  }
}

/// Персональное исключение из `user_permission_overrides`.
class UserPermissionOverrideRow {
  const UserPermissionOverrideRow({
    required this.id,
    required this.userId,
    required this.permission,
    required this.allowed,
    this.reason,
  });

  final String id;
  final String userId;
  final String permission;
  final bool allowed;
  final String? reason;

  factory UserPermissionOverrideRow.fromRow(Map<String, dynamic> row) {
    return UserPermissionOverrideRow(
      id: row['id'].toString(),
      userId: row['user_id'].toString(),
      permission: row['permission'] as String,
      allowed: row['allowed'] as bool,
      reason: row['reason'] as String?,
    );
  }
}

/// Доступ к таблицам матрицы прав.
abstract class PermissionRepository {
  Future<List<RolePermissionRow>> getAllRolePermissions({Session? session});
  Future<RolePermissionRow> upsertRolePermission({
    required String roleName,
    required String permission,
    required bool allowed,
    required String? updatedBy,
    Session? session,
  });
  Future<RolePermissionRow?> deleteRolePermission(
    String roleName,
    String permission, {
    Session? session,
  });
  Future<List<UserPermissionOverrideRow>> getOverridesForUser(
    String userId, {
    Session? session,
  });
  Future<List<UserPermissionOverrideRow>> getAllOverrides({Session? session});
  Future<UserPermissionOverrideRow> upsertOverride({
    required String userId,
    required String permission,
    required bool allowed,
    required String? updatedBy,
    String? reason,
    Session? session,
  });
  Future<UserPermissionOverrideRow?> deleteOverride(
    String userId,
    String permission, {
    Session? session,
  });
}

class PermissionRepositoryImpl implements PermissionRepository {
  PermissionRepositoryImpl(this._db);

  final Database _db;

  @override
  Future<List<RolePermissionRow>> getAllRolePermissions({
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named(
        'SELECT id, role_name, permission, allowed '
        'FROM role_permissions ORDER BY role_name, permission',
      ),
    );
    return result
        .map((row) => RolePermissionRow.fromRow(row.toColumnMap()))
        .toList();
  }

  @override
  Future<RolePermissionRow> upsertRolePermission({
    required String roleName,
    required String permission,
    required bool allowed,
    required String? updatedBy,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO role_permissions (role_name, permission, allowed, updated_by)
        VALUES (@roleName, @permission, @allowed, @updatedBy)
        ON CONFLICT (role_name, permission) DO UPDATE SET
          allowed = EXCLUDED.allowed,
          updated_at = NOW(),
          updated_by = EXCLUDED.updated_by
        RETURNING id, role_name, permission, allowed
      '''),
      parameters: {
        'roleName': roleName,
        'permission': permission,
        'allowed': allowed,
        'updatedBy': updatedBy,
      },
    );
    return RolePermissionRow.fromRow(result.first.toColumnMap());
  }

  @override
  Future<RolePermissionRow?> deleteRolePermission(
    String roleName,
    String permission, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        DELETE FROM role_permissions
        WHERE role_name = @roleName AND permission = @permission
        RETURNING id, role_name, permission, allowed
      '''),
      parameters: {'roleName': roleName, 'permission': permission},
    );
    if (result.isEmpty) {
      return null;
    }
    return RolePermissionRow.fromRow(result.first.toColumnMap());
  }

  @override
  Future<List<UserPermissionOverrideRow>> getOverridesForUser(
    String userId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named(
        'SELECT id, user_id, permission, allowed, reason '
        'FROM user_permission_overrides WHERE user_id = CAST(@userId AS uuid) '
        'ORDER BY permission',
      ),
      parameters: {'userId': userId},
    );
    return result
        .map((row) => UserPermissionOverrideRow.fromRow(row.toColumnMap()))
        .toList();
  }

  @override
  Future<List<UserPermissionOverrideRow>> getAllOverrides({
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named(
        'SELECT id, user_id, permission, allowed, reason '
        'FROM user_permission_overrides ORDER BY user_id, permission',
      ),
    );
    return result
        .map((row) => UserPermissionOverrideRow.fromRow(row.toColumnMap()))
        .toList();
  }

  @override
  Future<UserPermissionOverrideRow> upsertOverride({
    required String userId,
    required String permission,
    required bool allowed,
    required String? updatedBy,
    String? reason,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO user_permission_overrides (
          user_id, permission, allowed, reason, updated_by
        )
        VALUES (
          CAST(@userId AS uuid), @permission, @allowed, @reason,
          CAST(@updatedBy AS uuid)
        )
        ON CONFLICT (user_id, permission) DO UPDATE SET
          allowed = EXCLUDED.allowed,
          reason = EXCLUDED.reason,
          updated_at = NOW(),
          updated_by = EXCLUDED.updated_by
        RETURNING id, user_id, permission, allowed, reason
      '''),
      parameters: {
        'userId': userId,
        'permission': permission,
        'allowed': allowed,
        'reason': reason,
        'updatedBy': updatedBy,
      },
    );
    return UserPermissionOverrideRow.fromRow(result.first.toColumnMap());
  }

  @override
  Future<UserPermissionOverrideRow?> deleteOverride(
    String userId,
    String permission, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        DELETE FROM user_permission_overrides
        WHERE user_id = CAST(@userId AS uuid) AND permission = @permission
        RETURNING id, user_id, permission, allowed, reason
      '''),
      parameters: {'userId': userId, 'permission': permission},
    );
    if (result.isEmpty) {
      return null;
    }
    return UserPermissionOverrideRow.fromRow(result.first.toColumnMap());
  }
}
