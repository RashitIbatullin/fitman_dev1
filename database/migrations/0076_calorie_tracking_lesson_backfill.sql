-- Связываем старые записи учёта калорий с завершёнными занятиями:
-- до появления lesson_id занятие определялось по дате, клиенту и названию.
-- После этого уже внесённые занятия перестают предлагаться при создании.

WITH candidates AS (
  SELECT
    e.id AS entry_id,
    l.id AS lesson_id,
    ROW_NUMBER() OVER (
      PARTITION BY e.id
      ORDER BY (l.start_plan_at = e.date) DESC, l.id
    ) AS entry_rank,
    ROW_NUMBER() OVER (
      PARTITION BY l.id
      ORDER BY e.created_at, e.id
    ) AS lesson_rank
  FROM calorie_tracking_entries e
  JOIN lessons l
    ON l.archived_at IS NULL
   AND l.complete = 1
   AND l.start_plan_at = e.date
   AND (
     l.client_id = e.user_id
     OR EXISTS (
       SELECT 1
       FROM lesson_participants lp
       WHERE lp.lesson_id = l.id
         AND lp.client_id = e.user_id
         AND lp.status <> 3
     )
   )
  WHERE e.lesson_id IS NULL
    AND e.archived_at IS NULL
    AND l.published_at IS NOT NULL
)
UPDATE calorie_tracking_entries e
   SET lesson_id = c.lesson_id
  FROM candidates c
 WHERE e.id = c.entry_id
   AND c.entry_rank = 1
   AND c.lesson_rank = 1
   AND e.lesson_id IS NULL;
