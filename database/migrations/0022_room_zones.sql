-- Совместное использование залов: политика зала, зоны и привязка занятия.
--
-- Миграция аддитивная: max_parallel_lessons = 1 и max_occupancy_percent = 100
-- сохраняют прежнее поведение «одно занятие на зал».

ALTER TABLE rooms
  ADD COLUMN IF NOT EXISTS max_parallel_lessons SMALLINT NOT NULL DEFAULT 1,
  ADD COLUMN IF NOT EXISTS max_occupancy_percent SMALLINT NOT NULL DEFAULT 100,
  ADD COLUMN IF NOT EXISTS area_per_person NUMERIC(3,1);

ALTER TABLE rooms
  DROP CONSTRAINT IF EXISTS rooms_max_parallel_lessons_check,
  ADD CONSTRAINT rooms_max_parallel_lessons_check
    CHECK (max_parallel_lessons BETWEEN 1 AND 20),
  DROP CONSTRAINT IF EXISTS rooms_max_occupancy_percent_check,
  ADD CONSTRAINT rooms_max_occupancy_percent_check
    CHECK (max_occupancy_percent BETWEEN 1 AND 100),
  DROP CONSTRAINT IF EXISTS rooms_area_per_person_check,
  ADD CONSTRAINT rooms_area_per_person_check
    CHECK (area_per_person IS NULL OR area_per_person > 0);

-- Зона — единица бронирования внутри большого зала.
CREATE TABLE IF NOT EXISTS room_zones (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  room_id UUID NOT NULL REFERENCES rooms(id) ON DELETE CASCADE,
  name VARCHAR(100) NOT NULL,
  zone_type SMALLINT NOT NULL DEFAULT 10,
  capacity SMALLINT,
  area NUMERIC(6,2),
  noise_level SMALLINT NOT NULL DEFAULT 2,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  created_by UUID REFERENCES users(id),
  updated_by UUID REFERENCES users(id),
  archived_at TIMESTAMPTZ,
  archived_by UUID REFERENCES users(id),
  company_id UUID DEFAULT '00000000-0000-0000-0000-000000000000',
  CONSTRAINT room_zones_capacity_check
    CHECK (capacity IS NULL OR capacity >= 1),
  CONSTRAINT room_zones_area_check
    CHECK (area IS NULL OR area > 0),
  CONSTRAINT room_zones_noise_check
    CHECK (noise_level BETWEEN 1 AND 3),
  UNIQUE (room_id, name)
);

CREATE INDEX IF NOT EXISTS idx_room_zones_room
  ON room_zones (room_id) WHERE archived_at IS NULL;

ALTER TABLE training_slots
  ADD COLUMN IF NOT EXISTS room_zone_id UUID REFERENCES room_zones(id)
    ON DELETE SET NULL;

ALTER TABLE lessons
  ADD COLUMN IF NOT EXISTS room_zone_id UUID REFERENCES room_zones(id)
    ON DELETE SET NULL;

CREATE INDEX IF NOT EXISTS idx_training_slots_zone
  ON training_slots (room_zone_id) WHERE room_zone_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_lessons_zone_start
  ON lessons (room_zone_id, start_plan_at) WHERE archived_at IS NULL;

COMMENT ON COLUMN rooms.max_parallel_lessons IS
  'Сколько занятий может идти в зале одновременно; 1 — режим одного занятия.';
COMMENT ON COLUMN rooms.max_occupancy_percent IS
  'Допустимая доля заполнения от max_capacity, %';
COMMENT ON COLUMN rooms.area_per_person IS
  'Ориентир площади на человека, м2; NULL — вместимость только по max_capacity.';
COMMENT ON TABLE room_zones IS
  'Зоны внутри зала: кардио, функциональная, растяжка и т. п.';
COMMENT ON COLUMN room_zones.zone_type IS
  '1 кардио, 2 силовая, 3 свободные веса, 4 функциональная, 5 растяжка, '
  '6 групповой зал, 7 сайкл, 8 бассейн, 9 единоборства, 10 прочее';
COMMENT ON COLUMN room_zones.noise_level IS
  '1 тихо, 2 обычно, 3 громко — для предупреждения о соседстве зон';
COMMENT ON COLUMN lessons.room_zone_id IS
  'Зона занятия; NULL — занятие занимает весь зал.';
