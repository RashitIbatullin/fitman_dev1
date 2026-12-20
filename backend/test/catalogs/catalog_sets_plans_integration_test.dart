import 'dart:io';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/catalogs/catalog_kind.dart';
import 'package:fitman_backend/modules/catalogs/repositories/catalog_admin_repository.dart';
import 'package:fitman_backend/modules/catalogs/services/catalog_admin_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';
import 'package:uuid/uuid.dart';

/// Интеграционные тесты наборов упражнений и планов тренировок:
/// порядок элементов, доступность, автор, клонирование и ограничения.
///
/// Запуск:
///   RUN_DB_TESTS=true dart test test/catalogs/catalog_sets_plans_integration_test.dart
void main() {
  final enabled = Platform.environment['RUN_DB_TESTS'] == 'true';
  final skipReason = enabled
      ? null
      : 'Нужна тестовая БД: RUN_DB_TESTS=true dart test '
            'test/catalogs/catalog_sets_plans_integration_test.dart';

  late Connection connection;
  late _TestDatabase database;
  late CatalogAdminService service;
  late String suffix;
  late User admin;
  late User trainer;
  late String levelId;
  late String goalId;
  late String exerciseA;
  late String exerciseB;
  late String archivedExercise;

  AuditContext auditOf(User user) => AuditContext(
    actorId: user.id,
    actorRole: user.roles.first.name,
    requestId: const Uuid().v4(),
  );

  Future<String> insertUser({
    required String firstName,
    required String lastName,
    required String role,
  }) async {
    final id = const Uuid().v4();
    await connection.execute(
      Sql.named('''
        INSERT INTO users (id, password_hash, phone, first_name, last_name)
        VALUES (CAST(@id AS uuid), 'catalog-test-hash', @phone,
                @firstName, @lastName)
      '''),
      parameters: {
        'id': id,
        'phone': '+7997${suffix.substring(0, 6)}${id.substring(0, 4)}',
        'firstName': firstName,
        'lastName': lastName,
      },
    );
    return id;
  }

  setUpAll(() async {
    if (!enabled) return;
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
    database = _TestDatabase(connection);
    service = CatalogAdminService(CatalogAdminRepository(database), database);
    suffix = DateTime.now().microsecondsSinceEpoch.toString();

    final adminId = await insertUser(
      firstName: 'Иван',
      lastName: 'Иванов',
      role: 'admin',
    );
    final trainerId = await insertUser(
      firstName: 'Пётр',
      lastName: 'Петров',
      role: 'trainer',
    );
    admin = _user(adminId, 'admin');
    trainer = _user(trainerId, 'trainer');

    levelId = const Uuid().v4();
    await connection.execute(
      Sql.named(
        'INSERT INTO levels_training (id, name) '
        'VALUES (CAST(@id AS uuid), @name)',
      ),
      parameters: {'id': levelId, 'name': 'Уровень $suffix'},
    );
    goalId = const Uuid().v4();
    await connection.execute(
      Sql.named(
        'INSERT INTO goals_training (id, name) '
        'VALUES (CAST(@id AS uuid), @name)',
      ),
      parameters: {'id': goalId, 'name': 'Цель $suffix'},
    );

    exerciseA = const Uuid().v4();
    exerciseB = const Uuid().v4();
    archivedExercise = const Uuid().v4();
    for (final (id, name, archived) in [
      (exerciseA, 'Упражнение A $suffix', false),
      (exerciseB, 'Упражнение B $suffix', false),
      (archivedExercise, 'Архивное упражнение $suffix', true),
    ]) {
      await connection.execute(
        Sql.named('''
          INSERT INTO exercises_templates (id, name, archived_at)
          VALUES (CAST(@id AS uuid), @name,
                  CASE WHEN @archived THEN NOW() ELSE NULL END)
        '''),
        parameters: {'id': id, 'name': name, 'archived': archived},
      );
    }
  });

  tearDownAll(() async {
    if (!enabled) return;
    await connection.close();
  });

  test(
    'порядок упражнений сохраняется и читается, автор — «Фамилия И.»',
    () async {
      final created = await service.create(
        CatalogKind.exerciseSets,
        {
          'name': 'Набор порядка $suffix',
          'levelTrainingId': levelId,
          'exerciseIds': [exerciseB, exerciseA],
        },
        user: admin,
        audit: auditOf(admin),
      );
      expect(created['exerciseIds'], [exerciseB, exerciseA]);
      expect(created['createdByName'], 'Иванов И.');
      expect(created['isPublic'], isTrue);

      final set = ExerciseSet.fromJson(_snake(created));
      expect(set.exerciseIds, [exerciseB, exerciseA]);

      final updated = await service.update(
        CatalogKind.exerciseSets,
        set.id,
        {
          'name': 'Набор порядка $suffix',
          'levelTrainingId': levelId,
          'exerciseIds': [exerciseA, exerciseB],
        },
        user: admin,
        audit: auditOf(admin),
      );
      expect(updated['exerciseIds'], [exerciseA, exerciseB]);
    },
    skip: skipReason,
  );

  test('непубличный набор видит только автор и администратор', () async {
    final created = await service.create(
      CatalogKind.exerciseSets,
      {
        'name': 'Личный набор $suffix',
        'exerciseIds': [exerciseA],
        'isPublic': false,
      },
      user: trainer,
      audit: auditOf(trainer),
    );
    expect(created['isPublic'], isTrue, reason: 'не-админ не меняет is_public');

    final privateSet = await service.create(
      CatalogKind.exerciseSets,
      {
        'name': 'Скрытый набор $suffix',
        'exerciseIds': [exerciseA],
        'isPublic': false,
      },
      user: admin,
      audit: auditOf(admin),
    );
    expect(privateSet['isPublic'], isFalse);

    final trainerList = await service.list(
      CatalogKind.exerciseSets,
      archived: false,
      user: trainer,
    );
    expect(trainerList.any((item) => item['id'] == privateSet['id']), isFalse);

    final adminList = await service.list(
      CatalogKind.exerciseSets,
      archived: false,
      user: admin,
    );
    expect(adminList.any((item) => item['id'] == privateSet['id']), isTrue);
    expect(
      () => service.getById(
        CatalogKind.exerciseSets,
        privateSet['id']!.toString(),
        user: trainer,
      ),
      throwsA(isA<NotFoundException>()),
    );
  }, skip: skipReason);

  test(
    'параметры упражнения в наборе сохраняются и попадают в итоги',
    () async {
      final created = await service.create(
        CatalogKind.exerciseSets,
        {
          'name': 'Набор с параметрами $suffix',
          'levelTrainingId': levelId,
          'calorieMultiplier': 1.5,
          'exercises': [
            {
              'exerciseId': exerciseB,
              'repeatQty': 12,
              'durationExec': 2.5,
              'durationRest': 1,
              'caloriesOut': 25,
            },
            {
              'exerciseId': exerciseA,
              'repeatQty': 8,
              'durationExec': 1.5,
              'durationRest': 0.5,
              'caloriesOut': 10,
            },
          ],
        },
        user: admin,
        audit: auditOf(admin),
      );

      final exercises = (created['exercises'] as List).cast<Map>();
      expect(exercises, hasLength(2));
      expect(exercises[0]['exerciseId'], exerciseB);
      expect(exercises[0]['repeatQty'], 12);
      expect(exercises[0]['durationExec'], 2.5);
      expect(exercises[0]['durationRest'], 1);
      expect(exercises[0]['caloriesOut'], 25);
      expect(exercises[0]['exerciseName'], contains('Упражнение B'));
      expect(created['durationExecSum'], closeTo(4.0, 0.001));
      expect(created['durationRestSum'], closeTo(1.5, 0.001));
      expect(created['durationSum'], closeTo(5.5, 0.001));
      expect(created['caloriesOutSum'], closeTo(52.5, 0.001));

      final updated = await service.update(
        CatalogKind.exerciseSets,
        created['id']!.toString(),
        {
          'name': 'Набор с параметрами $suffix',
          'levelTrainingId': levelId,
          'calorieMultiplier': 1.5,
          'exercises': [
            {
              'exerciseId': exerciseA,
              'repeatQty': 8,
              'durationExec': 1.5,
              'durationRest': 0.5,
              'caloriesOut': 10,
            },
            {
              'exerciseId': exerciseB,
              'repeatQty': 15,
              'durationExec': 3,
              'durationRest': 2,
              'caloriesOut': 30,
            },
          ],
        },
        user: admin,
        audit: auditOf(admin),
      );
      final updatedExercises = (updated['exercises'] as List).cast<Map>();
      expect(updatedExercises[0]['exerciseId'], exerciseA);
      expect(updatedExercises[1]['repeatQty'], 15);
      expect(updated['exerciseIds'], [exerciseA, exerciseB]);
    },
    skip: skipReason,
  );

  test('пустой набор, пустой план и архивное упражнение отклоняются', () async {
    await expectLater(
      service.create(
        CatalogKind.exerciseSets,
        {'name': 'Пустой набор $suffix', 'exerciseIds': <String>[]},
        user: admin,
        audit: auditOf(admin),
      ),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      service.create(
        CatalogKind.trainingPlans,
        {'name': 'Пустой план $suffix', 'setIds': <String>[]},
        user: admin,
        audit: auditOf(admin),
      ),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      service.create(
        CatalogKind.exerciseSets,
        {
          'name': 'Набор с архивом $suffix',
          'exerciseIds': [archivedExercise],
        },
        user: admin,
        audit: auditOf(admin),
      ),
      throwsA(isA<ValidationException>()),
    );
  }, skip: skipReason);

  test(
    'план с описанием, порядком и запретом архивации используемого набора',
    () async {
      final set = await service.create(
        CatalogKind.exerciseSets,
        {
          'name': 'Набор для плана $suffix',
          'exerciseIds': [exerciseA, exerciseB],
        },
        user: admin,
        audit: auditOf(admin),
      );
      final secondSet = await service.create(
        CatalogKind.exerciseSets,
        {
          'name': 'Второй набор для плана $suffix',
          'exerciseIds': [exerciseB],
        },
        user: admin,
        audit: auditOf(admin),
      );
      final plan = await service.create(
        CatalogKind.trainingPlans,
        {
          'name': 'План тренировок $suffix',
          'goalTrainingId': goalId,
          'description': 'Описание плана',
          'trainingFormat': 3,
          'planningHorizon': 2,
          'setIds': [secondSet['id'], set['id']],
        },
        user: admin,
        audit: auditOf(admin),
      );
      expect(plan['description'], 'Описание плана');
      expect(plan['trainingFormat'], 3);
      expect(plan['planningHorizon'], 2);
      expect(plan['setIds'], [secondSet['id'], set['id']]);
      expect(plan['setQty'], 2);
      expect(plan['createdByName'], 'Иванов И.');

      await expectLater(
        service.archive(
          CatalogKind.exerciseSets,
          set['id']!.toString(),
          reason: 'не используется',
          user: admin,
          audit: auditOf(admin),
        ),
        throwsA(isA<ConflictException>()),
      );

      // План, назначенный клиенту, архивировать нельзя.
      await connection.execute(
        Sql.named('''
          INSERT INTO client_training_plans
            (id, user_id, training_plan_template_id)
          VALUES (CAST(@id AS uuid), CAST(@userId AS uuid),
                  CAST(@planId AS uuid))
        '''),
        parameters: {
          'id': const Uuid().v4(),
          'userId': admin.id,
          'planId': plan['id'],
        },
      );
      await expectLater(
        service.archive(
          CatalogKind.trainingPlans,
          plan['id']!.toString(),
          reason: 'не используется',
          user: admin,
          audit: auditOf(admin),
        ),
        throwsA(isA<ConflictException>()),
      );
    },
    skip: skipReason,
  );

  test(
    'клонирование создаёт копию с автором-исполнителем и тем же порядком',
    () async {
      final source = await service.create(
        CatalogKind.exerciseSets,
        {
          'name': 'Исходный набор $suffix',
          'exerciseIds': [exerciseB, exerciseA],
        },
        user: admin,
        audit: auditOf(admin),
      );
      final cloned = await service.clone(
        CatalogKind.exerciseSets,
        source['id']!.toString(),
        user: trainer,
        audit: auditOf(trainer),
      );
      expect(cloned['id'], isNot(source['id']));
      expect(cloned['name'], 'Исходный набор $suffix (копия)');
      expect(cloned['createdBy'], trainer.id);
      expect(cloned['createdByName'], 'Петров П.');
      expect(cloned['exerciseIds'], [exerciseB, exerciseA]);

      final privateSource = await service.create(
        CatalogKind.exerciseSets,
        {
          'name': 'Скрытый исходник $suffix',
          'exerciseIds': [exerciseA],
          'isPublic': false,
        },
        user: admin,
        audit: auditOf(admin),
      );
      final privateClone = await service.clone(
        CatalogKind.exerciseSets,
        privateSource['id']!.toString(),
        user: admin,
        audit: auditOf(admin),
      );
      expect(privateClone['isPublic'], isFalse);

      await expectLater(
        service.clone(
          CatalogKind.exerciseSets,
          privateSource['id']!.toString(),
          user: trainer,
          audit: auditOf(trainer),
        ),
        throwsA(isA<NotFoundException>()),
      );
    },
    skip: skipReason,
  );
}

User _user(String id, String role) {
  final now = DateTime.utc(2026, 1, 1);
  return User(
    id: id,
    passwordHash: '',
    firstName: 'Иван',
    lastName: 'Иванов',
    roles: [Role(id: role, name: role, title: role)],
    createdAt: now,
    updatedAt: now,
  );
}

Map<String, dynamic> _snake(Map<String, Object?> row) {
  return {
    for (final entry in row.entries)
      entry.key.replaceAllMapped(
        RegExp('[A-Z]'),
        (match) => '_${match[0]!.toLowerCase()}',
      ): entry.value,
  };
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
