-- Уведомления пользователя: в приложении, без внешней доставки.
--
-- Запись создаётся в той же транзакции, что и отмена/перенос занятия,
-- чтобы уведомление не разошлось с фактическим состоянием.

CREATE TABLE IF NOT EXISTS notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type TEXT NOT NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  lesson_id UUID REFERENCES lessons(id) ON DELETE SET NULL,
  lesson_start_at TIMESTAMPTZ,
  read_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000'
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_created
  ON notifications (user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_notifications_user_unread
  ON notifications (user_id, created_at DESC)
  WHERE read_at IS NULL;

COMMENT ON TABLE notifications IS
  'Уведомления в приложении: отмена, перенос, закрытие.';
COMMENT ON COLUMN notifications.type IS
  'lesson_cancelled, lesson_rescheduled, lesson_room_changed, closure_cancelled';
COMMENT ON COLUMN notifications.lesson_start_at IS
  'Время занятия на момент события — для текста и перехода в карточку';
