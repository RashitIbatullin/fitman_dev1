-- Корпоративные брони слотов под юрлицо.
-- MVP: периодическая бронь зала/зоны и/или тренера без создания занятий.

ALTER TABLE partner_companies
  ADD COLUMN IF NOT EXISTS inn TEXT,
  ADD COLUMN IF NOT EXISTS contact_name TEXT,
  ADD COLUMN IF NOT EXISTS contact_phone TEXT,
  ADD COLUMN IF NOT EXISTS contact_email TEXT,
  ADD COLUMN IF NOT EXISTS contract_number TEXT,
  ADD COLUMN IF NOT EXISTS contract_starts_on DATE,
  ADD COLUMN IF NOT EXISTS contract_ends_on DATE;

CREATE TABLE IF NOT EXISTS corporate_slot_bookings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  partner_company_id UUID NOT NULL
    REFERENCES partner_companies(id) ON DELETE CASCADE,
  room_id UUID REFERENCES rooms(id),
  room_zone_id UUID REFERENCES room_zones(id),
  trainer_id UUID REFERENCES users(id),
  instructor_id UUID REFERENCES users(id),
  title TEXT NOT NULL,
  purpose TEXT,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  weekdays SMALLINT[] NOT NULL,
  start_time TIME WITHOUT TIME ZONE NOT NULL,
  duration_minutes INTEGER NOT NULL,
  capacity INTEGER NOT NULL DEFAULT 1,
  price_per_session NUMERIC(12, 2) NOT NULL DEFAULT 0,
  payment_status SMALLINT NOT NULL DEFAULT 0,
  status SMALLINT NOT NULL DEFAULT 1,
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  archived_at TIMESTAMPTZ,
  archived_by UUID REFERENCES users(id),
  CONSTRAINT chk_corporate_booking_period
    CHECK (period_end >= period_start),
  CONSTRAINT chk_corporate_booking_duration
    CHECK (duration_minutes >= 15 AND duration_minutes <= 480),
  CONSTRAINT chk_corporate_booking_capacity
    CHECK (capacity >= 1),
  CONSTRAINT chk_corporate_booking_price
    CHECK (price_per_session >= 0),
  CONSTRAINT chk_corporate_booking_weekdays
    CHECK (
      COALESCE(array_length(weekdays, 1), 0) >= 1
      AND weekdays <@ ARRAY[1, 2, 3, 4, 5, 6, 7]::smallint[]
    ),
  CONSTRAINT chk_corporate_booking_payment_status
    CHECK (payment_status IN (0, 1, 2)),
  CONSTRAINT chk_corporate_booking_status
    CHECK (status IN (1, 2)),
  CONSTRAINT chk_corporate_booking_source
    CHECK (room_id IS NOT NULL OR trainer_id IS NOT NULL OR instructor_id IS NOT NULL)
);

CREATE INDEX IF NOT EXISTS idx_corporate_booking_company
  ON corporate_slot_bookings (partner_company_id, status, archived_at);

CREATE INDEX IF NOT EXISTS idx_corporate_booking_period
  ON corporate_slot_bookings (period_start, period_end)
  WHERE archived_at IS NULL AND status = 1;

CREATE INDEX IF NOT EXISTS idx_corporate_booking_room
  ON corporate_slot_bookings (room_id, period_start, period_end)
  WHERE archived_at IS NULL AND status = 1;

CREATE INDEX IF NOT EXISTS idx_corporate_booking_trainer
  ON corporate_slot_bookings (trainer_id, period_start, period_end)
  WHERE archived_at IS NULL AND status = 1;

COMMENT ON TABLE corporate_slot_bookings IS
  'Брони зала/зоны/тренера под юридическое лицо (компанию-партнёра).';
COMMENT ON COLUMN corporate_slot_bookings.weekdays IS
  'Дни недели по ISO: 1 — понедельник, 7 — воскресенье.';
