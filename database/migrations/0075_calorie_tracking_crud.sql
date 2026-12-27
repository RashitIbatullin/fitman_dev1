-- Учёт калорий: связь с занятием, примечание при удалении и права сущности.

ALTER TABLE calorie_tracking_entries
  ADD COLUMN IF NOT EXISTS lesson_id UUID REFERENCES lessons(id) ON DELETE SET NULL;

ALTER TABLE calorie_tracking_entries
  ADD COLUMN IF NOT EXISTS archived_reason TEXT;

-- Одно активное занятие можно внести в учёт калорий только один раз.
CREATE UNIQUE INDEX IF NOT EXISTS uq_calorie_tracking_entries_user_lesson_active
  ON calorie_tracking_entries (user_id, lesson_id)
  WHERE lesson_id IS NOT NULL AND archived_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_calorie_tracking_entries_lesson
  ON calorie_tracking_entries (lesson_id)
  WHERE lesson_id IS NOT NULL;

-- Права новой сущности для уже заполненной матрицы. На пустой матрице
-- записи не создаём: её заполнит PermissionSeeder из AccessPolicy.
WITH grants(role_name, action) AS (
  VALUES
    ('admin', 'view'),
    ('admin', 'create'),
    ('admin', 'edit'),
    ('admin', 'archive'),
    ('manager', 'view'),
    ('manager', 'create'),
    ('manager', 'edit'),
    ('manager', 'archive'),
    ('trainer', 'view'),
    ('trainer', 'create'),
    ('trainer', 'edit'),
    ('trainer', 'archive'),
    ('instructor', 'view'),
    ('instructor', 'create'),
    ('instructor', 'edit'),
    ('instructor', 'archive')
)
INSERT INTO role_permissions (role_name, permission, allowed, updated_at)
SELECT
  grants.role_name,
  'calorie_tracking.' || grants.action,
  TRUE,
  NOW()
FROM grants
WHERE EXISTS (SELECT 1 FROM role_permissions)
ON CONFLICT (role_name, permission) DO NOTHING;
