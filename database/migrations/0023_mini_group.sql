-- Мини-группа: формат 2 расширен до 6 человек, общая программа
-- и подгруппы (станции) для круговой работы.
--
-- Значения format не меняются: 1 — индивидуальный, 2 — мини-группа,
-- 3 — групповой.

ALTER TABLE training_slots
  DROP CONSTRAINT IF EXISTS training_slots_check1;

ALTER TABLE training_slots
  ADD CONSTRAINT training_slots_format_capacity_check CHECK (
    (format = 1 AND capacity_max = 1)
    OR (format = 2 AND capacity_max BETWEEN 2 AND 6)
    OR (format = 3 AND capacity_max >= 2)
  );

ALTER TABLE training_slots
  ADD COLUMN IF NOT EXISTS program_mode SMALLINT NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS subgroup_count SMALLINT NOT NULL DEFAULT 1;

ALTER TABLE training_slots
  DROP CONSTRAINT IF EXISTS training_slots_program_mode_check,
  ADD CONSTRAINT training_slots_program_mode_check
    CHECK (program_mode IN (1, 2)),
  DROP CONSTRAINT IF EXISTS training_slots_subgroup_count_check,
  ADD CONSTRAINT training_slots_subgroup_count_check
    CHECK (subgroup_count BETWEEN 1 AND 3);

ALTER TABLE lessons
  ADD COLUMN IF NOT EXISTS subgroup_count SMALLINT;

ALTER TABLE lesson_participants
  ADD COLUMN IF NOT EXISTS subgroup SMALLINT;

ALTER TABLE lesson_participants
  DROP CONSTRAINT IF EXISTS lesson_participants_subgroup_check,
  ADD CONSTRAINT lesson_participants_subgroup_check
    CHECK (subgroup IS NULL OR subgroup BETWEEN 1 AND 3);

CREATE INDEX IF NOT EXISTS idx_lesson_participants_subgroup
  ON lesson_participants (lesson_id, subgroup)
  WHERE subgroup IS NOT NULL;

COMMENT ON COLUMN training_slots.program_mode IS
  '1 — у каждого участника своя программа, 2 — общая программа мини-группы';
COMMENT ON COLUMN training_slots.subgroup_count IS
  'Число подгрупп/станций для круговой работы: 1 — без деления';
COMMENT ON COLUMN lessons.subgroup_count IS
  'Снимок числа подгрупп на момент создания занятия';
COMMENT ON COLUMN lesson_participants.subgroup IS
  'Номер подгруппы/станции участника, 1..3';
