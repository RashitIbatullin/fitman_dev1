-- Журнал напоминаний о занятиях, чтобы не отправлять одно и то же
-- напоминание повторно при периодическом опросе.

CREATE TABLE IF NOT EXISTS lesson_reminders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  lesson_id UUID NOT NULL REFERENCES lessons(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  lesson_start_at TIMESTAMPTZ NOT NULL,
  minutes_before INT NOT NULL,
  sent_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (lesson_id, user_id, lesson_start_at, minutes_before)
);

CREATE INDEX IF NOT EXISTS idx_lesson_reminders_lesson
  ON lesson_reminders (lesson_id);

COMMENT ON TABLE lesson_reminders IS
  'Отправленные напоминания о занятиях: защита от повторов';
COMMENT ON COLUMN lesson_reminders.minutes_before IS
  'За сколько минут до занятия отправлено напоминание';
