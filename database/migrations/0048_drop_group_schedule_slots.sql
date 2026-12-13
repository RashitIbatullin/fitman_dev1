-- Удаление устаревшей group_schedule_slots.
--
-- Групповые слоты давно перенесены в training_slots + schedule_slots
-- (миграция 0017). Код старую таблицу не использует; удаляем связь
-- legacy_group_schedule_slot_id и саму таблицу.

ALTER TABLE training_slots
  DROP COLUMN IF EXISTS legacy_group_schedule_slot_id CASCADE;

DROP TABLE IF EXISTS group_schedule_slots CASCADE;
