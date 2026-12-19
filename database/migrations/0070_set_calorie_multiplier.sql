-- Собственный множитель калорий набора.
-- NULL означает «взять множитель из уровня подготовки набора».

ALTER TABLE sets_exercises_templates
  ADD COLUMN IF NOT EXISTS calorie_multiplier DOUBLE PRECISION;
