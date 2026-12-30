-- Отчёт «Табель для расчёта зарплаты» (расширенная версия табеля).
-- Месячный снимок использует report_snapshots (report_code = 'payroll').

CREATE TABLE IF NOT EXISTS report_payroll_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  employee_id UUID NOT NULL REFERENCES users(id),
  employee_name TEXT NOT NULL,
  worked_minutes INTEGER NOT NULL DEFAULT 0,
  lesson_count INTEGER NOT NULL DEFAULT 0,
  individual_lessons INTEGER NOT NULL DEFAULT 0,
  group_lessons INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (snapshot_id, employee_id),
  CONSTRAINT chk_report_payroll_counts CHECK (
    worked_minutes >= 0 AND lesson_count >= 0
    AND individual_lessons >= 0 AND group_lessons >= 0
  )
);

COMMENT ON TABLE report_payroll_rows IS
  'Факты расчётного табеля: сотрудник × месяц, часы и занятия по видам.';

CREATE INDEX IF NOT EXISTS idx_report_payroll_rows_employee
  ON report_payroll_rows (employee_id, snapshot_id);
