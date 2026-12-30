-- Отчёт «Динамика клиентской базы».
-- Месячный снимок использует общую report_snapshots (report_code =
-- 'client_dynamics'), а факты хранит по клиентам: это позволяет считать
-- уникальных активных за квартал/год и фильтровать по менеджеру.
-- Формулы — docs/reporting-client-dynamics.md.

CREATE TABLE IF NOT EXISTS report_client_dynamics_clients (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  client_id UUID NOT NULL REFERENCES users(id),
  is_new BOOLEAN NOT NULL DEFAULT FALSE,
  is_active BOOLEAN NOT NULL DEFAULT FALSE,
  is_churned BOOLEAN NOT NULL DEFAULT FALSE,
  in_base_end BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT ux_report_client_dynamics_clients_snapshot_client
    UNIQUE (snapshot_id, client_id),
  CONSTRAINT chk_report_client_dynamics_clients_flag CHECK (
    is_new OR is_active OR is_churned OR in_base_end
  )
);

COMMENT ON TABLE report_client_dynamics_clients IS
  'Факты отчёта «Динамика клиентской базы»: клиент × месячный снимок.';

COMMENT ON COLUMN report_client_dynamics_clients.is_churned IS
  'Клиент из базы на конец месяца с последней посещаемостью раньше конца месяца − 30 дней.';

CREATE INDEX IF NOT EXISTS idx_report_client_dynamics_clients_snapshot
  ON report_client_dynamics_clients (snapshot_id);

CREATE INDEX IF NOT EXISTS idx_report_client_dynamics_clients_client
  ON report_client_dynamics_clients (client_id, snapshot_id);
