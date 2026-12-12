-- Уведомления об объявлениях группы должны быть привязаны к группе,
-- чтобы список групп показывал непрочитанные объявления конкретного
-- пользователя, а автору собственное объявление счётчик не наращивало.

ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS group_id UUID REFERENCES training_groups(id)
    ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_notifications_group_unread
  ON notifications (user_id, group_id)
  WHERE group_id IS NOT NULL AND read_at IS NULL;

COMMENT ON COLUMN notifications.group_id IS
  'Группа события (объявление группы); NULL для уведомлений о занятиях.';
