-- Управление занятиями и слотами: отмена, перенос, архивация,
-- история событий занятия и требуемое оборудование слота.
--
-- Миграция аддитивная: существующие слоты и занятия продолжают работать.

-- Оборудование, которое нужно занятию слота: типы из equipment_types.
-- Конкретные экземпляры подбираются и бронируются при создании занятия.
ALTER TABLE training_slots
  ADD COLUMN IF NOT EXISTS equipment_type_ids UUID[] NOT NULL DEFAULT '{}';

-- Отмена занятия: причина обязательна (ТЗ: примечание для canceled/frozen).
ALTER TABLE lessons
  ADD COLUMN IF NOT EXISTS cancel_reason TEXT,
  ADD COLUMN IF NOT EXISTS cancelled_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS cancelled_by UUID REFERENCES users(id);

-- Индексы под проверки пересечений и ленту занятий слота.
CREATE INDEX IF NOT EXISTS idx_lessons_trainer_start
  ON lessons (trainer_id, start_plan_at) WHERE archived_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_lessons_instructor_start
  ON lessons (instructor_id, start_plan_at) WHERE archived_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_lessons_client_start
  ON lessons (client_id, start_plan_at) WHERE archived_at IS NULL;
CREATE INDEX IF NOT EXISTS idx_lessons_slot_start
  ON lessons (training_slot_id, start_plan_at);

-- Доменная история занятия: отмена, перенос, смена зала, восстановление.
-- Используется карточкой занятия, уведомлениями и отчётом по отменам.
CREATE TABLE IF NOT EXISTS lesson_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  lesson_id UUID NOT NULL REFERENCES lessons(id) ON DELETE CASCADE,
  event_type TEXT NOT NULL CHECK (
    event_type IN ('created', 'cancel', 'reschedule', 'room_change', 'restore')
  ),
  old_start_at TIMESTAMPTZ,
  new_start_at TIMESTAMPTZ,
  old_room_id UUID REFERENCES rooms(id),
  new_room_id UUID REFERENCES rooms(id),
  reason TEXT,
  changed_by UUID REFERENCES users(id),
  changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  notified_at TIMESTAMPTZ,
  request_id UUID,
  company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000'
);

CREATE INDEX IF NOT EXISTS idx_lesson_events_lesson
  ON lesson_events (lesson_id, changed_at DESC);
CREATE INDEX IF NOT EXISTS idx_lesson_events_changed_at
  ON lesson_events (changed_at);

-- Участник занятия: расшифровка статуса для API и UI.
COMMENT ON COLUMN lesson_participants.status IS
  '0 запланирован, 1 пришёл, 2 не пришёл, 3 отменён, 4 пробный';

-- Оборудование: бронь занятия ссылается на урок без FK; чистим «осиротевшие»
-- брони, если урок удалён миграцией или вручную.
CREATE INDEX IF NOT EXISTS idx_equipment_bookings_lesson
  ON equipment_bookings (lesson_id) WHERE lesson_id IS NOT NULL;

COMMENT ON TABLE lesson_events IS
  'История изменений занятия: создание, отмена, перенос, смена зала.';
