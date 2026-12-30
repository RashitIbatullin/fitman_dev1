-- В отчёте «Анализ использования оборудования» стоимость закупки не выводится:
-- амортизация и финансовый учёт оборудования в системе не ведутся.
ALTER TABLE report_equipment_usage_rows
  DROP COLUMN IF EXISTS purchase_value;
