-- Отчёт «Услуги и пакеты».
-- Месячный снимок использует report_snapshots (report_code = 'service_sales').

CREATE TABLE IF NOT EXISTS report_service_sales_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  service_id UUID NOT NULL REFERENCES services(id),
  service_name TEXT NOT NULL,
  service_type TEXT NOT NULL DEFAULT 'Прочие услуги',
  sold_count INTEGER NOT NULL DEFAULT 0,
  paid_count INTEGER NOT NULL DEFAULT 0,
  revenue DOUBLE PRECISION NOT NULL DEFAULT 0,
  total_uses INTEGER NOT NULL DEFAULT 0,
  used_uses INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (snapshot_id, service_id),
  CONSTRAINT chk_report_service_sales_counts CHECK (
    sold_count >= 0 AND paid_count >= 0 AND revenue >= 0
    AND total_uses >= 0 AND used_uses >= 0
  )
);

COMMENT ON TABLE report_service_sales_rows IS
  'Продажи услуг и пакетов по услугам за месяц (неархивные оформления).';

CREATE INDEX IF NOT EXISTS idx_report_service_sales_service
  ON report_service_sales_rows (service_id, snapshot_id);
