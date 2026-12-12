import 'dart:io';

import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/groups/repositories/group_repository.dart';
import 'package:fitman_backend/modules/groups/services/group_schedule_rule_service.dart';
import 'package:fitman_backend/modules/schedule/repositories/training_slot_repository.dart';
import 'package:fitman_backend/modules/schedule/services/training_slot_service.dart';
import 'package:fitman_common/custom/time_of_day_custom.dart';
import 'package:fitman_common/modules/groups/group_schedule.model.dart';
import 'package:fitman_common/modules/groups/group_schedule_rule.model.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Групповые слоты живут в training_slots + schedule_slots.
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/groups/group_schedule_slots_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late GroupRepository repository;
  late String groupId;
  late String memberId;
  late String trainerId;
  late String roomId;
  final suffix = DateTime.now().microsecondsSinceEpoch.toString();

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

    trainerId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, first_name, last_name)
        VALUES (@id, 'group-slot-test-hash', @phone, 'Тренер', 'Групповой')
      '''),
      parameters: {'id': trainerId, 'phone': '+7994$suffix'},
    );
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
    roomId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO rooms (id, name, type, created_by)
        VALUES (@id, @name, 0, CAST(@trainerId AS uuid))
      '''),
      parameters: {
        'id': roomId,
        'name': 'Зал групповых $suffix',
        'trainerId': trainerId,
      },
    );
    memberId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, first_name, last_name)
        VALUES (@id, 'group-slot-member-hash', @phone, 'Клиент', 'Групповой')
      '''),
      parameters: {'id': memberId, 'phone': '+7995$suffix'},
    );
    groupId = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO training_groups (
          id, name, training_group_type_id, primary_trainer_id,
          primary_room_id, max_participants, start_date, created_by, updated_by
        ) VALUES (
          @id, @name, CAST(@typeId AS uuid), CAST(@trainerId AS uuid),
          CAST(@roomId AS uuid), 10, NOW(),
          CAST(@trainerId AS uuid), CAST(@trainerId AS uuid)
        )
      '''),
      parameters: {
        'id': groupId,
        'name': 'Группа слотов $suffix',
        'typeId': typeId,
        'trainerId': trainerId,
        'roomId': roomId,
      },
    );
    await connection.execute(
      Sql.named('''
        INSERT INTO training_group_members (training_group_id, user_id, added_by)
        VALUES (CAST(@groupId AS uuid), CAST(@memberId AS uuid),
                CAST(@trainerId AS uuid))
      '''),
      parameters: {
        'groupId': groupId,
        'memberId': memberId,
        'trainerId': trainerId,
      },
    );
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection.close();
  });

  group('Групповые слоты на training_slots', skip: skipReason, () {
    test('создание, чтение, изменение и удаление', () async {
      final created = await repository.createGroupSchedule(
        GroupSchedule(
          groupId: groupId,
          dayOfWeek: 1,
          startTime: const TimeOfDayCustom(hour: 10, minute: 0),
          endTime: const TimeOfDayCustom(hour: 11, minute: 30),
        ),
      );
      expect(created.id, isNotNull);

      final slotRows = await connection.execute(
        Sql.named('''
          SELECT format, group_id, duration_minutes
          FROM training_slots WHERE id = CAST(@id AS uuid)
        '''),
        parameters: {'id': created.id},
      );
      expect(slotRows, hasLength(1));
      expect((slotRows.first[0] as num).toInt(), 3);
      expect(slotRows.first[1].toString(), groupId);
      expect((slotRows.first[2] as num).toInt(), 90);

      final list = await repository.getGroupSchedules(groupId);
      expect(list, hasLength(1));
      expect(list.first.dayOfWeek, 1);
      expect(list.first.startTime.hour, 10);

      await repository.updateGroupSchedule(
        GroupSchedule(
          id: created.id,
          groupId: groupId,
          dayOfWeek: 3,
          startTime: const TimeOfDayCustom(hour: 12, minute: 0),
          endTime: const TimeOfDayCustom(hour: 13, minute: 0),
        ),
      );
      final updatedList = await repository.getGroupSchedules(groupId);
      expect(updatedList.first.dayOfWeek, 3);
      expect(updatedList.first.endTime.hour, 13);

      await repository.deleteGroupSchedule(created.id!);
      final after = await repository.getGroupSchedules(groupId);
      expect(after, isEmpty);
    });

    test('правило серии создаёт технический слот и занятия', () async {
      final scheduleService = GroupScheduleRuleService(
        repository,
        TrainingSlotService(TrainingSlotRepository(database), database),
      );
      final audit = AuditContext(actorId: trainerId, actorRole: 'admin');

      final saved = await scheduleService.save(
        groupId,
        GroupScheduleRule(
          groupId: groupId,
          step: GroupScheduleStep.daily,
          weekdays: const [],
          startTime: const TimeOfDayCustom(hour: 10, minute: 0),
          durationMinutes: 60,
        ),
        audit,
      );
      expect(saved['rule'], isNotNull);
      expect(await repository.getGroupRuleSlotId(groupId), isNotNull);

      final tomorrow = DateTime.now().add(const Duration(days: 1));
      final result = await scheduleService.generate(
        groupId,
        from: tomorrow,
        to: tomorrow,
        audit: audit,
      );
      expect(result.conflicts, isEmpty);
      expect(result.lessons, hasLength(1));

      final view = await scheduleService.get(groupId);
      expect(view['dates'], isNotEmpty);
      expect(view['lessons'], hasLength(1));

      await expectLater(
        scheduleService.generate(
          groupId,
          from: tomorrow,
          to: tomorrow,
          audit: audit,
        ),
        throwsA(isA<ValidationException>()),
      );
    });
    test('недельное правило принимает несколько дней недели', () async {
      final scheduleService = GroupScheduleRuleService(
        repository,
        TrainingSlotService(TrainingSlotRepository(database), database),
      );
      final saved = await scheduleService.save(
        groupId,
        GroupScheduleRule(
          groupId: groupId,
          step: GroupScheduleStep.weekly,
          weekdays: const [1, 3, 5],
          startTime: const TimeOfDayCustom(hour: 10, minute: 0),
          durationMinutes: 60,
        ),
        AuditContext(actorId: trainerId, actorRole: 'admin'),
      );
      final rule = (saved['rule'] as Map).cast<String, dynamic>();
      expect(rule['weekdays'], [1, 3, 5]);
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
