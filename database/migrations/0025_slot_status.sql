-- Статус слота: черновик («Оформление») и опубликованный («К исполнению»).
--
-- Уведомления об отмене/переносе отправляются только по опубликованным
-- занятиям. Архив остаётся отдельным состоянием (`archived_at`).

ALTER TABLE training_slots
  ADD COLUMN IF NOT EXISTS status SMALLINT NOT NULL DEFAULT 1;

ALTER TABLE training_slots
  DROP CONSTRAINT IF EXISTS training_slots_status_check,
  ADD CONSTRAINT training_slots_status_check CHECK (status IN (1, 2));

-- Существующие слоты уже работают — считаем их опубликованными.
UPDATE training_slots SET status = 2 WHERE status = 1;

ALTER TABLE lessons
  ADD COLUMN IF NOT EXISTS published_at TIMESTAMPTZ;

-- Существующие занятия тоже считаем опубликованными, иначе они перестанут
-- уведомлять и попадут в черновики.
UPDATE lessons
   SET published_at = COALESCE(created_at, start_plan_at, NOW())
 WHERE published_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_lessons_published
  ON lessons (training_slot_id, published_at)
  WHERE published_at IS NOT NULL;

COMMENT ON COLUMN training_slots.status IS
  '1 — Оформление (черновик), 2 — К исполнению (опубликован)';
COMMENT ON COLUMN lessons.published_at IS
  'Когда занятие опубликовано; NULL — черновик, уведомления не отправляются';
