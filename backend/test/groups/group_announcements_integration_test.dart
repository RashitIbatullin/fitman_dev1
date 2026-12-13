import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/groups/repositories/group_repository.dart';
import 'package:fitman_backend/modules/groups/services/group_announcement_service.dart';
import 'package:fitman_backend/modules/notifications/repositories/notification_repository.dart';
import 'package:fitman_backend/modules/notifications/services/notification_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Объявления группы: публикация тренером группы, скрытие и аудит.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/groups/group_announcements_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late GroupAnnouncementService service;
  late GroupRepository repository;
  late String groupId;
  late String trainerId;
  late String managerId;
  late String foreignManagerId;
  late String clientId;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

  User user(String id, String role) => User(
    id: id,
    passwordHash: '',
    firstName: 'Тест',
    lastName: 'Тестов',
    roles: [Role(id: role, name: role, title: role)],
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  AuditContext audit(String actorId) => AuditContext(
    actorId: actorId,
    actorRole: 'trainer',
    requestId: const Uuid().v4(),
  );

  setUpAll(() async {
    if (!enabled) return;
    connection = await Connection.open(
      Endpoint(
        host: Platform.environment['TEST_DB_HOST'] ?? '127.0.0.1',
        port: int.tryParse(Platform.environment['TEST_DB_PORT'] ?? '') ?? 5432,
        database:
            Platform.environment['TEST_DB_NAME'] ?? 'fitman_schedule_test',
        username: Platform.environment['TEST_DB_USER'] ?? 'postgres',
        password: Platform.environment['TEST_DB_PASS'] ?? 'postgres',
      ),
      settings: ConnectionSettings(sslMode: SslMode.disable),
    );
    database = _TestDatabase(connection);
    repository = GroupRepository(database);
    service = GroupAnnouncementService(
      repository,
      database,
      notifications: NotificationService(NotificationRepositoryImpl(database)),
    );

    trainerId = const Uuid().v4();
    managerId = const Uuid().v4();
    foreignManagerId = const Uuid().v4();
    clientId = const Uuid().v4();
    for (final (id, first, last, phoneIndex) in [
      (trainerId, 'Тренер', 'Объявлений', '1'),
      (managerId, 'Менеджер', 'Объявлений', '2'),
      (foreignManagerId, 'Чужой', 'Менеджер', '4'),
      (clientId, 'Клиент', 'Объявлений', '3'),
    ]) {
      await connection.execute(
        Sql.named('''
          INSERT INTO users (id, password_hash, phone, first_name, last_name)
          VALUES (@id, 'announcement-test-hash', @phone, @first, @last)
        '''),
        parameters: {
          'id': id,
          'phone': '+7993$phoneIndex$suffix',
          'first': first,
          'last': last,
        },
      );
    }
    await connection.execute(
      Sql.named('''
        INSERT INTO training_group_types (name, title)
        VALUES ('group', 'Групповые занятия')
        ON CONFLICT (name) DO NOTHING
      '''),
    );
    final typeRows = await connection.execute(
      Sql.named("SELECT id FROM training_group_types WHERE name = 'group'"),
    );
    final typeId = typeRows.first.first.toString();
    groupId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO training_groups (
          id, name, training_group_type_id, primary_trainer_id,
          responsible_manager_id, max_participants, start_date,
          created_by, updated_by
        ) VALUES (
          @id, @name, CAST(@typeId AS uuid), CAST(@trainerId AS uuid),
          CAST(@managerId AS uuid), 10, NOW(),
          CAST(@trainerId AS uuid), CAST(@trainerId AS uuid)
        )
      '''),
      parameters: {
        'id': groupId,
        'name': 'Группа объявлений $suffix',
        'typeId': typeId,
        'trainerId': trainerId,
        'managerId': managerId,
      },
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO training_group_members (
          training_group_id, user_id, added_by
        ) VALUES (
          CAST(@groupId AS uuid), CAST(@clientId AS uuid),
          CAST(@trainerId AS uuid)
        )
      '''),
      parameters: {
        'groupId': groupId,
        'clientId': clientId,
        'trainerId': trainerId,
      },
    );
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection.close();
  });

  group('Объявления группы', skip: skipReason, () {
    test('ответственный менеджер публикует, закрепляет и скрывает', () async {
      final context = audit(managerId);
      final first = await service.create(
        groupId,
        user: user(managerId, 'manager'),
        title: 'Первое',
        body: 'Напоминание о переносе',
        audit: context,
      );
      expect(first.authorName, 'Объявлений Менеджер');
      expect(first.groupName, contains('Группа объявлений'));
      expect(first.isPinned, isFalse);

      final pinned = await service.create(
        groupId,
        user: user(managerId, 'manager'),
        body: 'Важное объявление',
        isPinned: true,
        audit: context,
      );
      expect(pinned.isPinned, isTrue);

      final listed = await service.list(groupId);
      expect(listed, hasLength(2));
      expect(listed.first.id, pinned.id);
      expect(listed.last.id, first.id);

      final hidden = await service.hide(
        first.id,
        user: user(managerId, 'manager'),
        audit: context,
      );
      expect(hidden.isArchived, isTrue);
      expect(await service.list(groupId), hasLength(1));
      expect(await service.list(groupId, includeArchived: true), hasLength(2));

      final auditRows = await connection.execute(
        Sql.named('''
          SELECT action FROM audit_log
           WHERE table_name = 'group_announcements'
             AND row_pk = CAST(@id AS uuid)
           ORDER BY changed_at
        '''),
        parameters: {'id': first.id},
      );
      expect(
        auditRows.map((row) => row[0]),
        containsAll(<String>['INSERT', 'UPDATE']),
      );

      final notifications = await connection.execute(
        Sql.named('''
          SELECT user_id FROM notifications
           WHERE type = 'group_announcement'
        '''),
      );
      final recipients = {for (final row in notifications) row[0].toString()};
      expect(recipients, containsAll(<String>[trainerId, clientId]));
      expect(recipients, isNot(contains(managerId)));
    });

    test('тренер группы публикует объявление', () async {
      // Снимаем непрочитанные уведомления от предыдущих объявлений,
      // чтобы проверить только собственное объявление тренера.
      await connection.execute(
        Sql.named('''
          UPDATE notifications SET read_at = NOW()
           WHERE user_id = CAST(@userId AS uuid)
             AND group_id = CAST(@groupId AS uuid)
        '''),
        parameters: {'userId': trainerId, 'groupId': groupId},
      );
      final created = await service.create(
        groupId,
        user: user(trainerId, 'trainer'),
        body: 'Объявление тренера',
        audit: audit(trainerId),
      );
      expect(created.authorId, trainerId);
      expect(created.authorName, 'Объявлений Тренер');
      final managerNotices = await connection.execute(
        Sql.named('''
          SELECT COUNT(*)::int FROM notifications
           WHERE type = 'group_announcement'
             AND group_id = CAST(@groupId AS uuid)
             AND user_id = CAST(@managerId AS uuid)
        '''),
        parameters: {'groupId': groupId, 'managerId': managerId},
      );
      expect((managerNotices.first[0] as num).toInt(), greaterThan(0));

      final trainerGroups = await repository.getAllTrainingGroups(
        userId: trainerId,
      );
      final trainerGroup = trainerGroups.firstWhere(
        (group) => group.id == groupId,
      );
      expect(trainerGroup.announcementsCount, 0);

      final clientGroups = await repository.getAllTrainingGroups(
        userId: clientId,
      );
      final clientGroup = clientGroups.firstWhere(
        (group) => group.id == groupId,
      );
      expect(clientGroup.announcementsCount, greaterThan(0));
    });

    test('менеджер другой группы публиковать не может', () async {
      await expectLater(
        service.create(
          groupId,
          user: user(foreignManagerId, 'manager'),
          body: 'Чужое объявление',
          audit: audit(foreignManagerId),
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('пустой текст объявления отклоняется', () async {
      await expectLater(
        service.create(
          groupId,
          user: user(managerId, 'manager'),
          body: '   ',
          audit: audit(managerId),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('клиент видит свои группы и не видит чужие', () async {
      final groups = await repository.getClientGroups(clientId);
      expect(groups.any((group) => group.id == groupId), isTrue);
      expect(await repository.isGroupMember(groupId, clientId), isTrue);

      final foreignGroups = await repository.getClientGroups(foreignManagerId);
      expect(foreignGroups.any((group) => group.id == groupId), isFalse);
      expect(
        await repository.isGroupMember(groupId, foreignManagerId),
        isFalse,
      );
    });

    test('клиент группы не может публиковать', () async {
      await expectLater(
        service.create(
          groupId,
          user: user(clientId, 'client'),
          body: 'Объявление клиента',
          audit: audit(clientId),
        ),
        throwsA(isA<ForbiddenException>()),
      );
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
