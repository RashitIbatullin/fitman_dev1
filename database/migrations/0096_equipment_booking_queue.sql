-- Очередь броней оборудования и быстрый поиск активного ТО.

CREATE INDEX IF NOT EXISTS idx_equipment_bookings_queue
  ON equipment_bookings (equipment_item_id, created_at, id)
  WHERE status = 4 AND archived_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_equipment_maintenance_item_active
  ON equipment_maintenance_history (equipment_item_id, status)
  WHERE archived_at IS NULL AND status IN (0, 1, 2);

COMMENT ON TABLE equipment_bookings IS
  'Брони оборудования; status: 0 confirmed, 1 active, 2 completed, '
  '3 cancelled, 4 queued (лист ожидания).';
