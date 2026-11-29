import 'base_api.dart';

/// Описание права в матрице.
class PermissionInfo {
  const PermissionInfo({
    required this.code,
    required this.title,
    required this.group,
    this.resource,
    this.resourceTitle,
    this.action,
    this.actionTitle,
    this.isCatalog = false,
    this.description,
  });

  final String code;
  final String title;
  final String group;
  final String? description;

  /// Код сущности (`clients`, `catalog.work_schedule`).
  final String? resource;

  /// Русское название сущности.
  final String? resourceTitle;

  /// Код действия (`view`, `create`, `edit`, `archive`).
  final String? action;

  /// Подпись действия.
  final String? actionTitle;

  /// Сущность — справочник.
  final bool isCatalog;

  String get resourceCode =>
      resource ?? code.substring(0, code.lastIndexOf('.'));

  String get resourceTitleText => resourceTitle ?? _titleParts().$1;

  String get actionTitleText => actionTitle ?? _titleParts().$2;

  (String, String) _titleParts() {
    final parts = title.split(' — ');
    if (parts.length == 2) return (parts.first, parts.last);
    return (title, '');
  }

  factory PermissionInfo.fromJson(Map<String, dynamic> json) {
    final code = json['code'] as String;
    return PermissionInfo(
      code: code,
      title: json['title'] as String,
      group: json['group'] as String,
      resource: json['resource'] as String?,
      resourceTitle: json['resourceTitle'] as String?,
      action: json['action'] as String?,
      actionTitle: json['actionTitle'] as String?,
      isCatalog: json['isCatalog'] as bool? ?? code.startsWith('catalog.'),
      description: json['description'] as String?,
    );
  }
}

/// Сущность со своими правами — строка списка на экране.
class PermissionResource {
  const PermissionResource({
    required this.code,
    required this.title,
    required this.group,
    required this.permissions,
    required this.isCatalog,
  });

  final String code;
  final String title;
  final String group;
  final List<PermissionInfo> permissions;
  final bool isCatalog;

  PermissionInfo? byAction(String action) {
    for (final permission in permissions) {
      if (permission.action == action ||
          permission.code.endsWith('.$action')) {
        return permission;
      }
    }
    return null;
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
    this.fixed = const {},
  });

  final List<RoleInfo> roles;
  final List<PermissionInfo> permissions;

  /// Разрешённые права по роли; отсутствующее право считается запрещённым.
  final Map<String, Map<String, bool>> grants;

  /// Фиксированные права ролей вне матрицы (исполнитель, клиент).
  final Map<String, Set<String>> fixed;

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

  /// Сущности в порядке, заданном сервером.
  List<PermissionResource> get resources {
    final byCode = <String, List<PermissionInfo>>{};
    for (final permission in permissions) {
      byCode
          .putIfAbsent(permission.resourceCode, () => <PermissionInfo>[])
          .add(permission);
    }
    return [
      for (final entry in byCode.entries)
        PermissionResource(
          code: entry.key,
          title: entry.value.first.resourceTitleText,
          group: entry.value.first.group,
          permissions: entry.value,
          isCatalog: entry.value.first.isCatalog,
        ),
    ];
  }

  List<PermissionResource> resourcesOf(String group) {
    return resources.where((resource) => resource.group == group).toList();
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

    final rawFixed = json['fixed'] as Map<String, dynamic>? ?? const {};
    final fixed = <String, Set<String>>{
      for (final entry in rawFixed.entries)
        entry.key: (entry.value as List<dynamic>)
            .map((item) => item.toString())
            .toSet(),
    };

    return PermissionMatrix(
      roles: roles,
      permissions: permissions,
      grants: grants,
      fixed: fixed,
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

  /// Полный сброс матрицы к стартовым правам из кода.
  Future<void> resetMatrix() async {
    await delete('/api/permissions/matrix');
  }

  /// Снимает все личные права пользователя — остаются права ролей.
  Future<void> resetUserOverrides(String userId) async {
    await delete('/api/users/$userId/permissions');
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
