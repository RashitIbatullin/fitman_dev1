-- Отчёт «Посещаемость и прогресс клиентов».
-- Месячный снимок использует report_snapshots (report_code =
-- 'client_progress'); факты хранятся по клиентам за месяц, а посещаемость
-- дополнительно раскладывается по тренерам для необязательного фильтра.
-- Формулы — docs/reporting-client-progress.md.

CREATE TABLE IF NOT EXISTS report_client_progress_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  client_id UUID NOT NULL REFERENCES users(id),
  planned_lessons INTEGER NOT NULL DEFAULT 0,
  attended_lessons INTEGER NOT NULL DEFAULT 0,
  missed_lessons INTEGER NOT NULL DEFAULT 0,
  weight_start DOUBLE PRECISION,
  weight_end DOUBLE PRECISION,
  shoulders_start INTEGER,
  shoulders_end INTEGER,
  breast_start INTEGER,
  breast_end INTEGER,
  waist_start INTEGER,
  waist_end INTEGER,
  hips_start INTEGER,
  hips_end INTEGER,
  calories_consumed INTEGER NOT NULL DEFAULT 0,
  calories_burned INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (snapshot_id, client_id),
  CONSTRAINT chk_report_client_progress_counts CHECK (
    planned_lessons >= 0 AND attended_lessons >= 0 AND missed_lessons >= 0
    AND calories_consumed >= 0 AND calories_burned >= 0
  )
);

COMMENT ON TABLE report_client_progress_rows IS
  'Факты отчёта «Посещаемость и прогресс клиентов»: клиент × месяц.';

CREATE INDEX IF NOT EXISTS idx_report_client_progress_rows_client
  ON report_client_progress_rows (client_id, snapshot_id);

CREATE TABLE IF NOT EXISTS report_client_progress_trainers (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  client_id UUID NOT NULL REFERENCES users(id),
  trainer_id UUID NOT NULL REFERENCES users(id),
  planned_lessons INTEGER NOT NULL DEFAULT 0,
  attended_lessons INTEGER NOT NULL DEFAULT 0,
  missed_lessons INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (snapshot_id, client_id, trainer_id),
  CONSTRAINT chk_report_client_progress_trainers_counts CHECK (
    planned_lessons >= 0 AND attended_lessons >= 0 AND missed_lessons >= 0
  )
);

COMMENT ON TABLE report_client_progress_trainers IS
  'Посещаемость клиента по тренерам и инструкторам занятия за месяц.';

CREATE INDEX IF NOT EXISTS idx_report_client_progress_trainers_trainer
  ON report_client_progress_trainers (trainer_id, snapshot_id);
