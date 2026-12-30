-- Отчёт «Группы: состав и посещаемость».
-- Месячный снимок использует report_snapshots (report_code = 'group_activity').

CREATE TABLE IF NOT EXISTS report_group_activity_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  group_id UUID NOT NULL REFERENCES training_groups(id),
  group_name TEXT NOT NULL,
  max_participants INTEGER NOT NULL DEFAULT 0,
  members_count INTEGER NOT NULL DEFAULT 0,
  joined_count INTEGER NOT NULL DEFAULT 0,
  left_count INTEGER NOT NULL DEFAULT 0,
  lesson_count INTEGER NOT NULL DEFAULT 0,
  completed_lessons INTEGER NOT NULL DEFAULT 0,
  attended_count INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (snapshot_id, group_id),
  CONSTRAINT chk_report_group_activity_counts CHECK (
    max_participants >= 0 AND members_count >= 0 AND joined_count >= 0
    AND left_count >= 0 AND lesson_count >= 0 AND completed_lessons >= 0
    AND attended_count >= 0
  )
);

COMMENT ON TABLE report_group_activity_rows IS
  'Состав и посещаемость тренировочных групп по месяцам.';

CREATE INDEX IF NOT EXISTS idx_report_group_activity_group
  ON report_group_activity_rows (group_id, snapshot_id);
