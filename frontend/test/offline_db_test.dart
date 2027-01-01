import 'package:fitman_app/modules/offline/data/offline_database.dart';
import 'package:fitman_app/modules/offline/data/offline_models.dart';
import 'package:fitman_app/modules/offline/services/offline_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  late OfflineDatabase database;

  setUp(() async {
    database = OfflineDatabase.instance;
    final db = newDatabaseFactoryMemory().openDatabase(
      'offline_test_${DateTime.now().microsecondsSinceEpoch}',
    );
    await database.useForTests(await db);
  });

  tearDown(() async {
    await database.close();
  });

  test('кэш изолирован по владельцу и очищается при logout', () async {
    await database.savePull(
      ownerId: 'user-1',
      datasets: {
        'schedule': [
          {'id': 'lesson-1', 'sync_version': 2},
        ],
        'clients': [],
      },
      cursor: 'cursor-1',
      syncedAt: DateTime.now().toUtc(),
    );
    await database.savePull(
      ownerId: 'user-2',
      datasets: {
        'schedule': [
          {'id': 'lesson-2'},
        ],
      },
      cursor: 'cursor-2',
      syncedAt: DateTime.now().toUtc(),
    );
    expect(
      (await database.loadDataset('user-1', 'schedule')).payload.single['id'],
      'lesson-1',
    );
    expect(
      (await database.loadDataset('user-2', 'schedule')).payload.single['id'],
      'lesson-2',
    );

    await database.clearUser('user-1');
    expect((await database.loadDataset('user-1', 'schedule')).payload, isEmpty);
    expect(
      (await database.loadDataset('user-2', 'schedule')).payload.single['id'],
      'lesson-2',
    );
  });

  test('кэш старше 24 часов помечается устаревшим', () async {
    final old = DateTime.now().toUtc().subtract(const Duration(hours: 25));
    await database.savePull(
      ownerId: 'user-1',
      datasets: {
        'schedule': [
          {'id': 'lesson-1'},
        ],
      },
      cursor: 'cursor-old',
      syncedAt: old,
    );
    final entry = await database.loadDataset('user-1', 'schedule');
    expect(entry.isStale(DateTime.now().toUtc()), isTrue);
    expect(entry.isStale(old.add(const Duration(hours: 23))), isFalse);
  });

  test(
    'очередь сохраняет порядок и сдвигает базовую версию зависимой операции',
    () async {
      final base = DateTime.now().toUtc();
      PendingSyncOperation operation(
        String id,
        String entityId,
        DateTime createdAt, {
        String status = 'queued',
      }) {
        return PendingSyncOperation(
          id: id,
          ownerId: 'user-1',
          entityType: 'lesson',
          entityId: entityId,
          operation: 'update',
          payload: {'lesson_id': entityId},
          baseVersion: 0,
          attempts: 0,
          status: status,
          createdAt: createdAt,
        );
      }

      await database.putOperation(
        operation('op-2', 'lesson-1', base.add(const Duration(seconds: 2))),
      );
      await database.putOperation(operation('op-1', 'lesson-1', base));
      await database.putOperation(operation('op-3', 'lesson-2', base));
      await database.putOperation(
        operation('op-conflict', 'lesson-3', base, status: 'conflict'),
      );

      final all = await database.allOperations('user-1');
    expect(all.map((e) => e.id), ['op-1', 'op-3', 'op-conflict', 'op-2']);
      expect(await database.pendingCount('user-1'), 3);
      expect(await database.manualCount('user-1'), 1);

      await database.advanceEntityBaseVersion(
        'user-1',
        'lesson',
        'lesson-1',
        1,
      );
      final updated = {
        for (final item in await database.allOperations('user-1'))
          item.id: item,
      };
      expect(updated['op-1']!.baseVersion, 1);
      expect(updated['op-2']!.baseVersion, 1);
      expect(updated['op-3']!.baseVersion, 0);
    },
  );

  test(
    'оптимистичная отметка начала занятия обновляет кэш и создаёт операцию',
    () async {
      await database.savePull(
        ownerId: 'user-1',
        datasets: {
          'schedule': [
            {
              'id': 'lesson-1',
              'start_plan_at': '2026-12-31T10:00:00.000Z',
              'sync_version': 3,
              'participants': [],
            },
          ],
        },
        cursor: 'cursor-1',
        syncedAt: DateTime.now().toUtc(),
      );
      final repository = OfflineRepository(database: database);
      await repository.startLesson(
        userId: 'user-1',
        lessonId: 'lesson-1',
        at: DateTime.utc(2026, 12, 31, 10, 1),
      );
      final lesson = (await database.loadDataset(
        'user-1',
        'schedule',
      )).payload.single;
      expect(lesson['start_fact_at'], '2026-12-31T10:01:00.000Z');
      final operation = (await database.allOperations('user-1')).single;
      expect(operation.entityType, 'lesson');
      expect(operation.baseVersion, 3);
      expect(operation.operation, 'update');
      expect(operation.payload['lesson_id'], 'lesson-1');
    },
  );

  test(
    'дневник и вес создаются офлайн, удаление калорий ставит delete',
    () async {
      await database.savePull(
        ownerId: 'user-1',
        datasets: {'clients': [], 'calorie_entries': [], 'measurements': []},
        cursor: 'c1',
        syncedAt: DateTime.now().toUtc(),
      );
      final repository = OfflineRepository(database: database);
      final calorie = await repository.saveCalorieEntry(
        userId: 'user-1',
        clientId: 'client-1',
        consumed: 1800,
      );
      final weight = await repository.saveWeight(
        userId: 'user-1',
        clientId: 'client-1',
        weight: 72.5,
      );
      expect(
        (await database.loadDataset(
          'user-1',
          'calorie_entries',
        )).payload.single['consumed'],
        1800,
      );
      expect(
        (await database.loadDataset(
          'user-1',
          'measurements',
        )).payload.single['weight'],
        72.5,
      );

      await repository.deleteCalorieEntry(
        userId: 'user-1',
        clientId: 'client-1',
        entryId: calorie.entityId,
      );
      expect(
        (await database.loadDataset('user-1', 'calorie_entries')).payload,
        isEmpty,
      );
      final operations = await database.allOperations('user-1');
      expect(operations.length, 3);
      expect(operations.last.operation, 'delete');
      expect(operations.last.baseVersion, 0);
      expect(weight.entityType, 'anthropometry');
    },
  );

  test(
    'сообщение чата получает локальный id, сохраняется в истории и в очереди',
    () async {
      await database.savePull(
        ownerId: 'user-1',
        datasets: {'messages': [], 'chats': []},
        cursor: 'c1',
        syncedAt: DateTime.now().toUtc(),
      );
      final repository = OfflineRepository(database: database);
      final operation = await repository.sendChatMessage(
        userId: 'user-1',
        currentUserId: 'user-1',
        chatId: 'chat-1',
        content: 'Привет из зала',
        senderName: 'Иван Тренер',
      );
      final message = (await database.loadDataset(
        'user-1',
        'messages',
      )).payload.single;
      expect(message['id'], operation.entityId);
      expect(message['pending'], isTrue);
      expect(message['client_operation_id'], operation.id);
      final queued = (await database.allOperations('user-1')).single;
      expect(queued.entityType, 'chat_message');
      expect(queued.entityId, operation.entityId);
    },
  );
}
