-- Проверка (пересчёт) инвентаря зоны.
--
-- Проверка фиксирует фактическое количество, ожидаемое количество и
-- расхождение. История проверок хранится отдельно; текущий остаток
-- обновляется до фактического.

CREATE TABLE IF NOT EXISTS room_zone_inventory_checks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  zone_id UUID NOT NULL REFERENCES room_zones(id) ON DELETE CASCADE,
  checked_by UUID REFERENCES users(id),
  checked_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  notes TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS room_zone_inventory_check_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  check_id UUID NOT NULL REFERENCES room_zone_inventory_checks(id)
    ON DELETE CASCADE,
  equipment_type_id UUID NOT NULL REFERENCES equipment_types(id),
  expected_quantity INT NOT NULL CHECK (expected_quantity >= 0),
  actual_quantity INT NOT NULL CHECK (actual_quantity >= 0),
  notes TEXT
);

CREATE INDEX IF NOT EXISTS idx_zone_inventory_checks_zone
  ON room_zone_inventory_checks (zone_id, checked_at DESC);
CREATE INDEX IF NOT EXISTS idx_zone_inventory_check_items_check
  ON room_zone_inventory_check_items (check_id);

INSERT INTO role_permissions (role_name, permission, allowed)
SELECT role_name, permission, TRUE
  FROM (VALUES
    ('admin', 'inventory_checks.view'),
    ('admin', 'inventory_checks.create'),
    ('admin', 'inventory_checks.edit'),
    ('manager', 'inventory_checks.view'),
    ('manager', 'inventory_checks.create'),
    ('manager', 'inventory_checks.edit'),
    ('trainer', 'inventory_checks.view'),
    ('trainer', 'inventory_checks.create'),
    ('trainer', 'inventory_checks.edit'),
    ('instructor', 'inventory_checks.view'),
    ('instructor', 'inventory_checks.create'),
    ('instructor', 'inventory_checks.edit')
  ) AS seeded(role_name, permission)
ON CONFLICT (role_name, permission) DO NOTHING;
