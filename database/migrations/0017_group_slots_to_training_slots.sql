-- Перевод групповых слотов с group_schedule_slots на обобщённые
-- training_slots + schedule_slots. Старая таблица не удаляется, но код
-- перестаёт её использовать.
--
-- Один group_schedule_slots превращается в один training_slot формата 3
-- с одним окном schedule_slots: так сохраняются разные длительности окон
-- и их независимое редактирование.

ALTER TABLE training_slots
  ADD COLUMN IF NOT EXISTS legacy_group_schedule_slot_id UUID
    REFERENCES group_schedule_slots(id) ON DELETE SET NULL;

CREATE UNIQUE INDEX IF NOT EXISTS ux_training_slots_legacy_group_schedule
  ON training_slots(legacy_group_schedule_slot_id)
  WHERE legacy_group_schedule_slot_id IS NOT NULL;

INSERT INTO training_slots (
  format, trainer_id, instructor_id, venue_type, room_id,
  capacity_min, capacity_max, duration_minutes,
  group_id, plan_id, is_active,
  legacy_group_schedule_slot_id, created_by, updated_by
)
SELECT
  3,
  g.primary_trainer_id,
  g.primary_instructor_id,
  1,
  NULL,
  1,
  GREATEST(2, g.max_participants),
  GREATEST(
    5,
    LEAST(
      480,
      ROUND(EXTRACT(EPOCH FROM (gs.end_time - gs.start_time)) / 60)::int
    )
  ),
  g.id,
  g.program_id,
  (COALESCE(gs.is_active, TRUE) AND COALESCE(g.is_active, TRUE)),
  gs.id,
  g.created_by,
  g.created_by
FROM group_schedule_slots gs
JOIN training_groups g ON g.id = gs.group_id
JOIN training_group_types t ON t.id = g.training_group_type_id
WHERE t.name = 'group'
  AND g.archived_at IS NULL
  AND NOT EXISTS (
    SELECT 1 FROM training_slots s
    WHERE s.legacy_group_schedule_slot_id = gs.id
  );

INSERT INTO schedule_slots (
  training_slot_id, day_of_week, start_time, end_time, is_active
)
SELECT
  s.id,
  gs.day_of_week,
  gs.start_time,
  gs.end_time,
  COALESCE(gs.is_active, TRUE)
FROM training_slots s
JOIN group_schedule_slots gs ON gs.id = s.legacy_group_schedule_slot_id
WHERE NOT EXISTS (
  SELECT 1 FROM schedule_slots x
  WHERE x.training_slot_id = s.id
);

COMMENT ON TABLE group_schedule_slots IS
  'Устарело: групповые слоты перенесены в training_slots + schedule_slots.';
