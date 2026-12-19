-- Множитель расхода калорий по уровню подготовки.
-- Для одинаковой по времени нагрузки начинающий тратит больше из-за
-- меньшей экономичности движений, подготовленный — меньше.
-- Значение хранится у уровня и применяется к калориям упражнений в наборе.

ALTER TABLE levels_training
  ADD COLUMN IF NOT EXISTS calorie_multiplier DOUBLE PRECISION
  NOT NULL DEFAULT 1.0;

UPDATE levels_training
SET calorie_multiplier = 1.10
WHERE name = 'Новичок' AND calorie_multiplier = 1.0;

UPDATE levels_training
SET calorie_multiplier = 0.90
WHERE name = 'Продвинутый' AND calorie_multiplier = 1.0;
