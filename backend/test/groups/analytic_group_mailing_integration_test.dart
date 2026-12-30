import 'dart:convert';
import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/groups/controllers/analytic_group_controller.dart';
import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

/// Массовая рассылка аналитической группы: уведомление и запись журнала.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();
  final title = 'Тестовая рассылка $suffix';

  late Database database;
  late String clientId;
  late String adminId;
  late String adminFirstName;
  late String adminLastName;
  late String groupId;

  setUpAll(() async {
    if (!enabled) return;
    database = Database();
    final connection = await database.connection;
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
    clientId = clients.first[0].toString();
    final admins = await connection.execute(
      Sql.named('''
        SELECT u.id, u.first_name, u.last_name
        FROM users u
        WHERE EXISTS (
          SELECT 1 FROM user_roles ur
          JOIN roles r ON r.id = ur.role_id
          WHERE ur.user_id = u.id AND r.name = 'admin'
        )
        ORDER BY u.created_at
        LIMIT 1
      '''),
    );
    adminId = admins.first[0].toString();
    adminFirstName = admins.first[1].toString();
    adminLastName = admins.first[2].toString();
    final created = await connection.execute(
      Sql.named('''
        INSERT INTO analytic_groups (
          name, type, is_auto_update, conditions, condition_logic,
          client_ids_cache, created_by, updated_by
        ) VALUES (
          @name, 4, false, '[]'::jsonb, 'all',
          CAST(@clients AS jsonb), CAST(@admin AS uuid), CAST(@admin AS uuid)
        )
        RETURNING id
      '''),
      parameters: {
        'name': 'Тест рассылки $suffix',
        'clients': jsonEncode([clientId]),
        'admin': adminId,
      },
    );
    groupId = created.first[0].toString();
  });

  tearDownAll(() async {
    if (!enabled) return;
    final connection = await database.connection;
    await connection.execute(
      Sql.named('''
        DELETE FROM notifications
        WHERE user_id = CAST(@userId AS uuid) AND title = @title
      '''),
      parameters: {'userId': clientId, 'title': title},
    );
    await connection.execute(
      Sql.named('DELETE FROM analytic_groups WHERE id = CAST(@id AS uuid)'),
      parameters: {'id': groupId},
    );
    await database.disconnect();
  });

  test('рассылка создаёт уведомление и запись журнала', () async {
    final controller = AnalyticGroupsController(
      database,
      auditService: const _NoopAuditService(),
      notifications: NotificationService(NotificationRepositoryImpl(database)),
    );
    final admin = User(
      id: adminId,
      passwordHash: '',
      firstName: adminFirstName,
      lastName: adminLastName,
      roles: [Role(id: 'admin', name: 'admin', title: 'Администратор')],
      createdAt: DateTime.utc(2026),
      updatedAt: DateTime.utc(2026),
    );
    final response = await controller.router.call(
      Request(
        'POST',
        Uri.parse('http://localhost/$groupId/mailings'),
        headers: {'content-type': 'application/json'},
        body: jsonEncode({
          'title': title,
          'body': 'Проверка массового уведомления',
        }),
        context: {'user': admin},
      ),
    );
    expect(response.statusCode, 201);
    final payload =
        jsonDecode(await response.readAsString()) as Map<String, dynamic>;
    expect(payload['recipients_count'], 1);

    final connection = await database.connection;
    final notifications = await connection.execute(
      Sql.named('''
        SELECT COUNT(*) FROM notifications
        WHERE user_id = CAST(@userId AS uuid) AND title = @title
      '''),
      parameters: {'userId': clientId, 'title': title},
    );
    expect((notifications.first[0] as num).toInt(), 1);
    final mailings = await connection.execute(
      Sql.named('''
        SELECT COUNT(*) FROM analytic_group_mailings
        WHERE group_id = CAST(@groupId AS uuid)
      '''),
      parameters: {'groupId': groupId},
    );
    expect((mailings.first[0] as num).toInt(), 1);
  }, skip: enabled ? null : 'Нужна БД: RUN_DB_TESTS=true');
}

/// Аудит в БД append-only, поэтому тест не должен оставлять служебную запись.
class _NoopAuditService extends AuditService {
  const _NoopAuditService();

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
  }) async {}
}
