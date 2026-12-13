-- Запись клиента на слот расписания к тренеру и лист ожидания.
--
-- Единица записи — слот (training_slots), а не конкретное занятие.
-- Пробное занятие — тот же слот с признаком is_trial; расписание у него
-- обычно на одну дату.

ALTER TABLE training_slots
  ADD COLUMN IF NOT EXISTS is_trial BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE IF NOT EXISTS training_slot_bookings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slot_id UUID NOT NULL REFERENCES training_slots(id) ON DELETE CASCADE,
  client_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status SMALLINT NOT NULL DEFAULT 0 CHECK (status IN (0, 3)),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (slot_id, client_id)
);

CREATE TABLE IF NOT EXISTS training_slot_waitlist (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slot_id UUID NOT NULL REFERENCES training_slots(id) ON DELETE CASCADE,
  client_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (slot_id, client_id)
);

CREATE INDEX IF NOT EXISTS idx_slot_bookings_slot
  ON training_slot_bookings (slot_id) WHERE status = 0;
CREATE INDEX IF NOT EXISTS idx_slot_waitlist_slot
  ON training_slot_waitlist (slot_id, created_at);

COMMENT ON COLUMN training_slots.is_trial IS
  'Пробное занятие: запись на слот идёт по общим правилам, обычно одна дата.';
