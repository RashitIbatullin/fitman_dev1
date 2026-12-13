-- Инвентарь можно вести не только по зонам, но и по залу целиком
-- (кардио, силовой зал, студия без зон).
--
-- У записи ровно один владелец: zone_id или room_id.

ALTER TABLE room_zone_inventory
  ALTER COLUMN zone_id DROP NOT NULL;

ALTER TABLE room_zone_inventory
  ADD COLUMN IF NOT EXISTS room_id UUID REFERENCES rooms(id) ON DELETE CASCADE;

ALTER TABLE room_zone_inventory
  DROP CONSTRAINT IF EXISTS room_zone_inventory_owner_check,
  ADD CONSTRAINT room_zone_inventory_owner_check
    CHECK ((zone_id IS NOT NULL) <> (room_id IS NOT NULL));

CREATE UNIQUE INDEX IF NOT EXISTS idx_room_inventory_room_type
  ON room_zone_inventory (room_id, equipment_type_id)
  WHERE room_id IS NOT NULL;

ALTER TABLE room_zone_inventory_checks
  ALTER COLUMN zone_id DROP NOT NULL;

ALTER TABLE room_zone_inventory_checks
  ADD COLUMN IF NOT EXISTS room_id UUID REFERENCES rooms(id) ON DELETE CASCADE;

ALTER TABLE room_zone_inventory_checks
  DROP CONSTRAINT IF EXISTS room_zone_inventory_checks_owner_check,
  ADD CONSTRAINT room_zone_inventory_checks_owner_check
    CHECK ((zone_id IS NOT NULL) <> (room_id IS NOT NULL));

CREATE INDEX IF NOT EXISTS idx_room_inventory_checks_room
  ON room_zone_inventory_checks (room_id, checked_at DESC)
  WHERE room_id IS NOT NULL;
