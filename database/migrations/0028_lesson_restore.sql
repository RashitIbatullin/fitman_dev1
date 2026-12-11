-- Восстановление занятий после снятия разового закрытия центра или помещения.
--
-- Отмена закрытия возвращает обычный график, но не трогает уже отменённые
-- занятия: администратор решает, восстанавливать их или создавать серию
-- заново. Восстановление фиксируется на занятии, а `closure_id` /
-- `room_closure_id` остаются: по ним видно, какое закрытие отменило занятие,
-- даже после восстановления. Счётчик «Отменено занятий» учитывает только
-- занятия без `restored_at`.

ALTER TABLE lessons
  ADD COLUMN IF NOT EXISTS restored_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS restored_by UUID REFERENCES users(id);

CREATE INDEX IF NOT EXISTS idx_lessons_restored
  ON lessons (restored_at) WHERE restored_at IS NOT NULL;

COMMENT ON COLUMN lessons.restored_at IS
  'Когда занятие восстановлено после снятия закрытия; NULL — не восстанавливали.';
COMMENT ON COLUMN lessons.restored_by IS
  'Кто восстановил занятие после снятия закрытия.';
