-- Отчёт «Статистика занятий».
-- Месячный снимок использует report_snapshots (report_code = 'lesson_stats');
-- в фактах по одному занятию хранится всё нужное для фильтров по типу и залу:
-- формат, зал, направление/цель, отмена/перенос, участники и слот времени.

CREATE TABLE IF NOT EXISTS report_lesson_stats_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  lesson_id UUID NOT NULL REFERENCES lessons(id),
  start_at TIMESTAMPTZ NOT NULL,
  weekday SMALLINT NOT NULL CHECK (weekday BETWEEN 1 AND 7),
  start_hour SMALLINT NOT NULL CHECK (start_hour BETWEEN 0 AND 23),
  format SMALLINT NOT NULL CHECK (format IN (1, 2, 3)),
  room_id UUID REFERENCES rooms(id),
  goal_name TEXT NOT NULL DEFAULT 'Без цели',
  is_cancelled BOOLEAN NOT NULL DEFAULT FALSE,
  is_rescheduled BOOLEAN NOT NULL DEFAULT FALSE,
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  group_participants INTEGER NOT NULL DEFAULT 0 CHECK (group_participants >= 0),
  PRIMARY KEY (snapshot_id, lesson_id)
);

COMMENT ON TABLE report_lesson_stats_rows IS
  'Факты отчёта «Статистика занятий»: одно опубликованное неархивное занятие месяца.';

CREATE INDEX IF NOT EXISTS idx_report_lesson_stats_rows_period
  ON report_lesson_stats_rows (snapshot_id, format, room_id);
