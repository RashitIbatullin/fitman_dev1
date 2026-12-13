-- Бронируемость конкретного экземпляра.
--
-- Тип задаёт, что оборудование в принципе можно бронировать (спец.
-- оборудование). Экземпляр можно временно вывести из брони: сегодня
-- доступен, завтра на ТО или занят — без изменения типа.

ALTER TABLE equipment_items
  ADD COLUMN IF NOT EXISTS bookable BOOLEAN NOT NULL DEFAULT FALSE;

UPDATE equipment_items ei
   SET bookable = et.bookable
  FROM equipment_types et
 WHERE ei.type_id = et.id;

COMMENT ON COLUMN equipment_items.bookable IS
  'Экземпляр доступен для бронирования (можно снять с брони на время).';
