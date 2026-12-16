-- Уровень квалификации сотрудника: 0 — Стажёр, 1 — Опытный, 2 — Мастер.
-- Для существующих сотрудников выставляется «Опытный».

ALTER TABLE employee_profiles
  ADD COLUMN IF NOT EXISTS qualification_level SMALLINT NOT NULL DEFAULT 1;
