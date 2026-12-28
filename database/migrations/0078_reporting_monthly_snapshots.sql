-- Отчётность: месячные снимки и первый отчёт «Загрузка тренеров».
-- Всё в одной PostgreSQL, без отдельной аналитической БД.
-- Решения и формулы — docs/reporting-monthly-snapshots.md.

-- 1. История прикрепления клиентов к тренерам.
-- Текущая привязка живёт в client_profiles.trainer_id, а для отчёта нужны
-- значения на начало и конец месяца.
CREATE TABLE IF NOT EXISTS client_trainer_assignment_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  client_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  trainer_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  assigned_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  unassigned_at TIMESTAMPTZ,
  assigned_by UUID REFERENCES users(id) ON DELETE SET NULL,
  CONSTRAINT chk_client_trainer_assignment_period
    CHECK (unassigned_at IS NULL OR unassigned_at >= assigned_at)
);

COMMENT ON TABLE client_trainer_assignment_history IS
  'История привязки клиента к тренеру для месячных снимков отчётности.';

CREATE UNIQUE INDEX IF NOT EXISTS ux_client_trainer_assignment_active
  ON client_trainer_assignment_history (client_id)
  WHERE unassigned_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_client_trainer_assignment_trainer_period
  ON client_trainer_assignment_history (trainer_id, assigned_at, unassigned_at);

-- Заполняем историю текущими привязками. Начало привязки до миграции
-- известно только приблизительно — по дате создания профиля клиента.
INSERT INTO client_trainer_assignment_history (
  client_id,
  trainer_id,
  assigned_at,
  assigned_by
)
SELECT
  cp.user_id,
  cp.trainer_id,
  COALESCE(cp.created_at, NOW()),
  cp.created_by
FROM client_profiles cp
WHERE cp.trainer_id IS NOT NULL
  AND NOT EXISTS (
    SELECT 1
    FROM client_trainer_assignment_history h
    WHERE h.client_id = cp.user_id
      AND h.unassigned_at IS NULL
  );

CREATE OR REPLACE FUNCTION sync_client_trainer_assignment_history()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.trainer_id IS NOT NULL THEN
      INSERT INTO client_trainer_assignment_history (
        client_id,
        trainer_id,
        assigned_at,
        assigned_by
      )
      VALUES (
        NEW.user_id,
        NEW.trainer_id,
        COALESCE(NEW.created_at, NOW()),
        NEW.created_by
      )
      ON CONFLICT (client_id) WHERE unassigned_at IS NULL DO NOTHING;
    END IF;
    RETURN NEW;
  END IF;

  IF OLD.trainer_id IS DISTINCT FROM NEW.trainer_id THEN
    UPDATE client_trainer_assignment_history
    SET unassigned_at = GREATEST(NOW(), assigned_at)
    WHERE client_id = NEW.user_id
      AND unassigned_at IS NULL;

    IF NEW.trainer_id IS NOT NULL THEN
      INSERT INTO client_trainer_assignment_history (
        client_id,
        trainer_id,
        assigned_at,
        assigned_by
      )
      VALUES (
        NEW.user_id,
        NEW.trainer_id,
        NOW(),
        COALESCE(NEW.updated_by, NEW.created_by)
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_client_trainer_assignment_insert ON client_profiles;
CREATE TRIGGER trg_client_trainer_assignment_insert
  AFTER INSERT ON client_profiles
  FOR EACH ROW
  EXECUTE FUNCTION sync_client_trainer_assignment_history();

DROP TRIGGER IF EXISTS trg_client_trainer_assignment_update ON client_profiles;
CREATE TRIGGER trg_client_trainer_assignment_update
  AFTER UPDATE OF trainer_id ON client_profiles
  FOR EACH ROW
  EXECUTE FUNCTION sync_client_trainer_assignment_history();

-- 2. Шапка месячного снимка.
CREATE TABLE IF NOT EXISTS report_snapshots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  report_code TEXT NOT NULL,
  period_month DATE NOT NULL,
  period_start DATE NOT NULL,
  period_end DATE NOT NULL,
  timezone TEXT NOT NULL,
  is_final BOOLEAN NOT NULL DEFAULT FALSE,
  generated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  generated_by UUID REFERENCES users(id) ON DELETE SET NULL,
  row_count INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT chk_report_snapshots_month
    CHECK (period_month = date_trunc('month', period_month)::date),
  CONSTRAINT chk_report_snapshots_period
    CHECK (period_start = period_month AND period_end >= period_start),
  CONSTRAINT chk_report_snapshots_row_count CHECK (row_count >= 0),
  UNIQUE (report_code, period_month)
);

COMMENT ON TABLE report_snapshots IS
  'Шапка месячного снимка отчёта: один актуальный снимок на отчёт и месяц.';

CREATE INDEX IF NOT EXISTS idx_report_snapshots_month
  ON report_snapshots (period_month DESC);

-- 3. Строки отчёта «Загрузка тренеров».
CREATE TABLE IF NOT EXISTS report_trainer_load_rows (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  trainer_id UUID NOT NULL REFERENCES users(id),
  trainer_name TEXT NOT NULL,
  trainer_archived BOOLEAN NOT NULL DEFAULT FALSE,
  completed_lessons INTEGER NOT NULL DEFAULT 0,
  completed_minutes INTEGER NOT NULL DEFAULT 0,
  planned_lessons INTEGER NOT NULL DEFAULT 0,
  cancelled_lessons INTEGER NOT NULL DEFAULT 0,
  individual_lessons INTEGER NOT NULL DEFAULT 0,
  group_lessons INTEGER NOT NULL DEFAULT 0,
  clients_start INTEGER NOT NULL DEFAULT 0,
  clients_end INTEGER NOT NULL DEFAULT 0,
  active_clients INTEGER NOT NULL DEFAULT 0,
  service_revenue NUMERIC(14, 2) NOT NULL DEFAULT 0,
  club_card_revenue NUMERIC(14, 2) NOT NULL DEFAULT 0,
  total_revenue NUMERIC(14, 2) NOT NULL DEFAULT 0,
  avg_revenue_per_client NUMERIC(14, 2) NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT ux_report_trainer_load_rows_snapshot_trainer
    UNIQUE (snapshot_id, trainer_id),
  CONSTRAINT chk_report_trainer_load_non_negative CHECK (
    completed_lessons >= 0
    AND completed_minutes >= 0
    AND planned_lessons >= 0
    AND cancelled_lessons >= 0
    AND individual_lessons >= 0
    AND group_lessons >= 0
    AND clients_start >= 0
    AND clients_end >= 0
    AND active_clients >= 0
    AND service_revenue >= 0
    AND club_card_revenue >= 0
    AND total_revenue >= 0
    AND avg_revenue_per_client >= 0
  )
);

COMMENT ON TABLE report_trainer_load_rows IS
  'Снимок показателей загрузки и эффективности тренеров за месяц.';

COMMENT ON COLUMN report_trainer_load_rows.completed_minutes IS
  'Минуты проведённых занятий по плановой длительности (как в табелях).';

CREATE INDEX IF NOT EXISTS idx_report_trainer_load_rows_trainer
  ON report_trainer_load_rows (trainer_id, snapshot_id);

-- 4. Права новой сущности «Отчёты» в уже заполненной матрице.
-- Для пустой матрицы те же права придут из AccessPolicy при первом заполнении.
WITH grants(role_name, action) AS (
  VALUES
    ('admin', 'view'),
    ('admin', 'create'),
    ('admin', 'edit'),
    ('admin', 'archive'),
    ('manager', 'view')
)
INSERT INTO role_permissions (role_name, permission, allowed, updated_at)
SELECT
  grants.role_name,
  'reports.' || grants.action,
  TRUE,
  NOW()
FROM grants
WHERE EXISTS (SELECT 1 FROM role_permissions)
ON CONFLICT (role_name, permission) DO NOTHING;
