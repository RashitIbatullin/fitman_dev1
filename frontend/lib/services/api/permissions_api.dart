import 'base_api.dart';

/// Описание права в матрице.
class PermissionInfo {
  const PermissionInfo({
    required this.code,
    required this.title,
    required this.group,
    this.description,
  });

  final String code;
  final String title;
  final String group;
  final String? description;

  factory PermissionInfo.fromJson(Map<String, dynamic> json) {
    return PermissionInfo(
      code: json['code'] as String,
      title: json['title'] as String,
      group: json['group'] as String,
      description: json['description'] as String?,
    );
  }
}

/// Роль в матрице прав.
class RoleInfo {
  const RoleInfo({required this.name, required this.title});

  final String name;
  final String title;

  factory RoleInfo.fromJson(Map<String, dynamic> json) {
    return RoleInfo(
      name: json['name'] as String,
      title: json['title'] as String,
    );
  }
}

/// Матрица «роль × право».
class PermissionMatrix {
  const PermissionMatrix({
    required this.roles,
    required this.permissions,
    required this.grants,
  });

  final List<RoleInfo> roles;
  final List<PermissionInfo> permissions;

  /// Разрешённые права по роли; отсутствующее право считается запрещённым.
  final Map<String, Map<String, bool>> grants;

  bool allowed(String role, String permission) {
    return grants[role]?[permission] ?? false;
  }

  /// Группы прав в порядке, заданном сервером.
  List<String> get groups {
    final result = <String>[];
    for (final permission in permissions) {
      if (!result.contains(permission.group)) {
        result.add(permission.group);
      }
    }
    return result;
  }

  List<PermissionInfo> permissionsOf(String group) {
    return permissions
        .where((permission) => permission.group == group)
        .toList();
  }

  factory PermissionMatrix.fromJson(Map<String, dynamic> json) {
    final roles = (json['roles'] as List<dynamic>)
        .map((item) => RoleInfo.fromJson(item as Map<String, dynamic>))
        .toList();
    final permissions = (json['permissions'] as List<dynamic>)
        .map((item) => PermissionInfo.fromJson(item as Map<String, dynamic>))
        .toList();
    final rawGrants = json['grants'] as Map<String, dynamic>? ?? const {};

    final grants = <String, Map<String, bool>>{};
    for (final entry in rawGrants.entries) {
      final roleGrants = entry.value as Map<String, dynamic>;
      grants[entry.key] = {
        for (final grant in roleGrants.entries)
          grant.key: grant.value as bool,
      };
    }

    return PermissionMatrix(
      roles: roles,
      permissions: permissions,
      grants: grants,
    );
  }
}

/// Персональное исключение пользователя.
class UserPermissionOverride {
  const UserPermissionOverride({
    required this.permission,
    required this.allowed,
    this.reason,
  });

  final String permission;
  final bool allowed;
  final String? reason;

  factory UserPermissionOverride.fromJson(Map<String, dynamic> json) {
    return UserPermissionOverride(
      permission: json['permission'] as String,
      allowed: json['allowed'] as bool,
      reason: json['reason'] as String?,
    );
  }
}

/// Права пользователя с расшифровкой источников.
class UserPermissionView {
  const UserPermissionView({
    required this.userId,
    required this.roles,
    required this.rolePermissions,
    required this.effective,
    required this.overrides,
  });

  final String userId;
  final List<String> roles;
  final Set<String> rolePermissions;
  final Set<String> effective;
  final List<UserPermissionOverride> overrides;

  UserPermissionOverride? overrideFor(String permission) {
    for (final override in overrides) {
      if (override.permission == permission) return override;
    }
    return null;
  }

  factory UserPermissionView.fromJson(Map<String, dynamic> json) {
    Set<String> toSet(dynamic value) {
      if (value is! List) return <String>{};
      return value.map((item) => item.toString()).toSet();
    }

    return UserPermissionView(
      userId: json['userId'] as String,
      roles: (json['roles'] as List<dynamic>)
          .map((item) => item.toString())
          .toList(),
      rolePermissions: toSet(json['rolePermissions']),
      effective: toSet(json['effective']),
      overrides: (json['overrides'] as List<dynamic>)
          .map((item) =>
              UserPermissionOverride.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Управление матрицей прав (только администратор).
class PermissionApiService extends BaseApiService {
  PermissionApiService({super.client});

  Future<PermissionMatrix> getMatrix() async {
    final data = await get('/api/permissions/matrix');
    return PermissionMatrix.fromJson(data as Map<String, dynamic>);
  }

  Future<void> setRolePermission({
    required String role,
    required String permission,
    required bool allowed,
  }) async {
    await put(
      '/api/permissions/matrix',
      body: {'role': role, 'permission': permission, 'allowed': allowed},
    );
  }

  Future<UserPermissionView> getUserPermissions(String userId) async {
    final data = await get('/api/users/$userId/permissions');
    return UserPermissionView.fromJson(data as Map<String, dynamic>);
  }

  Future<void> setUserOverride({
    required String userId,
    required String permission,
    required bool allowed,
    String? reason,
  }) async {
    await put(
      '/api/users/$userId/permissions/$permission',
      body: {
        'allowed': allowed,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
  }

  Future<void> removeUserOverride({
    required String userId,
    required String permission,
  }) async {
    await delete('/api/users/$userId/permissions/$permission');
  }

  Future<Set<String>> getMyPermissions() async {
    final data = await get('/api/permissions/me') as Map<String, dynamic>;
    final permissions = data['permissions'];
    if (permissions is! List) return <String>{};
    return permissions.map((item) => item.toString()).toSet();
  }
}
