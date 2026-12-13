-- Интервалы использования оборудования внутри занятия.
--
-- Раньше оборудование слота бронировалось на всё занятие. Теперь для
-- каждого типа можно задать смещение от начала занятия и длительность:
-- например, дорожка — 14 минут, велотренажёр — 20 минут.
--
-- Формат: [{"equipment_type_id": "...", "offset_minutes": 0,
--           "duration_minutes": 14}, ...]
-- Пустой массив означает прежнее поведение — бронь на всё занятие.

ALTER TABLE training_slots
  ADD COLUMN IF NOT EXISTS equipment_intervals JSONB NOT NULL DEFAULT '[]'::jsonb;

COMMENT ON COLUMN training_slots.equipment_intervals IS
  'Интервалы оборудования: тип, смещение и длительность в минутах.';
