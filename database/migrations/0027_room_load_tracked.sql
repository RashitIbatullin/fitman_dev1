-- Учёт помещения в сводке загрузки центра.
ALTER TABLE rooms
  ADD COLUMN IF NOT EXISTS is_load_tracked BOOLEAN NOT NULL DEFAULT TRUE;

-- Ресепшен, офис и раздевалка по умолчанию не участвуют в загрузке.
UPDATE rooms
SET is_load_tracked = FALSE
WHERE type IN (8, 9, 10);
