-- Правило серии групповых занятий: шаг, дни недели, время и длительность.
-- Даты вычисляются в периоде группы (training_groups.start_date/end_date).
--
-- Для серии создаётся технический training_slot (format = 3) с
-- group_schedule_rule_id: через него работает существующая генерация
-- занятий, проверки услуг, оборудования и аудита.

CREATE TABLE IF NOT EXISTS group_schedule_rules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id UUID NOT NULL UNIQUE REFERENCES training_groups(id) ON DELETE CASCADE,
  -- 1 каждый день, 2 через день, 3 2 раза в неделю, 4 3 раза в неделю,
  -- 5 раз в неделю, 6 раз в 2 недели
  step SMALLINT NOT NULL CHECK (step BETWEEN 1 AND 6),
  weekdays SMALLINT[] NOT NULL DEFAULT '{}',
  start_time TIME NOT NULL,
  duration_minutes INT NOT NULL CHECK (duration_minutes BETWEEN 5 AND 480),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_group_schedule_rules_group
  ON group_schedule_rules(group_id);

ALTER TABLE training_slots
  ADD COLUMN IF NOT EXISTS group_schedule_rule_id UUID
    REFERENCES group_schedule_rules(id) ON DELETE SET NULL;

CREATE UNIQUE INDEX IF NOT EXISTS ux_training_slots_group_rule
  ON training_slots(group_schedule_rule_id)
  WHERE group_schedule_rule_id IS NOT NULL;

COMMENT ON TABLE group_schedule_rules IS
  'Правило серии групповых занятий; даты считаются в периоде группы.';
