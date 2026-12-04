-- Обобщённые слоты, участники занятия и объявления группы.
-- Миграция аддитивная: старые training_groups и lessons не удаляются.

CREATE TABLE IF NOT EXISTS training_slots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  format SMALLINT NOT NULL CHECK (format IN (1, 2, 3)), -- 1 инд., 2 полуперс., 3 группа
  trainer_id UUID REFERENCES users(id),
  instructor_id UUID REFERENCES users(id),
  venue_type SMALLINT NOT NULL DEFAULT 1 CHECK (venue_type IN (1, 2, 3, 4)),
  room_id UUID REFERENCES rooms(id),
  meeting_point TEXT,
  location_note TEXT,
  capacity_min SMALLINT NOT NULL DEFAULT 1 CHECK (capacity_min >= 1),
  capacity_max SMALLINT NOT NULL CHECK (capacity_max >= 1),
  duration_minutes INT NOT NULL DEFAULT 60 CHECK (duration_minutes BETWEEN 5 AND 480),
  group_id UUID REFERENCES training_groups(id) ON DELETE SET NULL,
  plan_id UUID REFERENCES training_plan_templates(id),
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  archived_at TIMESTAMPTZ,
  archived_by UUID REFERENCES users(id),
  company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000',
  CHECK (capacity_min <= capacity_max),
  CHECK (
    (format = 1 AND capacity_max = 1)
    OR (format = 2 AND capacity_max BETWEEN 2 AND 4)
    OR (format = 3 AND capacity_max >= 2)
  ),
  CHECK (
    (format = 3 AND group_id IS NOT NULL)
    OR (format <> 3 AND group_id IS NULL)
  )
);

CREATE INDEX IF NOT EXISTS idx_training_slots_group ON training_slots(group_id);
CREATE INDEX IF NOT EXISTS idx_training_slots_trainer ON training_slots(trainer_id);
CREATE INDEX IF NOT EXISTS idx_training_slots_active ON training_slots(is_active, archived_at);

CREATE TABLE IF NOT EXISTS schedule_slots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  training_slot_id UUID NOT NULL REFERENCES training_slots(id) ON DELETE CASCADE,
  day_of_week SMALLINT NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
  start_time TIME NOT NULL,
  end_time TIME NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (start_time < end_time)
);

CREATE INDEX IF NOT EXISTS idx_schedule_slots_slot ON schedule_slots(training_slot_id);
CREATE INDEX IF NOT EXISTS idx_schedule_slots_day ON schedule_slots(day_of_week);

CREATE TABLE IF NOT EXISTS lesson_participants (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  lesson_id UUID NOT NULL REFERENCES lessons(id) ON DELETE CASCADE,
  client_id UUID NOT NULL REFERENCES users(id),
  client_training_plan_id UUID REFERENCES client_training_plans(id),
  service_purchase_id UUID REFERENCES service_purchases(id),
  status SMALLINT NOT NULL DEFAULT 0 CHECK (status BETWEEN 0 AND 4),
  note TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (lesson_id, client_id)
);

CREATE INDEX IF NOT EXISTS idx_lesson_participants_lesson ON lesson_participants(lesson_id);
CREATE INDEX IF NOT EXISTS idx_lesson_participants_client ON lesson_participants(client_id);
CREATE INDEX IF NOT EXISTS idx_lesson_participants_service ON lesson_participants(service_purchase_id);

ALTER TABLE lessons
  ADD COLUMN IF NOT EXISTS training_slot_id UUID REFERENCES training_slots(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS format SMALLINT,
  ADD COLUMN IF NOT EXISTS venue_type SMALLINT,
  ADD COLUMN IF NOT EXISTS room_id UUID REFERENCES rooms(id),
  ADD COLUMN IF NOT EXISTS meeting_point TEXT,
  ADD COLUMN IF NOT EXISTS location_note TEXT,
  ADD COLUMN IF NOT EXISTS group_id UUID REFERENCES training_groups(id) ON DELETE SET NULL;

ALTER TABLE lessons ALTER COLUMN client_id DROP NOT NULL;

CREATE INDEX IF NOT EXISTS idx_lessons_slot ON lessons(training_slot_id);
CREATE INDEX IF NOT EXISTS idx_lessons_group ON lessons(group_id);
CREATE INDEX IF NOT EXISTS idx_lessons_room ON lessons(room_id);
CREATE INDEX IF NOT EXISTS idx_lessons_start ON lessons(start_plan_at);

-- История состава: Left_at используется в следующем этапе, текущий код
-- продолжает удалять строку; колонки добавлены заранее.
ALTER TABLE training_group_members
  ADD COLUMN IF NOT EXISTS left_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS left_by UUID REFERENCES users(id),
  ADD COLUMN IF NOT EXISTS left_reason TEXT;

CREATE TABLE IF NOT EXISTS group_announcements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id UUID NOT NULL REFERENCES training_groups(id) ON DELETE CASCADE,
  author_id UUID NOT NULL REFERENCES users(id),
  title VARCHAR(255),
  body TEXT NOT NULL,
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  published_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  archived_at TIMESTAMPTZ,
  archived_by UUID REFERENCES users(id)
);

CREATE INDEX IF NOT EXISTS idx_group_announcements_group ON group_announcements(group_id, published_at DESC);

ALTER TABLE center_settings
  ADD COLUMN IF NOT EXISTS buffer_minutes INT NOT NULL DEFAULT 0
  CHECK (buffer_minutes >= 0 AND buffer_minutes <= 120);
