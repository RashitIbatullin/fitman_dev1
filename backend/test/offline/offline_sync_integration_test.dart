import 'dart:io';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/offline/services/offline_sync_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграция с PostgreSQL: pull разрешённых данных, идемпотентный push
/// калорий и конфликт версий. Запуск: RUN_DB_TESTS=true dart test ...
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skip = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/offline/offline_sync_integration_test.dart';

  test(
    'pull возвращает разрешённые наборы, push идемпотентен и фиксирует конфликт',
    () async {
      final database = Database();
      final connection = await database.connection;
      final rows = await connection.execute('''
      SELECT u.id, u.first_name, u.last_name, u.middle_name, u.email, u.phone,
             u.date_of_birth, u.gender, u.photo_url,
             r.id AS role_id, r.name AS role_name, r.title AS role_title
        FROM users u
        JOIN user_roles ur ON ur.user_id = u.id AND ur.archived_at IS NULL
        JOIN roles r ON r.id = ur.role_id
       WHERE r.name = 'client'
       ORDER BY u.created_at
       LIMIT 1
    ''');
      expect(rows, isNotEmpty, reason: 'В dev-БД нужен хотя бы один клиент');
      final row = rows.first.toColumnMap();
      final client = User(
        id: row['id'].toString(),
        passwordHash: '',
        firstName: row['first_name']?.toString() ?? '',
        lastName: row['last_name']?.toString() ?? '',
        middleName: row['middle_name']?.toString(),
        email: row['email']?.toString(),
        phone: row['phone']?.toString(),
        dateOfBirth: row['date_of_birth'] is DateTime
            ? row['date_of_birth'] as DateTime
            : null,
        gender: row['gender']?.toString(),
        photoUrl: row['photo_url']?.toString(),
        roles: [
          Role(
            id: row['role_id'].toString(),
            name: row['role_name'].toString(),
            title: row['role_title']?.toString() ?? '',
          ),
        ],
        createdAt: DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
      );
      final service = OfflineSyncService(database: database);
      final suffix = DateTime.now().microsecondsSinceEpoch.toString();
      final calorieId = const Uuid().v4();
      final createKey = const Uuid().v4();
      final updateKey = const Uuid().v4();

      try {
        final pulled = await service.pull(client);
        final datasets = Map<String, dynamic>.from(pulled['datasets'] as Map);
        expect(
          datasets.keys,
          containsAll([
            'schedule',
            'clients',
            'training_plans',
            'measurements',
            'calorie_entries',
            'chats',
            'messages',
            'notifications',
          ]),
        );
        expect(
          (datasets['clients'] as List).any(
            (item) => (item as Map)['id']?.toString() == client.id,
          ),
          isTrue,
        );

        final created = await service.push(client, [
          {
            'client_operation_id': createKey,
            'entity_type': 'calorie_entry',
            'entity_id': calorieId,
            'operation': 'create',
            'base_version': 0,
            'payload': {
              'id': calorieId,
              'user_id': client.id,
              'date': DateTime.now().toUtc().toIso8601String(),
              'training': 'Офлайн-тест $suffix',
              'consumed': 1800,
            },
          },
        ]);
        final createResult = Map<String, dynamic>.from(
          (created['results'] as List).first as Map,
        );
        expect(createResult['status'], 'applied');
        expect(createResult['server_id'], calorieId);
        expect((createResult['server_version'] as num).toInt(), 1);

        final duplicate = await service.push(client, [
          {
            'client_operation_id': createKey,
            'entity_type': 'calorie_entry',
            'entity_id': calorieId,
            'operation': 'create',
            'base_version': 0,
            'payload': {
              'id': calorieId,
              'user_id': client.id,
              'date': DateTime.now().toUtc().toIso8601String(),
              'consumed': 1800,
            },
          },
        ]);
        final duplicateResult = Map<String, dynamic>.from(
          (duplicate['results'] as List).first as Map,
        );
        expect(duplicateResult['status'], 'duplicate');
        expect(duplicateResult['server_version'], 1);
        final count = await connection.execute(
          Sql.named('''
          SELECT COUNT(*)::int FROM calorie_tracking_entries
           WHERE id = CAST(@id AS uuid)
        '''),
          parameters: {'id': calorieId},
        );
        expect((count.first[0] as num).toInt(), 1);

        final conflict = await service.push(client, [
          {
            'client_operation_id': updateKey,
            'entity_type': 'calorie_entry',
            'entity_id': calorieId,
            'operation': 'update',
            'base_version': 0,
            'payload': {
              'id': calorieId,
              'user_id': client.id,
              'consumed': 2100,
            },
          },
        ]);
        final conflictResult = Map<String, dynamic>.from(
          (conflict['results'] as List).first as Map,
        );
        expect(conflictResult['status'], 'conflict');
        expect(conflictResult['server_payload'], isA<Map>());
        final unchanged = await connection.execute(
          Sql.named('''
          SELECT consumed FROM calorie_tracking_entries
           WHERE id = CAST(@id AS uuid)
        '''),
          parameters: {'id': calorieId},
        );
        expect((unchanged.first[0] as num).toInt(), 1800);

        final conflicts = await service.listConflicts(client);
        expect(
          conflicts.any(
            (item) => item['id']?.toString() == conflictResult['id'],
          ),
          isTrue,
        );
      } finally {
        // Чистим только созданные этим тестом данные; audit_log append-only.
        for (final key in [createKey, updateKey]) {
          await connection.execute(
            Sql.named(
              'DELETE FROM offline_sync_operations WHERE client_operation_id = @key',
            ),
            parameters: {'key': key},
          );
        }
        await connection.execute(
          Sql.named(
            "DELETE FROM offline_sync_changes WHERE entity_type = 'calorie_entry' AND entity_id = @id",
          ),
          parameters: {'id': calorieId},
        );
        await connection.execute(
          Sql.named(
            "DELETE FROM offline_entity_versions WHERE entity_type = 'calorie_entry' AND entity_id = @id",
          ),
          parameters: {'id': calorieId},
        );
        await connection.execute(
          Sql.named(
            'DELETE FROM calorie_tracking_entries WHERE id = CAST(@id AS uuid)',
          ),
          parameters: {'id': calorieId},
        );
        await database.disconnect();
      }
    },
    skip: skip,
  );
}
