-- Бронировать можно только специальное оборудование.
--
-- Обычные тренажёры и свободные веса не бронируются; отметка
-- «Может бронироваться» включается у типов вроде велотренажёра,
-- батута, гамака для аэройоги или пилатес-реформера.

ALTER TABLE equipment_types
  ADD COLUMN IF NOT EXISTS bookable BOOLEAN NOT NULL DEFAULT FALSE;

COMMENT ON COLUMN equipment_types.bookable IS
  'Тип оборудования можно бронировать под занятие.';

UPDATE equipment_types
   SET bookable = TRUE
 WHERE name = 'Велотренажер';
