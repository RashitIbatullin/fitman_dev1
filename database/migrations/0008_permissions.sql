-- Матрица прав: права ролей и персональные исключения пользователей.
--
-- Коды прав совпадают с Permissions в коде; русские подписи — в
-- backend/lib/security/permission_catalog.dart. Явная запись allowed = false
-- запрещает право, отсутствие строки наследует поведение роли.

CREATE TABLE IF NOT EXISTS role_permissions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  role_name TEXT NOT NULL,
  permission TEXT NOT NULL,
  allowed BOOLEAN NOT NULL DEFAULT true,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_by UUID REFERENCES users(id),
  UNIQUE (role_name, permission)
);

COMMENT ON TABLE role_permissions IS
  'Права ролей: разрешение или явный запрет конкретного права.';

CREATE INDEX IF NOT EXISTS idx_role_permissions_role
  ON role_permissions(role_name);

CREATE TABLE IF NOT EXISTS user_permission_overrides (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  permission TEXT NOT NULL,
  allowed BOOLEAN NOT NULL,
  reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_by UUID REFERENCES users(id),
  UNIQUE (user_id, permission)
);

COMMENT ON TABLE user_permission_overrides IS
  'Персональные исключения: выданное или отозванное право поверх роли.';

CREATE INDEX IF NOT EXISTS idx_user_permission_overrides_user
  ON user_permission_overrides(user_id);

-- Стартовое заполнение повторяет AccessPolicy на момент перехода,
-- чтобы включение матрицы не изменило доступ сотрудников.
INSERT INTO role_permissions (role_name, permission)
SELECT role_name, permission
FROM (VALUES
  ('system.admin', ARRAY['admin']),
  ('system.manage', ARRAY['admin', 'manager']),
  ('users.view', ARRAY['admin', 'manager', 'trainer', 'instructor']),
  ('users.manage', ARRAY['admin']),
  ('roles.manage', ARRAY['admin']),
  ('staff.view', ARRAY['admin', 'manager', 'trainer', 'instructor']),
  ('clients.view', ARRAY['admin', 'manager', 'instructor']),
  ('clients.manage', ARRAY['admin']),
  ('instructor.view', ARRAY['admin', 'instructor']),
  ('groups.view', ARRAY['admin', 'manager', 'trainer', 'instructor']),
  ('groups.manage', ARRAY['admin', 'manager']),
  ('schedule.manage', ARRAY['admin', 'trainer']),
  ('appointments.view', ARRAY['admin', 'manager', 'trainer', 'instructor', 'executor']),
  ('appointments.act', ARRAY['admin', 'manager', 'trainer', 'instructor', 'executor']),
  ('rooms.manage', ARRAY['admin']),
  ('equipment.manage', ARRAY['admin']),
  ('support_staff.manage', ARRAY['admin']),
  ('catalogs.manage', ARRAY['admin']),
  ('services.catalog.view', ARRAY['admin', 'manager', 'trainer', 'instructor', 'executor']),
  ('services.catalog.manage', ARRAY['admin', 'manager']),
  ('services.purchases.view', ARRAY['admin', 'manager', 'trainer', 'instructor', 'executor']),
  ('services.purchases.create', ARRAY['admin', 'manager']),
  ('services.purchases.manage', ARRAY['admin', 'manager']),
  ('services.staff', ARRAY['admin', 'manager', 'trainer', 'instructor', 'executor']),
  ('audit.view', ARRAY['admin']),
  ('analytics.manage', ARRAY['admin'])
) AS grants(permission, roles)
CROSS JOIN LATERAL unnest(grants.roles) AS role_name
ON CONFLICT (role_name, permission) DO NOTHING;
