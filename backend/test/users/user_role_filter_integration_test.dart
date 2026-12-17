import 'dart:io';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/users/repositories/user_repository.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Проверка специального фильтра `role=staff`: сотрудники — это все роли,
/// кроме клиента. Требуется тестовая БД с актуальной схемой.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/users/user_role_filter_integration_test.dart';

  group('UserRepository: фильтр сотрудников', skip: skipReason, () {
    late Connection connection;
    late UserRepository repository;
    late String clientId;
    late String staffId;
    late String managerId;
    late String slotId;
    final uuid = const Uuid();
    final suffix = DateTime.now().microsecondsSinceEpoch.toString();

    Future<String> roleId(String name) async {
      final rows = await connection.execute(
        Sql.named('SELECT id FROM roles WHERE name = @name LIMIT 1'),
        parameters: {'name': name},
      );
      if (rows.isEmpty) {
        final inserted = await connection.execute(
          Sql.named('''
              INSERT INTO roles (name, title)
              VALUES (@name, @title)
              RETURNING id
            '''),
          parameters: {'name': name, 'title': name},
        );
        return inserted.first[0].toString();
      }
      return rows.first[0].toString();
    }

    Future<String> createUser({
      required String email,
      required String phone,
      required String roleName,
    }) async {
      final id = uuid.v4();
      await connection.execute(
        Sql.named('''
            INSERT INTO users (
              id, password_hash, phone, email, first_name, last_name
            ) VALUES (@id, 'test-hash', @phone, @email, 'Тест', 'Фильтр')
          '''),
        parameters: {'id': id, 'phone': phone, 'email': email},
      );
      await connection.execute(
        Sql.named('''
            INSERT INTO user_roles (user_id, role_id)
            VALUES (CAST(@userId AS uuid), CAST(@roleId AS uuid))
          '''),
        parameters: {'userId': id, 'roleId': await roleId(roleName)},
      );
      return id;
    }

    setUpAll(() async {
      connection = await Connection.open(
        Endpoint(
          host: Platform.environment['TEST_DB_HOST'] ?? '127.0.0.1',
          port:
              int.tryParse(Platform.environment['TEST_DB_PORT'] ?? '') ?? 5432,
          database:
              Platform.environment['TEST_DB_NAME'] ?? 'fitman_schedule_test',
          username: Platform.environment['TEST_DB_USER'] ?? 'postgres',
          password: Platform.environment['TEST_DB_PASS'] ?? 'postgres',
        ),
        settings: ConnectionSettings(sslMode: SslMode.disable),
      );
      repository = UserRepositoryImpl(_TestDatabase(connection));
      clientId = await createUser(
        email: 'filter-client-$suffix@example.com',
        phone: '+7998$suffix',
        roleName: 'client',
      );
      staffId = await createUser(
        email: 'filter-staff-$suffix@example.com',
        phone: '+7997$suffix',
        roleName: 'trainer',
      );
      managerId = await createUser(
        email: 'filter-manager-$suffix@example.com',
        phone: '+7996$suffix',
        roleName: 'manager',
      );
      await connection.execute(
        Sql.named('''
            INSERT INTO manager_clients (manager_id, client_id)
            VALUES (CAST(@managerId AS uuid), CAST(@clientId AS uuid))
          '''),
        parameters: {'managerId': managerId, 'clientId': clientId},
      );
      slotId = uuid.v4();
      await connection.execute(
        Sql.named('''
            INSERT INTO training_slots (
              id, format, trainer_id, venue_type,
              capacity_min, capacity_max, duration_minutes
            ) VALUES (
              CAST(@id AS uuid), 1, CAST(@trainerId AS uuid), 1, 1, 1, 60
            )
          '''),
        parameters: {'id': slotId, 'trainerId': staffId},
      );
      await connection.execute(
        Sql.named('''
            INSERT INTO training_slot_bookings (slot_id, client_id, status)
            VALUES (CAST(@slotId AS uuid), CAST(@clientId AS uuid), 0)
          '''),
        parameters: {'slotId': slotId, 'clientId': clientId},
      );
    });

    tearDownAll(() async {
      await connection.execute(
        Sql.named('DELETE FROM training_slots WHERE id = CAST(@slot AS uuid)'),
        parameters: {'slot': slotId},
      );
      await connection.execute(
        Sql.named(
          'DELETE FROM manager_clients '
          'WHERE manager_id = CAST(@manager AS uuid)',
        ),
        parameters: {'manager': managerId},
      );
      await connection.execute(
        Sql.named(
          'DELETE FROM users WHERE id IN '
          '(CAST(@client AS uuid), CAST(@staff AS uuid), '
          'CAST(@manager AS uuid))',
        ),
        parameters: {
          'client': clientId,
          'staff': staffId,
          'manager': managerId,
        },
      );
      await connection.close();
    });

    test('staff включает тренера и не включает клиента', () async {
      final users = await repository.getAllUsers(
        role: 'staff',
        isArchived: false,
      );
      final ids = users.map((user) => user.id).toSet();
      expect(ids, contains(staffId));
      expect(ids, isNot(contains(clientId)));
    });

    test('client включает клиента и не включает тренера', () async {
      final users = await repository.getAllUsers(
        role: 'client',
        isArchived: false,
      );
      final ids = users.map((user) => user.id).toSet();
      expect(ids, contains(clientId));
      expect(ids, isNot(contains(staffId)));
    });

    test('managerId оставляет только назначенного менеджеру клиента', () async {
      final users = await repository.getAllUsers(
        role: 'client',
        isArchived: false,
        managerId: managerId,
      );
      final ids = users.map((user) => user.id).toSet();
      expect(ids, contains(clientId));
      expect(ids, isNot(contains(staffId)));
    });

    test('trainerId оставляет клиента, записанного на слот тренера', () async {
      final users = await repository.getAllUsers(
        role: 'client',
        isArchived: false,
        trainerId: staffId,
      );
      final ids = users.map((user) => user.id).toSet();
      expect(ids, contains(clientId));
    });
  });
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
