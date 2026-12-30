-- Отчёт «Загрузка залов».
-- Месячный снимок использует report_snapshots (report_code = 'room_load');
-- одна строка — одно активное помещение с признаком «Предназначено для занятий».

CREATE TABLE IF NOT EXISTS report_room_load_rows (
  snapshot_id UUID NOT NULL REFERENCES report_snapshots(id) ON DELETE CASCADE,
  room_id UUID NOT NULL REFERENCES rooms(id),
  room_name TEXT NOT NULL,
  capacity INTEGER NOT NULL DEFAULT 0,
  lesson_count INTEGER NOT NULL DEFAULT 0,
  lesson_minutes DOUBLE PRECISION NOT NULL DEFAULT 0,
  participants INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (snapshot_id, room_id),
  CONSTRAINT chk_report_room_load_counts CHECK (
    capacity >= 0 AND lesson_count >= 0
    AND lesson_minutes >= 0 AND participants >= 0
  )
);

COMMENT ON TABLE report_room_load_rows IS
  'Факты отчёта «Загрузка залов»: помещение × месяц.';

CREATE INDEX IF NOT EXISTS idx_report_room_load_rows_room
  ON report_room_load_rows (room_id, snapshot_id);
