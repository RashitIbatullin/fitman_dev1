-- Отчёт «Анализ использования оборудования».
-- Месячный снимок использует report_snapshots (report_code = 'equipment_usage');
-- одна строка — тип оборудования за месяц.

CREATE TABLE IF NOT EXISTS report_equipment_usage_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  type_id UUID NOT NULL REFERENCES equipment_types(id),
  type_name TEXT NOT NULL,
  items_count INTEGER NOT NULL DEFAULT 0,
  bookable_count INTEGER NOT NULL DEFAULT 0,
  usage_hours INTEGER NOT NULL DEFAULT 0,
  average_condition DOUBLE PRECISION NOT NULL DEFAULT 0,
  purchase_value DOUBLE PRECISION NOT NULL DEFAULT 0,
  booking_count INTEGER NOT NULL DEFAULT 0,
  booking_hours DOUBLE PRECISION NOT NULL DEFAULT 0,
  maintenance_count INTEGER NOT NULL DEFAULT 0,
  maintenance_hours DOUBLE PRECISION NOT NULL DEFAULT 0,
  PRIMARY KEY (snapshot_id, type_id),
  CONSTRAINT chk_report_equipment_usage_counts CHECK (
    items_count >= 0 AND bookable_count >= 0 AND usage_hours >= 0
    AND booking_count >= 0 AND booking_hours >= 0
    AND maintenance_count >= 0 AND maintenance_hours >= 0
  )
);

COMMENT ON TABLE report_equipment_usage_rows IS
  'Факты отчёта «Анализ использования оборудования»: тип × месяц.';

CREATE INDEX IF NOT EXISTS idx_report_equipment_usage_rows_type
  ON report_equipment_usage_rows (type_id, snapshot_id);
