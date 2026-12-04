-- Перенос старых individual/semi training_groups в обобщённые слоты.
-- Сами группы не удаляем: они остаются для аудита и обратной совместимости.

ALTER TABLE training_slots
  ADD COLUMN IF NOT EXISTS legacy_group_id UUID REFERENCES training_groups(id) ON DELETE SET NULL;

CREATE UNIQUE INDEX IF NOT EXISTS ux_training_slots_legacy_group
  ON training_slots(legacy_group_id)
  WHERE legacy_group_id IS NOT NULL;

INSERT INTO training_slots (
  format, trainer_id, instructor_id, venue_type, room_id,
  capacity_min, capacity_max, duration_minutes,
  group_id, plan_id, legacy_group_id, created_by
)
SELECT
  CASE t.name WHEN 'individual' THEN 1 ELSE 2 END,
  g.primary_trainer_id,
  g.primary_instructor_id,
  1,
  NULL,
  CASE t.name WHEN 'individual' THEN 1 ELSE 2 END,
  g.max_participants,
  COALESCE(
    (
      SELECT GREATEST(
        5,
        LEAST(
          480,
          EXTRACT(EPOCH FROM (gs.end_time - gs.start_time)) / 60
        )
      )
      FROM group_schedule_slots gs
      WHERE gs.group_id = g.id AND gs.is_active = TRUE
      ORDER BY gs.day_of_week
      LIMIT 1
    ),
    60
  )::INT,
  NULL,
  g.program_id,
  g.id,
  g.created_by
FROM training_groups g
JOIN training_group_types t ON t.id = g.training_group_type_id
WHERE t.name IN ('individual', 'semi_personal')
  AND g.archived_at IS NULL
  AND NOT EXISTS (
    SELECT 1 FROM training_slots s WHERE s.legacy_group_id = g.id
  );

INSERT INTO schedule_slots (
  training_slot_id, day_of_week, start_time, end_time, is_active
)
SELECT
  s.id, gs.day_of_week, gs.start_time, gs.end_time, gs.is_active
FROM group_schedule_slots gs
JOIN training_slots s ON s.legacy_group_id = gs.group_id
WHERE NOT EXISTS (
  SELECT 1 FROM schedule_slots x
  WHERE x.training_slot_id = s.id
    AND x.day_of_week = gs.day_of_week
    AND x.start_time = gs.start_time
);
