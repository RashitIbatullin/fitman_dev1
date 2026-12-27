import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/permissions/repositories/permission_repository.dart';
import 'package:fitman_backend/modules/permissions/services/permission_seeder.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_backend/security/permission_catalog.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:uuid/uuid.dart';

/// Матрица прав для экрана администратора.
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
  final Map<String, Set<String>> grants;

  /// Фиксированные права ролей вне матрицы (исполнитель, клиент).
  final Map<String, Set<String>> fixed;

  Map<String, Object?> toJson() => {
        'roles': roles.map((role) => role.toJson()).toList(),
        'permissions':
            permissions.map((permission) => permission.toJson()).toList(),
        'grants': {
          for (final role in roles)
            role.name: {
              for (final permission in permissions)
                permission.code: grants[role.name]?.contains(permission.code) ??
                    false,
            },
        },
        'fixed': {
          for (final entry in fixed.entries)
            entry.key: (entry.value.toList()..sort()),
        },
      };
}

/// Права пользователя: из ролей, персональные исключения и итог.
class UserPermissionView {
  const UserPermissionView({
    required this.userId,
    required this.roles,
    required this.rolePermissions,
    required this.overrides,
    required this.effective,
  });

  final String userId;
  final Set<String> roles;
  final Set<String> rolePermissions;
  final List<UserPermissionOverrideRow> overrides;
  final Set<String> effective;

  Map<String, Object?> toJson() => {
        'userId': userId,
        'roles': roles.toList(),
        'rolePermissions': rolePermissions.toList()..sort(),
        'effective': effective.toList()..sort(),
        'overrides': overrides
            .map((row) => {
                  'permission': row.permission,
                  'allowed': row.allowed,
                  'reason': row.reason,
                })
            .toList(),
      };
}

/// Результат общего сброса матрицы к стартовым правам.
class PermissionResetResult {
  const PermissionResetResult({
    required this.roleChanges,
    required this.overridesRemoved,
  });

  final int roleChanges;
  final int overridesRemoved;

  Map<String, Object?> toJson() => {
        'roleChanges': roleChanges,
        'overridesRemoved': overridesRemoved,
      };
}

/// Разрешение прав из БД-матрицы с кэшем и откатом на AccessPolicy.
///
/// Fallback нужен на время перехода и при недоступности БД: поведение
/// не должно меняться незаметно для сотрудников.
class PermissionService {
  PermissionService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final PermissionRepository _repository;
  final Database _database;
  final AuditService _auditService;

  Map<String, Set<String>>? _roleAllowed;
  final Map<String, Map<String, bool>> _overrideCache = {};
  bool _fallback = false;

  /// Итоговый набор прав пользователя.
  Future<Set<String>> effectivePermissions(User user) async {
    final roles = user.roles.map((role) => role.name).toSet();
    final matrix = await _roleMatrix();
    final overrides = await _overridesFor(user.id);

    if (_fallback) {
      final base = AccessPolicy.permissionsForRoles(roles);
      _applyOverrides(base, overrides);
      return base;
    }

    final result = <String>{};
    for (final role in roles) {
      if (RoleCatalog.isStaff(role)) {
        result.addAll(matrix[role] ?? const <String>{});
      }
    }
    // Исполнитель и клиент в матрицу не входят: их права фиксированы.
    result.addAll(AccessPolicy.fixedPermissionsForRoles(roles));
    _applyOverrides(result, overrides);
    return result;
  }

  Future<bool> allows(User user, String permission) async {
    // Полный администратор проходит без обращения к матрице.
    if (AccessPolicy.isAdmin(user)) {
      return true;
    }
    final permissions = await effectivePermissions(user);
    return permissions.contains(permission);
  }

  /// Матрица «роль × право» для экрана. В матрице только сотрудники.
  Future<PermissionMatrix> getMatrix() async {
    final matrix = await _roleMatrix();
    final grants = <String, Set<String>>{};
    for (final role in RoleCatalog.staff) {
      final fromDb = matrix[role.name] ?? const <String>{};
      grants[role.name] = _fallback
          ? AccessPolicy.permissionsForRoles({role.name})
          : fromDb;
    }
    return PermissionMatrix(
      roles: RoleCatalog.staff,
      permissions: PermissionCatalog.all,
      grants: grants,
      fixed: {
        'executor': AccessPolicy.fixedPermissionsForRoles({'executor'}),
        'client': AccessPolicy.fixedPermissionsForRoles({'client'}),
      },
    );
  }

  /// Права пользователя с расшифровкой источников.
  Future<UserPermissionView> getUserPermissions(String userId) async {
    await _requireUser(userId);
    final roles = await _rolesOf(userId);
    final matrix = await _roleMatrix();
    final overrideRows = await _repository.getOverridesForUser(userId);
    final overrides = <String, bool>{
      for (final row in overrideRows) row.permission: row.allowed,
    };

    final rolePermissions = <String>{};
    for (final role in roles) {
      if (RoleCatalog.isStaff(role)) {
        rolePermissions.addAll(matrix[role] ?? const <String>{});
      }
    }
    rolePermissions.addAll(AccessPolicy.fixedPermissionsForRoles(roles));
    if (_fallback) {
      for (final role in roles) {
        if (RoleCatalog.isStaff(role)) {
          rolePermissions.addAll(AccessPolicy.permissionsForRoles({role}));
        }
      }
    }

    final effective = <String>{...rolePermissions};
    _applyOverrides(effective, overrides);

    return UserPermissionView(
      userId: userId,
      roles: roles,
      rolePermissions: rolePermissions,
      overrides: overrideRows,
      effective: effective,
    );
  }

  /// Меняет право роли; аудит пишется в той же транзакции.
  Future<RolePermissionRow> setRolePermission({
    required String roleName,
    required String permission,
    required bool allowed,
    required AuditContext audit,
  }) async {
    _validateRole(roleName);
    _validatePermission(permission);

    // Пустая матрица означает первый запуск: переносим политику из кода.
    await _roleMatrix();
    final needsSeed = _fallback;

    return _database.runTx((session) async {
      if (needsSeed) {
        await _seedDefaults(session, audit);
      }

      final before = await _repository.getAllRolePermissions(session: session);
      RolePermissionRow? old;
      for (final row in before) {
        if (row.roleName == roleName && row.permission == permission) {
          old = row;
          break;
        }
      }

      final saved = await _repository.upsertRolePermission(
        roleName: roleName,
        permission: permission,
        allowed: allowed,
        updatedBy: audit.actorId,
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'role_permissions',
        rowPk: saved.id,
        action: old == null ? 'INSERT' : 'UPDATE',
        context: audit,
        oldValues: old == null
            ? null
            : {
                'role_name': old.roleName,
                'permission': old.permission,
                'allowed': old.allowed,
              },
        newValues: {
          'role_name': saved.roleName,
          'permission': saved.permission,
          'allowed': saved.allowed,
        },
      );

      _logChange(
        'Право роли изменено',
        'role_permissions',
        saved.id,
        audit,
      );
      invalidate();
      return saved;
    });
  }

  /// Выдаёт или отзывает персональное право; аудит — в транзакции.
  Future<UserPermissionOverrideRow> setUserOverride({
    required String userId,
    required String permission,
    required bool allowed,
    String? reason,
    required AuditContext audit,
  }) {
    _validatePermission(permission);

    return _database.runTx((session) async {
      // Сотрудникам доступны любые персональные права; клиенту можно
      // выдать только изменение и удаление записей учёта калорий.
      await _ensureCanSetOverride(userId, permission, session);

      final before = await _repository.getOverridesForUser(
        userId,
        session: session,
      );
      UserPermissionOverrideRow? old;
      for (final row in before) {
        if (row.permission == permission) {
          old = row;
          break;
        }
      }

      final saved = await _repository.upsertOverride(
        userId: userId,
        permission: permission,
        allowed: allowed,
        updatedBy: audit.actorId,
        reason: reason,
        session: session,
      );

      await _auditService.record(
        session: session,
        tableName: 'user_permission_overrides',
        rowPk: saved.id,
        action: old == null ? 'INSERT' : 'UPDATE',
        context: audit,
        oldValues: old == null
            ? null
            : {
                'user_id': old.userId,
                'permission': old.permission,
                'allowed': old.allowed,
                'reason': old.reason,
              },
        newValues: {
          'user_id': saved.userId,
          'permission': saved.permission,
          'allowed': saved.allowed,
          'reason': saved.reason,
        },
      );

      _logChange(
        'Персональное право изменено',
        'user_permission_overrides',
        saved.id,
        audit,
      );
      _overrideCache.remove(userId);
      return saved;
    });
  }

  /// Удаляет персональное исключение и возвращает прежнюю строку.
  Future<UserPermissionOverrideRow?> removeUserOverride({
    required String userId,
    required String permission,
    required AuditContext audit,
  }) {
    _validatePermission(permission);

    return _database.runTx((session) async {
      final removed = await _repository.deleteOverride(
        userId,
        permission,
        session: session,
      );
      if (removed == null) {
        return null;
      }

      await _auditService.record(
        session: session,
        tableName: 'user_permission_overrides',
        rowPk: removed.id,
        action: 'DELETE',
        context: audit,
        oldValues: {
          'user_id': removed.userId,
          'permission': removed.permission,
          'allowed': removed.allowed,
          'reason': removed.reason,
        },
      );

      _logChange(
        'Персональное право удалено',
        'user_permission_overrides',
        removed.id,
        audit,
      );
      _overrideCache.remove(userId);
      return removed;
    });
  }

  /// Сбрасывает матрицу к исходным правам из `AccessPolicy`.
  ///
  /// Возвращает всё к первоначальному состоянию: права всех ролей
  /// приводятся к значениям из кода, строки ролей вне матрицы удаляются,
  /// личные права всех сотрудников стираются. Меняется вся матрица сразу,
  /// поэтому в аудит пишется одна запись `RESET` со сводкой изменений.
  Future<PermissionResetResult> resetToDefaults({
    required AuditContext audit,
  }) async {
    return _database.runTx((session) async {
      final rows = await _repository.getAllRolePermissions(session: session);
      final byRole = <String, List<RolePermissionRow>>{};
      for (final row in rows) {
        byRole.putIfAbsent(row.roleName, () => <RolePermissionRow>[]).add(row);
      }

      var roleChanges = 0;
      var removedOverrides = 0;

      for (final role in RoleCatalog.staff) {
        final desired = <String>{
          for (final entry in AccessPolicy.defaultsForRole(role.name).entries)
            for (final action in entry.value) '${entry.key}.${action.name}',
        };
        final current = {
          for (final row in byRole[role.name] ?? const <RolePermissionRow>[])
            row.permission: row,
        };

        for (final permission in desired) {
          final existing = current[permission];
          if (existing != null && existing.allowed) continue;

          await _repository.upsertRolePermission(
            roleName: role.name,
            permission: permission,
            allowed: true,
            updatedBy: audit.actorId,
            session: session,
          );
          roleChanges++;
        }

        for (final row in current.values) {
          if (desired.contains(row.permission)) continue;
          final removed = await _repository.deleteRolePermission(
            row.roleName,
            row.permission,
            session: session,
          );
          if (removed != null) roleChanges++;
        }
      }

      // Роли вне матрицы (исполнитель, клиент) не должны иметь строк.
      for (final entry in byRole.entries) {
        if (RoleCatalog.isStaff(entry.key)) continue;
        for (final row in entry.value) {
          final removed = await _repository.deleteRolePermission(
            row.roleName,
            row.permission,
            session: session,
          );
          if (removed != null) roleChanges++;
        }
      }

      final overrides = await _repository.getAllOverrides(session: session);
      for (final row in overrides) {
        final removed = await _repository.deleteOverride(
          row.userId,
          row.permission,
          session: session,
        );
        if (removed != null) removedOverrides++;
      }

      _roleAllowed = null;
      _overrideCache.clear();
      _fallback = false;

      await _auditService.record(
        session: session,
        tableName: 'permission_matrix',
        rowPk: const Uuid().v4(),
        action: 'RESET',
        context: audit,
        reason: 'Общий сброс к исходным правам',
        newValues: {
          'role_changes': roleChanges,
          'overrides_removed': removedOverrides,
        },
      );

      _logChange(
        'Матрица прав сброшена к исходным',
        'permission_matrix',
        'reset',
        audit,
      );

      return PermissionResetResult(
        roleChanges: roleChanges,
        overridesRemoved: removedOverrides,
      );
    });
  }

  /// Снимает все личные исключения пользователя — остаются права ролей.
  Future<int> resetUserOverrides({
    required String userId,
    required AuditContext audit,
  }) async {
    return _database.runTx((session) async {
      await _ensureUser(userId, session);
      final rows = await _repository.getOverridesForUser(
        userId,
        session: session,
      );

      var removed = 0;
      for (final row in rows) {
        final deleted = await _repository.deleteOverride(
          userId,
          row.permission,
          session: session,
        );
        if (deleted == null) continue;
        await _auditService.record(
          session: session,
          tableName: 'user_permission_overrides',
          rowPk: deleted.id,
          action: 'DELETE',
          context: audit,
          oldValues: {
            'user_id': deleted.userId,
            'permission': deleted.permission,
            'allowed': deleted.allowed,
            'reason': deleted.reason,
          },
        );
        removed++;
      }

      _overrideCache.remove(userId);
      return removed;
    });
  }

  /// Сбрасывает кэш после изменения матрицы.
  void invalidate() {
    _roleAllowed = null;
    _overrideCache.clear();
  }

  Future<Map<String, Set<String>>> _roleMatrix() async {
    final cached = _roleAllowed;
    if (cached != null) {
      return cached;
    }

    try {
      final rows = await _repository.getAllRolePermissions();
      final matrix = <String, Set<String>>{};
      for (final row in rows) {
        if (!row.allowed) continue;
        matrix.putIfAbsent(row.roleName, () => <String>{}).add(row.permission);
      }
      _fallback = rows.isEmpty;
      if (_fallback) {
        appLog.warning(
          'Матрица прав пуста — используется AccessPolicy из кода',
        );
      }
      _roleAllowed = matrix;
      return matrix;
    } catch (error, stackTrace) {
      appLog.error(
        'Не удалось прочитать матрицу прав — используется AccessPolicy',
        error: error,
        stackTrace: stackTrace,
      );
      _fallback = true;
      final empty = <String, Set<String>>{};
      _roleAllowed = empty;
      return empty;
    }
  }

  Future<Map<String, bool>> _overridesFor(String userId) async {
    final cached = _overrideCache[userId];
    if (cached != null) {
      return cached;
    }

    try {
      final rows = await _repository.getOverridesForUser(userId);
      final overrides = <String, bool>{
        for (final row in rows) row.permission: row.allowed,
      };
      _overrideCache[userId] = overrides;
      return overrides;
    } catch (error, stackTrace) {
      appLog.error(
        'Не удалось прочитать персональные права',
        error: error,
        stackTrace: stackTrace,
      );
      return const <String, bool>{};
    }
  }

  /// Первый запуск на пустой таблице: переносим политику из кода в БД.
  ///
  /// Заполняются только роли сотрудников: исполнитель и клиент в матрицу
  /// не входят, их права заданы кодом. Тот же сидер использует
  /// `bin/migrate.dart` после создания таблиц.
  Future<void> _seedDefaults(Session session, AuditContext audit) async {
    await PermissionSeeder(_repository).seed(
      session,
      updatedBy: audit.actorId,
    );
    _fallback = false;
  }

  Future<Set<String>> _rolesOf(String userId) async {
    final conn = await _database.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT r.name
        FROM user_roles ur
        JOIN roles r ON r.id = ur.role_id
        WHERE ur.user_id = CAST(@userId AS uuid)
      '''),
      parameters: {'userId': userId},
    );
    return result.map((row) => row[0] as String).toSet();
  }

  Future<void> _requireUser(String userId) async {
    final conn = await _database.connection;
    final result = await conn.execute(
      Sql.named('SELECT 1 FROM users WHERE id = CAST(@userId AS uuid)'),
      parameters: {'userId': userId},
    );
    if (result.isEmpty) {
      throw const NotFoundException('Пользователь не найден');
    }
  }

  Future<void> _ensureUser(String userId, Session session) async {
    final result = await session.execute(
      Sql.named('SELECT 1 FROM users WHERE id = CAST(@userId AS uuid)'),
      parameters: {'userId': userId},
    );
    if (result.isEmpty) {
      throw const NotFoundException('Пользователь не найден');
    }
  }

  /// Проверяет, что пользователю можно выдать или отозвать это право.
  Future<void> _ensureCanSetOverride(
    String userId,
    String permission,
    Session session,
  ) async {
    await _ensureUser(userId, session);
    final result = await session.execute(
      Sql.named('''
        SELECT r.name
        FROM user_roles ur
        JOIN roles r ON r.id = ur.role_id
        WHERE ur.user_id = CAST(@userId AS uuid)
      '''),
      parameters: {'userId': userId},
    );
    final roles = result.map((row) => row[0] as String).toSet();
    if (roles.any(RoleCatalog.isStaff)) {
      return;
    }
    if (roles.contains('client') &&
        AccessPolicy.clientPersonalPermissions.contains(permission)) {
      return;
    }
    if (roles.contains('client')) {
      throw const ValidationException(
        'Клиенту можно разрешить только изменение и удаление записей учёта калорий',
      );
    }
    throw const ValidationException(
      'Личные права недоступны для этой роли',
    );
  }

  void _applyOverrides(Set<String> target, Map<String, bool> overrides) {
    for (final entry in overrides.entries) {
      if (entry.value) {
        target.add(entry.key);
      } else {
        target.remove(entry.key);
      }
    }
  }

  void _validateRole(String roleName) {
    // Матрица настраивает только сотрудников: исполнитель и клиент
    // работают по фиксированным правам.
    if (!RoleCatalog.staffNames.contains(roleName)) {
      throw const ValidationException('Роль не участвует в матрице прав');
    }
  }

  void _validatePermission(String permission) {
    if (!PermissionCatalog.codes.contains(permission)) {
      throw const ValidationException('Неизвестное право');
    }
  }

  void _logChange(
    String message,
    String entity,
    String entityId,
    AuditContext audit,
  ) {
    appLog.info(
      message,
      fields: {
        'entity': entity,
        'entity_id': entityId,
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
  }
}
