-- Помещение для группового расписания. У training_groups нет зала,
-- поэтому место задаётся в правиле серии и попадает в технический слот.
ALTER TABLE group_schedule_rules
  ADD COLUMN IF NOT EXISTS room_id UUID REFERENCES rooms(id);

CREATE INDEX IF NOT EXISTS idx_group_schedule_rules_room
  ON group_schedule_rules(room_id);
