import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/permissions/repositories/permission_repository.dart';
import 'package:fitman_backend/modules/permissions/services/permission_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные тесты матрицы прав на реальной PostgreSQL.
///
/// Проверяют наследование прав ролей, персональные исключения,
/// аудит изменений и откат при сбое записи аудита.
///
/// Запуск:
///   RUN_DB_TESTS=true dart test test/permissions/permission_service_integration_test.dart
///
/// Нужна тестовая БД со схемой ФитСинтез и миграциями (0008_permissions.sql: таблицы матрицы).
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test test/permissions/permission_service_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late PermissionService service;
  late String suffix;
  late String adminId;
  late String trainerId;
  late String clientId;
  late User trainerUser;
  late User adminUser;

  setUpAll(() async {
    if (!enabled) {
      return;
    }
    connection = await Connection.open(
      Endpoint(
        host: Platform.environment['TEST_DB_HOST'] ?? '127.0.0.1',
        port: int.tryParse(Platform.environment['TEST_DB_PORT'] ?? '') ?? 5432,
        database: Platform.environment['TEST_DB_NAME'] ?? 'fitman_test',
        username: Platform.environment['TEST_DB_USER'] ?? 'postgres',
        password: Platform.environment['TEST_DB_PASS'] ?? 'postgres',
      ),
      settings: ConnectionSettings(sslMode: SslMode.disable),
    );

    suffix = DateTime.now().microsecondsSinceEpoch.toString();
    adminId = const Uuid().v4();
    trainerId = const Uuid().v4();
    clientId = const Uuid().v4();

    for (final role in const [
      ('admin', 'Администратор'),
      ('trainer', 'Тренер'),
      ('client', 'Клиент'),
    ]) {
      await connection.execute(
        Sql.named('''
          INSERT INTO roles (name, title)
          VALUES (@name, @title)
          ON CONFLICT (name) DO NOTHING
        '''),
        parameters: {'name': role.$1, 'title': role.$2},
      );
    }

    await _insertUser(connection, adminId, '+7999000$suffix');
    await _insertUser(connection, trainerId, '+7999001$suffix');
    await _insertUser(connection, clientId, '+7999002$suffix');
    await _assignRole(connection, adminId, 'admin');
    await _assignRole(connection, trainerId, 'trainer');
    await _assignRole(connection, clientId, 'client');

    final now = DateTime.now();
    adminUser = User(
      id: adminId,
      email: 'admin-$suffix@example.com',
      passwordHash: 'hash',
      firstName: 'Админ',
      lastName: 'Матрицын',
      roles: [Role(id: 'admin', name: 'admin', title: 'Администратор')],
      createdAt: now,
      updatedAt: now,
    );
    trainerUser = User(
      id: trainerId,
      email: 'trainer-$suffix@example.com',
      passwordHash: 'hash',
      firstName: 'Тренер',
      lastName: 'Матрицын',
      roles: [Role(id: 'trainer', name: 'trainer', title: 'Тренер')],
      createdAt: now,
      updatedAt: now,
    );

    database = _TestDatabase(connection);
  });

  tearDownAll(() async {
    if (!enabled) {
      return;
    }
    await connection.close();
  });

  setUp(() {
    if (!enabled) {
      return;
    }
    service = PermissionService(PermissionRepositoryImpl(database), database);
  });

  group('Матрица прав', skip: skipReason, () {
    test('роль тренера получает права из БД, а не из кода', () async {
      final permissions = await service.effectivePermissions(trainerUser);

      expect(permissions, contains('schedule.edit'));
      expect(permissions, contains('training_groups.view'));
      expect(permissions, isNot(contains('users.create')));
      expect(permissions, isNot(contains('audit.view')));
    });

    test('персональное исключение расширяет и отзывает права', () async {
      final allowAudit = await service.setUserOverride(
        userId: trainerId,
        permission: 'audit.view',
        allowed: true,
        reason: 'Помощь администратору',
        audit: AuditContext(
          actorId: adminId,
          actorRole: 'admin',
          requestId: const Uuid().v4(),
        ),
      );
      expect(allowAudit.allowed, isTrue);

      var permissions = await service.effectivePermissions(trainerUser);
      expect(permissions, contains('audit.view'));

      await service.setUserOverride(
        userId: trainerId,
        permission: 'schedule.edit',
        allowed: false,
        reason: 'Временное ограничение',
        audit: AuditContext(
          actorId: adminId,
          actorRole: 'admin',
          requestId: const Uuid().v4(),
        ),
      );

      permissions = await service.effectivePermissions(trainerUser);
      expect(permissions, isNot(contains('schedule.edit')));

      final view = await service.getUserPermissions(trainerId);
      expect(
        view.overrides.map((row) => row.permission),
        containsAll(['audit.view', 'schedule.edit']),
      );
    });

    test('изменение права роли пишет аудит role_permissions', () async {
      final requestId = const Uuid().v4();
      await service.setRolePermission(
        roleName: 'trainer',
        permission: 'audit.archive',
        allowed: true,
        audit: AuditContext(
          actorId: adminId,
          actorRole: 'admin',
          requestId: requestId,
        ),
      );

      final rows = await _auditRows(connection, requestId);
      expect(rows, hasLength(1));
      expect(rows.first['table_name'], 'role_permissions');
      expect(rows.first['action'], isIn(['INSERT', 'UPDATE']));

      final permissions = await service.effectivePermissions(trainerUser);
      expect(permissions, contains('audit.archive'));
    });

    test('неизвестное право отклоняется без записи аудита', () async {
      final requestId = const Uuid().v4();
      await expectLater(
        service.setRolePermission(
          roleName: 'trainer',
          permission: 'unknown.permission',
          allowed: true,
          audit: AuditContext(
            actorId: adminId,
            actorRole: 'admin',
            requestId: requestId,
          ),
        ),
        throwsA(isA<ValidationException>()),
      );

      expect(await _auditRows(connection, requestId), isEmpty);
    });

    test('сбой аудита откатывает персональное исключение', () async {
      final failing = PermissionService(
        PermissionRepositoryImpl(database),
        database,
        _ThrowingAuditService(),
      );

      await expectLater(
        failing.setUserOverride(
          userId: trainerId,
          permission: 'audit.view',
          allowed: false,
          reason: 'Сбой',
          audit: AuditContext(
            actorId: adminId,
            actorRole: 'admin',
            requestId: const Uuid().v4(),
          ),
        ),
        throwsStateError,
      );

      final rows = await connection.execute(
        Sql.named(
          'SELECT allowed FROM user_permission_overrides '
          'WHERE user_id = CAST(@userId AS uuid) AND permission = @permission',
        ),
        parameters: {'userId': trainerId, 'permission': 'audit.view'},
      );
      expect(rows, hasLength(1));
      expect(rows.first[0], true, reason: 'прежнее значение должно сохраниться');
    });

    test('администратор проходит проверку прав всегда', () async {
      expect(await service.allows(adminUser, 'unknown.but.admin'), isTrue);
    });

    test('личные права настраиваются только сотрудникам', () async {
      await expectLater(
        service.setUserOverride(
          userId: clientId,
          permission: 'services.view',
          allowed: false,
          audit: _auditContext(adminId),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('общий сброс возвращает права ролей и снимает все исключения',
        () async {
      await service.setRolePermission(
        roleName: 'trainer',
        permission: 'audit.view',
        allowed: true,
        audit: _auditContext(adminId),
      );
      await service.setUserOverride(
        userId: trainerId,
        permission: 'schedule.archive',
        allowed: false,
        reason: 'Проверка сброса',
        audit: _auditContext(adminId),
      );

      final resetRequestId = const Uuid().v4();
      final result = await service.resetToDefaults(
        audit: AuditContext(
          actorId: adminId,
          actorRole: 'admin',
          requestId: resetRequestId,
        ),
      );
      expect(result.roleChanges, greaterThan(0));
      expect(result.overridesRemoved, greaterThan(0));

      // Весь сброс — одна запись в аудите.
      final auditRows = await _auditRows(connection, resetRequestId);
      expect(auditRows, hasLength(1));
      expect(auditRows.first['action'], 'RESET');
      expect(auditRows.first['table_name'], 'permission_matrix');

      final permissions = await service.effectivePermissions(trainerUser);
      expect(permissions, contains('schedule.edit'));
      expect(permissions, isNot(contains('audit.view')));

      final overrides = await connection.execute(
        Sql.named(
          'SELECT count(*) FROM user_permission_overrides '
          'WHERE user_id = CAST(@userId AS uuid)',
        ),
        parameters: {'userId': trainerId},
      );
      expect(overrides.first[0], 0);
    });

    test('сброс персональных прав снимает только исключения пользователя',
        () async {
      await service.setUserOverride(
        userId: trainerId,
        permission: 'audit.view',
        allowed: true,
        reason: 'Проверка точечного сброса',
        audit: _auditContext(adminId),
      );

      final removed = await service.resetUserOverrides(
        userId: trainerId,
        audit: _auditContext(adminId),
      );
      expect(removed, 1);

      final permissions = await service.effectivePermissions(trainerUser);
      expect(permissions, isNot(contains('audit.view')));
      expect(permissions, contains('schedule.edit'));
    });
  });
}

AuditContext _auditContext(String actorId) {
  return AuditContext(
    actorId: actorId,
    actorRole: 'admin',
    requestId: const Uuid().v4(),
  );
}

Future<void> _insertUser(
  Connection connection,
  String id,
  String phone,
) async {
  await connection.execute(
    Sql.named('''
      INSERT INTO users (id, password_hash, phone, first_name, last_name)
      VALUES (CAST(@id AS uuid), 'permission-test-hash', @phone, 'Тест', 'Права')
    '''),
    parameters: {'id': id, 'phone': phone},
  );
}

Future<void> _assignRole(
  Connection connection,
  String userId,
  String roleName,
) async {
  await connection.execute(
    Sql.named('''
      INSERT INTO user_roles (user_id, role_id)
      SELECT CAST(@userId AS uuid), id FROM roles WHERE name = @roleName
      ON CONFLICT DO NOTHING
    '''),
    parameters: {'userId': userId, 'roleName': roleName},
  );
}

Future<List<Map<String, dynamic>>> _auditRows(
  Connection connection,
  String requestId,
) async {
  final result = await connection.execute(
    Sql.named(
      'SELECT table_name, action FROM audit_log '
      'WHERE request_id = CAST(@id AS uuid)',
    ),
    parameters: {'id': requestId},
  );
  return result.map((row) => row.toColumnMap()).toList();
}

class _TestDatabase implements Database {
  _TestDatabase(this._connection);

  final Connection _connection;

  @override
  Future<Connection> get connection async => _connection;

  @override
  Future<T> runTx<T>(Future<T> Function(TxSession session) action) {
    return _connection.runTx(action);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('Database.${invocation.memberName}');
  }
}

class _ThrowingAuditService extends AuditService {
  @override
  Future<void> record({
    required Session session,
    required String tableName,
    required String rowPk,
    required String action,
    required AuditContext context,
    Map<String, Object?>? oldValues,
    Map<String, Object?>? newValues,
    String? reason,
  }) async {
    throw StateError('Сбой записи аудита');
  }
}
