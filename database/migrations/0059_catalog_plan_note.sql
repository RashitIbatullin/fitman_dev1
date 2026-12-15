-- Поле замечания для каталога планов тренировок (по ТЗ все каталоги
-- имеют note VARCHAR(100)).

ALTER TABLE training_plan_templates
  ADD COLUMN IF NOT EXISTS note VARCHAR(100);
