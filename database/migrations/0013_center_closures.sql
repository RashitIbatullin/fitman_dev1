-- Разовые закрытия центра: внезапный праздничный выходной, административная
-- приостановка деятельности, техническое закрытие.
--
-- Недельное расписание (work_schedules) не меняется: закрытие — исключение
-- на конкретный интервал, поэтому не требует править график и не конфликтует
-- с расписаниями помещений и групп. Попадающие в интервал занятия
-- отменяются осознанно, с причиной и записью в историю.

CREATE TABLE IF NOT EXISTS center_closures (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  -- 1 праздничный выходной, 2 приостановка деятельности, 3 техническое закрытие
  kind SMALLINT NOT NULL CHECK (kind IN (1, 2, 3)),
  title TEXT NOT NULL,
  reason TEXT NOT NULL,
  starts_at TIMESTAMPTZ NOT NULL,
  -- NULL — закрытие без известной даты окончания («до особого распоряжения»)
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
  CONSTRAINT chk_center_closure_period
    CHECK (ends_at IS NULL OR ends_at > starts_at)
);

CREATE INDEX IF NOT EXISTS idx_center_closures_period
  ON center_closures (starts_at, ends_at) WHERE status = 1;
CREATE INDEX IF NOT EXISTS idx_center_closures_status
  ON center_closures (status, starts_at DESC);

COMMENT ON TABLE center_closures IS
  'Разовые закрытия центра: праздники, приостановка, техзакрытие.';
COMMENT ON COLUMN center_closures.kind IS
  '1 праздничный выходной, 2 приостановка деятельности, 3 техническое закрытие';
COMMENT ON COLUMN center_closures.status IS
  '1 действует, 2 отменено; отмена не восстанавливает уже отменённые занятия';

-- Какое закрытие отменило занятие: для отчёта и будущего восстановления.
ALTER TABLE lessons
  ADD COLUMN IF NOT EXISTS closure_id UUID REFERENCES center_closures(id)
    ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_lessons_closure
  ON lessons (closure_id) WHERE closure_id IS NOT NULL;

