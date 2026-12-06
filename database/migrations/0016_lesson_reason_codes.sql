-- Причины отмены и переноса занятия — коды из справочника, а не свободный
-- текст. Свободный текст остаётся комментарием: так причины можно
-- анализировать и одинаково показывать в UI.

ALTER TABLE lessons
  ADD COLUMN IF NOT EXISTS cancel_reason_code TEXT;

ALTER TABLE lesson_events
  ADD COLUMN IF NOT EXISTS reason_code TEXT;

CREATE INDEX IF NOT EXISTS idx_lessons_cancel_reason_code
  ON lessons (cancel_reason_code) WHERE cancel_reason_code IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_lesson_events_reason_code
  ON lesson_events (reason_code) WHERE reason_code IS NOT NULL;

COMMENT ON COLUMN lessons.cancel_reason_code IS
  'Код причины отмены: client_request, client_illness, trainer_illness, '
  'trainer_unavailable, center_closure, room_closure, equipment_unavailable, '
  'admin, other';
COMMENT ON COLUMN lesson_events.reason_code IS
  'Код причины события: для cancel — из справочника отмены, '
  'для reschedule/room_change — из справочника переноса';
