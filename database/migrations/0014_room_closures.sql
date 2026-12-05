-- Разовые закрытия помещений: приостановка эксплуатации и техническое
-- закрытие (ремонт, авария, санитарная обработка).
--
-- Праздничных видов у помещения нет. Недельный график помещения
-- (room_schedules) не меняется: закрытие действует поверх него на интервал.
-- Попадающие в интервал занятия отменяются с причиной и записью в историю.

CREATE TABLE IF NOT EXISTS room_closures (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  room_id UUID NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
  -- 1 приостановка эксплуатации, 2 техническое закрытие (ремонт/авария)
  kind SMALLINT NOT NULL CHECK (kind IN (1, 2)),
  title TEXT NOT NULL,
  reason TEXT NOT NULL,
  starts_at TIMESTAMPTZ NOT NULL,
  -- NULL — закрытие без известной даты окончания
  ends_at TIMESTAMPTZ,
  -- 1 действует, 2 отменено
  status SMALLINT NOT NULL DEFAULT 1 CHECK (status IN (1, 2)),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  cancelled_at TIMESTAMPTZ,
  cancelled_by UUID REFERENCES users(id),
  cancel_reason TEXT,
  company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000',
  CONSTRAINT chk_room_closure_period
    CHECK (ends_at IS NULL OR ends_at > starts_at)
);

CREATE INDEX IF NOT EXISTS idx_room_closures_period
  ON room_closures (room_id, starts_at, ends_at) WHERE status = 1;
CREATE INDEX IF NOT EXISTS idx_room_closures_status
  ON room_closures (status, starts_at DESC);

COMMENT ON TABLE room_closures IS
  'Разовые закрытия помещений: приостановка эксплуатации и техзакрытие.';
COMMENT ON COLUMN room_closures.kind IS
  '1 приостановка эксплуатации, 2 техническое закрытие (ремонт/авария)';

-- Какое закрытие помещения отменило занятие: для отчёта и аудита.
ALTER TABLE lessons
  ADD COLUMN IF NOT EXISTS room_closure_id UUID REFERENCES room_closures(id)
    ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_lessons_room_closure
  ON lessons (room_closure_id) WHERE room_closure_id IS NOT NULL;
