-- Количественный учёт инвентаря по зонам зала.
--
-- Для каждой зоны ведём количество единиц по типу оборудования:
-- коврики, степы, гантели, мячи и т. п. Это не отдельные экземпляры,
-- а именно количественный остаток.

CREATE TABLE IF NOT EXISTS room_zone_inventory (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  zone_id UUID NOT NULL REFERENCES room_zones(id) ON DELETE CASCADE,
  equipment_type_id UUID NOT NULL REFERENCES equipment_types(id) ON DELETE CASCADE,
  quantity INT NOT NULL DEFAULT 0 CHECK (quantity >= 0),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  UNIQUE (zone_id, equipment_type_id)
);

CREATE INDEX IF NOT EXISTS idx_room_zone_inventory_zone
  ON room_zone_inventory (zone_id);

COMMENT ON TABLE room_zone_inventory IS
  'Количественный инвентарь зоны: тип оборудования и количество единиц.';
