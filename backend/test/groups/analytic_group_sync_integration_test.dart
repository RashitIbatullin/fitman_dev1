import 'dart:io';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/services/group_sync_service.dart';
import 'package:fitman_common/modules/groups/group_condition.model.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

/// SQL-расчёт новых критериев аналитических групп на реальной БД.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  late Database database;
  late GroupSyncService service;
  late String firstClientId;
  late String companyId;

  setUpAll(() async {
    if (!enabled) return;
    database = Database();
    final connection = await database.connection;
    service = GroupSyncService(database);
    final clients = await connection.execute(
      Sql.named('''
        SELECT u.id
        FROM users u
        WHERE u.archived_at IS NULL
          AND EXISTS (
            SELECT 1 FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id AND r.name = 'client'
          )
        ORDER BY u.id
        LIMIT 1
      '''),
    );
    firstClientId = clients[0][0].toString();
    final inserted = await connection.execute(
      Sql.named('''
        INSERT INTO partner_companies (name, description)
        VALUES (@name, 'Временная компания теста')
        RETURNING id
      '''),
      parameters: {'name': 'Тест аналитических групп $suffix'},
    );
    companyId = inserted.first[0].toString();
    await connection.execute(
      Sql.named('''
        INSERT INTO partner_company_clients (
          partner_company_id, client_id
        ) VALUES (CAST(@companyId AS uuid), CAST(@clientId AS uuid))
      '''),
      parameters: {'companyId': companyId, 'clientId': firstClientId},
    );
  });

  tearDownAll(() async {
    if (!enabled) return;
    final connection = await database.connection;
    await connection.execute(
      Sql.named('DELETE FROM partner_companies WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': companyId},
    );
    await database.disconnect();
  });

  test('SQL находит клиентов компании-партнёра', () async {
    final ids = await service.resolveClients(const [
      GroupCondition(
        field: 'partner_company',
        operator: 'equals',
        value: 'any',
      ),
    ]);
    expect(ids, contains(firstClientId));
  }, skip: enabled ? null : 'Нужна БД: RUN_DB_TESTS=true');

  test('SQL считает посещения за период', () async {
    final ids = await service.resolveClients(const [
      GroupCondition(
        field: 'visits_count',
        operator: 'greater_than',
        value: '0',
        periodDays: 3650,
      ),
    ]);
    expect(ids, isNotEmpty);
  }, skip: enabled ? null : 'Нужна БД: RUN_DB_TESTS=true');
}
