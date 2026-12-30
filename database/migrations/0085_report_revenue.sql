-- Отчёт «Выручка и платежи».
-- Месячный снимок использует report_snapshots (report_code = 'revenue');
-- одна строка — одна оплаченная продажа услуги или клубной карты.

CREATE TABLE IF NOT EXISTS report_revenue_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  sale_id UUID NOT NULL,
  kind SMALLINT NOT NULL CHECK (kind IN (1, 2)),
  title TEXT NOT NULL DEFAULT 'Прочие услуги',
  amount NUMERIC(14, 2) NOT NULL CHECK (amount >= 0),
  PRIMARY KEY (snapshot_id, sale_id, kind)
);

COMMENT ON TABLE report_revenue_rows IS
  'Факты выручки: 1 — оплаченная услуга, 2 — оплаченная клубная карта.';

CREATE INDEX IF NOT EXISTS idx_report_revenue_rows_kind
  ON report_revenue_rows (snapshot_id, kind);
