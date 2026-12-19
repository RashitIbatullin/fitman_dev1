-- Наборы упражнений и планы тренировок:
--   * порядок упражнений в наборе и наборов в плане (position);
--   * описание плана тренировок;
--   * признак доступности is_public (как у типов и упражнений).
--   FALSE — запись видят только автор и администратор.

ALTER TABLE sets_exercises_templates
  ADD COLUMN IF NOT EXISTS is_public BOOLEAN NOT NULL DEFAULT TRUE;

ALTER TABLE training_plan_templates
  ADD COLUMN IF NOT EXISTS description TEXT,
  ADD COLUMN IF NOT EXISTS is_public BOOLEAN NOT NULL DEFAULT TRUE;

ALTER TABLE set_exercises_templates_exercis_templates
  ADD COLUMN IF NOT EXISTS position INTEGER NOT NULL DEFAULT 0;

ALTER TABLE training_plan__templates_set_exercises_templates
  ADD COLUMN IF NOT EXISTS position INTEGER NOT NULL DEFAULT 0;

-- Упорядочиваем существующие связи по дате создания.
WITH numbered AS (
  SELECT
    id,
    (ROW_NUMBER() OVER (
      PARTITION BY set_exercises_template_id
      ORDER BY created_at, id
    ) - 1)::int AS pos
  FROM set_exercises_templates_exercis_templates
)
UPDATE set_exercises_templates_exercis_templates r
SET position = numbered.pos
FROM numbered
WHERE r.id = numbered.id;

WITH numbered AS (
  SELECT
    id,
    (ROW_NUMBER() OVER (
      PARTITION BY training_plan_template_id
      ORDER BY created_at, id
    ) - 1)::int AS pos
  FROM training_plan__templates_set_exercises_templates
)
UPDATE training_plan__templates_set_exercises_templates r
SET position = numbered.pos
FROM numbered
WHERE r.id = numbered.id;
