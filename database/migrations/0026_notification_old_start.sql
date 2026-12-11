-- Старое время занятия для уведомлений о переносе.
ALTER TABLE notifications
  ADD COLUMN IF NOT EXISTS old_start_at timestamptz;
