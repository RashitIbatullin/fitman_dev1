-- Собственные параметры упражнения внутри набора:
-- повторы, время выполнения, время отдыха и расход калорий (ккал).
-- NULL означает «взять значение из шаблона упражнения».

ALTER TABLE set_exercises_templates_exercis_templates
  ADD COLUMN IF NOT EXISTS repeat_qty INTEGER,
  ADD COLUMN IF NOT EXISTS duration_exec REAL,
  ADD COLUMN IF NOT EXISTS duration_rest REAL,
  ADD COLUMN IF NOT EXISTS calories_out REAL;
