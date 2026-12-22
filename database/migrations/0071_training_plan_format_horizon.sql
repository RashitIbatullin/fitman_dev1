-- Формат тренировок и горизонт планирования у шаблона плана.
-- training_format: 0 — универсальный, 1 — индивидуальный,
--                  2 — мини-группа, 3 — групповой.
-- planning_horizon: 1 — недельный, 2 — 2–6 недель, 3 — сезон, 4 — год.

ALTER TABLE training_plan_templates
  ADD COLUMN IF NOT EXISTS training_format SMALLINT NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS planning_horizon SMALLINT NOT NULL DEFAULT 1;
