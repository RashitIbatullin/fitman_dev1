-- Каталоги: единые поля замечания/причины архивации и недостающие
-- справочники дежурств и квалификаций сотрудников.
-- Поля только добавляются, существующие контракты не меняются.

ALTER TABLE goals_training ADD COLUMN IF NOT EXISTS note VARCHAR(100);
ALTER TABLE goals_training ADD COLUMN IF NOT EXISTS archived_reason TEXT;
ALTER TABLE levels_training ADD COLUMN IF NOT EXISTS note VARCHAR(100);
ALTER TABLE levels_training ADD COLUMN IF NOT EXISTS archived_reason TEXT;
ALTER TABLE kinds_activity_client ADD COLUMN IF NOT EXISTS archived_reason TEXT;
ALTER TABLE kinds_exercis ADD COLUMN IF NOT EXISTS archived_reason TEXT;
ALTER TABLE types_exercis ADD COLUMN IF NOT EXISTS archived_reason TEXT;
ALTER TABLE exercises_templates ADD COLUMN IF NOT EXISTS archived_reason TEXT;
ALTER TABLE sets_exercises_templates ADD COLUMN IF NOT EXISTS archived_reason TEXT;
ALTER TABLE training_plan_templates ADD COLUMN IF NOT EXISTS archived_reason TEXT;

-- Дежурства сотрудников.
CREATE TABLE IF NOT EXISTS employees_duty (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id),
  duty_start_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  duty_finish_at TIMESTAMPTZ,
  company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  archived_at TIMESTAMPTZ,
  archived_by UUID REFERENCES users(id),
  archived_reason TEXT,
  note VARCHAR(100)
);

CREATE INDEX IF NOT EXISTS idx_employees_duty_user
  ON employees_duty (user_id, duty_start_at DESC);

-- Квалификации тренеров и инструкторов.
CREATE TABLE IF NOT EXISTS employees_qualifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id),
  education_level SMALLINT NOT NULL DEFAULT 0,
  specialization SMALLINT NOT NULL DEFAULT 0,
  qualification_date TIMESTAMPTZ,
  education_document TEXT,
  company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  archived_at TIMESTAMPTZ,
  archived_by UUID REFERENCES users(id),
  archived_reason TEXT,
  note VARCHAR(100)
);

CREATE INDEX IF NOT EXISTS idx_employees_qualifications_user
  ON employees_qualifications (user_id);

COMMENT ON TABLE employees_duty IS 'Дежурства сотрудников';
COMMENT ON TABLE employees_qualifications IS
  'Квалификации тренеров и инструкторов';
