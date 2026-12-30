-- Отчёт «Обслуживание оборудования» (затраты на обслуживание в часах).
-- Месячный снимок использует report_snapshots (report_code = 'maintenance').

CREATE TABLE IF NOT EXISTS report_maintenance_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  type_id UUID NOT NULL REFERENCES equipment_types(id),
  type_name TEXT NOT NULL,
  maintenance_count INTEGER NOT NULL DEFAULT 0,
  completed_count INTEGER NOT NULL DEFAULT 0,
  actual_hours DOUBLE PRECISION NOT NULL DEFAULT 0,
  standard_hours DOUBLE PRECISION NOT NULL DEFAULT 0,
  downtime_hours DOUBLE PRECISION NOT NULL DEFAULT 0,
  PRIMARY KEY (snapshot_id, type_id),
  CONSTRAINT chk_report_maintenance_counts CHECK (
    maintenance_count >= 0 AND completed_count >= 0
    AND actual_hours >= 0 AND standard_hours >= 0 AND downtime_hours >= 0
  )
);

COMMENT ON TABLE report_maintenance_rows IS
  'Факты обслуживания оборудования: тип × месяц, трудозатраты и простои.';

CREATE INDEX IF NOT EXISTS idx_report_maintenance_rows_type
  ON report_maintenance_rows (type_id, snapshot_id);
