-- Отчёт «Продажи клубных карт».
-- Месячный снимок использует report_snapshots (report_code = 'club_card_sales').

CREATE TABLE IF NOT EXISTS report_club_card_sales_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  tariff_id UUID NOT NULL,
  tariff_name TEXT NOT NULL,
  sold_count INTEGER NOT NULL DEFAULT 0,
  paid_count INTEGER NOT NULL DEFAULT 0,
  revenue DOUBLE PRECISION NOT NULL DEFAULT 0,
  PRIMARY KEY (snapshot_id, tariff_id),
  CONSTRAINT chk_report_club_card_sales_counts CHECK (
    sold_count >= 0 AND paid_count >= 0 AND revenue >= 0
  )
);

COMMENT ON TABLE report_club_card_sales_rows IS
  'Продажи клубных карт по тарифам за месяц (неархивные карты).';

CREATE INDEX IF NOT EXISTS idx_report_club_card_sales_tariff
  ON report_club_card_sales_rows (tariff_id, snapshot_id);
