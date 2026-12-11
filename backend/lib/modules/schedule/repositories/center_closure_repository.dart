import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/modules/schedule/models/center_closure_input.dart';
import 'package:postgres/postgres.dart';

/// SQL-слой разовых закрытий центра.
class CenterClosureRepository {
  const CenterClosureRepository(this._db);

  final Database _db;

  Future<List<Map<String, dynamic>>> list({Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT c.*,
               (SELECT COUNT(*)::int FROM lessons l
                 WHERE l.closure_id = c.id AND l.restored_at IS NULL)
                 AS cancelled_lessons_count,
               (SELECT COUNT(*)::int FROM lessons l
                 WHERE l.closure_id = c.id AND l.restored_at IS NOT NULL)
                 AS restored_lessons_count
        FROM center_closures c
        ORDER BY c.starts_at DESC
      '''),
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  Future<Map<String, dynamic>?> get(String id, {Session? session}) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT c.*,
               (SELECT COUNT(*)::int FROM lessons l
                 WHERE l.closure_id = c.id AND l.restored_at IS NULL)
                 AS cancelled_lessons_count,
               (SELECT COUNT(*)::int FROM lessons l
                 WHERE l.closure_id = c.id AND l.restored_at IS NOT NULL)
                 AS restored_lessons_count
        FROM center_closures c
        WHERE c.id = CAST(@id AS uuid)
      '''),
      parameters: {'id': id},
    );
    if (result.isEmpty) return null;
    return result.first.toColumnMap();
  }

  /// Занятия, попадающие в интервал закрытия.
  ///
  /// Прошедшие занятия не трогаем; занятие, которое уже идёт, попадает
  /// в список, если заканчивается позже начала закрытия.
  Future<List<Map<String, dynamic>>> affectedLessons(
    DateTime startsAt,
    DateTime? endsAt, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT l.id, l.start_plan_at, l.finish_plan_at, l.trainer_id,
               l.room_id, l.format,
               r.name AS room_name,
               u.last_name AS trainer_last_name,
               u.first_name AS trainer_first_name,
               (SELECT COUNT(*)::int FROM lesson_participants lp
                 WHERE lp.lesson_id = l.id) AS participants_count
        FROM lessons l
        LEFT JOIN rooms r ON r.id = l.room_id
        LEFT JOIN users u ON u.id = l.trainer_id
        WHERE l.archived_at IS NULL
          AND COALESCE(l.complete, 0) = 0
          AND l.finish_plan_at > GREATEST(
                CAST(@startsAt AS timestamptz), NOW())
          AND (CAST(@endsAt AS timestamptz) IS NULL
               OR l.start_plan_at < CAST(@endsAt AS timestamptz))
        ORDER BY l.start_plan_at
      '''),
      parameters: {'startsAt': startsAt, 'endsAt': endsAt},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  /// Занятия, отменённые закрытием и ещё не восстановленные.
  ///
  /// В список попадают только будущие занятия: прошедшее занятие
  /// восстановить нельзя, для него нужна новая серия.
  Future<List<Map<String, dynamic>>> cancelledLessons(
    String closureId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        SELECT l.id, l.start_plan_at, l.finish_plan_at, l.trainer_id,
               l.room_id, l.group_id, l.format, l.client_id,
               r.name AS room_name, g.name AS group_name,
               u.last_name AS trainer_last_name,
               u.first_name AS trainer_first_name,
               cl.last_name AS client_last_name,
               cl.first_name AS client_first_name,
               (SELECT COUNT(*)::int FROM lesson_participants lp
                 WHERE lp.lesson_id = l.id) AS participants_count
        FROM lessons l
        LEFT JOIN rooms r ON r.id = l.room_id
        LEFT JOIN training_groups g ON g.id = l.group_id
        LEFT JOIN users u ON u.id = l.trainer_id
        LEFT JOIN users cl ON cl.id = l.client_id
        WHERE l.closure_id = CAST(@id AS uuid)
          AND COALESCE(l.complete, 0) = 2
          AND l.restored_at IS NULL
          AND l.start_plan_at > NOW()
        ORDER BY l.start_plan_at
      '''),
      parameters: {'id': closureId},
    );
    return result.map((row) => row.toColumnMap()).toList();
  }

  Future<String> insert(
    CenterClosureInput input,
    String userId, {
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    final result = await conn.execute(
      Sql.named('''
        INSERT INTO center_closures (
          kind, title, reason, starts_at, ends_at, created_by, updated_by
        ) VALUES (
          @kind, @title, @reason,
          CAST(@startsAt AS timestamptz), CAST(@endsAt AS timestamptz),
          CAST(@createdBy AS uuid), CAST(@createdBy AS uuid)
        ) RETURNING id
      '''),
      parameters: {
        'kind': input.kind,
        'title': input.title ?? CenterClosureKind.title(input.kind),
        'reason': input.reason,
        'startsAt': input.startsAt,
        'endsAt': input.endsAt,
        'createdBy': _idOrNull(userId),
      },
    );
    return result.first.first.toString();
  }

  Future<void> cancel({
    required String id,
    required String? reason,
    required String userId,
    Session? session,
  }) async {
    final conn = session ?? await _db.connection;
    await conn.execute(
      Sql.named('''
        UPDATE center_closures SET
          status = 2,
          cancelled_at = NOW(),
          cancelled_by = CAST(@userId AS uuid),
          cancel_reason = @reason,
          updated_at = NOW(),
          updated_by = CAST(@userId AS uuid)
        WHERE id = CAST(@id AS uuid) AND status = 1
      '''),
      parameters: {'id': id, 'reason': reason, 'userId': _idOrNull(userId)},
    );
  }

  static String? _idOrNull(String? id) {
    if (id == null || id.isEmpty) return null;
    return id;
  }
}
