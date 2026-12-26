-- Уведомления о новых сообщениях в чатах: привязка к чату и переход из
-- колокольчика в переписку. На один чат у пользователя — одно непрочитанное
-- уведомление (повторное сообщение обновляет его).
ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS chat_id UUID REFERENCES chats(id) ON DELETE CASCADE;

CREATE INDEX IF NOT EXISTS idx_notifications_chat_unread
  ON notifications (user_id, chat_id)
  WHERE chat_id IS NOT NULL AND read_at IS NULL;

COMMENT ON COLUMN notifications.chat_id IS
  'Чат, к которому относится уведомление (новое сообщение); NULL для остальных.';
