import 'package:postgres/postgres.dart';

/// Занятие, по которому могут быть отправлены напоминания.
class LessonReminderCandidate {
  const LessonReminderCandidate({required this.id, required this.startAt});

  final String id;
  final DateTime startAt;
}

/// Получатель напоминания: клиент занятия или проводящий сотрудник.
class LessonReminderRecipient {
  const LessonReminderRecipient({
    required this.userId,
    required this.isClient,
    required this.isStaff,
  });

  final String userId;
  final bool isClient;
  final bool isStaff;
}

abstract class LessonReminderRepository {
  Future<List<LessonReminderCandidate>> getUpcomingLessons(
    Session session, {
    required DateTime from,
    required DateTime to,
  });

  Future<List<LessonReminderRecipient>> getRecipients(
    Session session,
    String lessonId,
  );

  Future<bool> claim(
    Session session, {
    required String lessonId,
    required String userId,
    required DateTime lessonStartAt,
    required int minutesBefore,
  });
}

class LessonReminderRepositoryImpl implements LessonReminderRepository {
  const LessonReminderRepositoryImpl();

  @override
  Future<List<LessonReminderCandidate>> getUpcomingLessons(
    Session session, {
    required DateTime from,
    required DateTime to,
  }) async {
    final result = await session.execute(
      Sql.named('''
        SELECT id::text, start_plan_at
          FROM lessons
         WHERE archived_at IS NULL
           AND cancelled_at IS NULL
           AND published_at IS NOT NULL
           AND start_plan_at > CAST(@from AS timestamptz)
           AND start_plan_at <= CAST(@to AS timestamptz)
         ORDER BY start_plan_at
      '''),
      parameters: {'from': from, 'to': to},
    );
    return [
      for (final row in result)
        LessonReminderCandidate(
          id: row[0].toString(),
          startAt: (row[1] as DateTime).toUtc(),
        ),
    ];
  }

  @override
  Future<List<LessonReminderRecipient>> getRecipients(
    Session session,
    String lessonId,
  ) async {
    final result = await session.execute(
      Sql.named('''
        SELECT r.user_id::text,
               BOOL_OR(r.is_client) AS is_client,
               BOOL_OR(r.is_staff) AS is_staff
          FROM (
            SELECT lp.client_id AS user_id,
                   TRUE AS is_client,
                   FALSE AS is_staff
              FROM lesson_participants lp
             WHERE lp.lesson_id = CAST(@lessonId AS uuid)
               AND lp.status <> 3
            UNION ALL
            SELECT l.client_id, TRUE, FALSE
              FROM lessons l
             WHERE l.id = CAST(@lessonId AS uuid)
               AND l.client_id IS NOT NULL
            UNION ALL
            SELECT l.trainer_id, FALSE, TRUE
              FROM lessons l
             WHERE l.id = CAST(@lessonId AS uuid)
               AND l.trainer_id IS NOT NULL
            UNION ALL
            SELECT l.instructor_id, FALSE, TRUE
              FROM lessons l
             WHERE l.id = CAST(@lessonId AS uuid)
               AND l.instructor_id IS NOT NULL
            UNION ALL
            SELECT g.primary_trainer_id, FALSE, TRUE
              FROM lessons l
              JOIN training_groups g ON g.id = l.group_id
             WHERE l.id = CAST(@lessonId AS uuid)
               AND g.primary_trainer_id IS NOT NULL
            UNION ALL
            SELECT g.primary_instructor_id, FALSE, TRUE
              FROM lessons l
              JOIN training_groups g ON g.id = l.group_id
             WHERE l.id = CAST(@lessonId AS uuid)
               AND g.primary_instructor_id IS NOT NULL
          ) r
          JOIN users u ON u.id = r.user_id AND u.archived_at IS NULL
         GROUP BY r.user_id
      '''),
      parameters: {'lessonId': lessonId},
    );
    return [
      for (final row in result)
        LessonReminderRecipient(
          userId: row[0].toString(),
          isClient: row[1] as bool,
          isStaff: row[2] as bool,
        ),
    ];
  }

  @override
  Future<bool> claim(
    Session session, {
    required String lessonId,
    required String userId,
    required DateTime lessonStartAt,
    required int minutesBefore,
  }) async {
    final result = await session.execute(
      Sql.named('''
        INSERT INTO lesson_reminders (
          lesson_id, user_id, lesson_start_at, minutes_before
        ) VALUES (
          CAST(@lessonId AS uuid), CAST(@userId AS uuid),
          CAST(@lessonStartAt AS timestamptz), @minutesBefore
        )
        ON CONFLICT (lesson_id, user_id, lesson_start_at, minutes_before)
        DO NOTHING
        RETURNING id
      '''),
      parameters: {
        'lessonId': lessonId,
        'userId': userId,
        'lessonStartAt': lessonStartAt,
        'minutesBefore': minutesBefore,
      },
    );
    return result.isNotEmpty;
  }
}
