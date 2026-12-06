-- Помещение группы переезжает из правила серии в саму группу.
ALTER TABLE training_groups
  ADD COLUMN IF NOT EXISTS primary_room_id UUID REFERENCES rooms(id);

-- Сохраняем уже выбранные помещения из правил.
UPDATE training_groups g
   SET primary_room_id = r.room_id
  FROM group_schedule_rules r
 WHERE r.group_id = g.id
   AND g.primary_room_id IS NULL
   AND r.room_id IS NOT NULL;

ALTER TABLE group_schedule_rules
  DROP COLUMN IF EXISTS room_id;

CREATE INDEX IF NOT EXISTS idx_training_groups_primary_room
  ON training_groups(primary_room_id);
