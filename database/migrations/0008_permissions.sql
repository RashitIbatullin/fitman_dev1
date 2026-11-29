-- Матрица прав: права ролей и персональные исключения пользователей.
--
-- Коды прав собираются как `<сущность>.<действие>` (view/create/archive/edit);
-- справочник сущностей — backend/lib/security/resource_catalog.dart.
--
-- Стартовое заполнение в SQL не дублируется: пока таблица пуста,
-- PermissionService применяет AccessPolicy из кода и показывает те же
-- права на экране. Первое изменение матрицы переносит стартовые права
-- в role_permissions, после чего источником истины становится БД.
--
-- В матрице участвуют только сотрудники: администратор, менеджер, тренер,
-- инструктор. Исполнитель и клиент работают по фиксированным правилам.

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
  'Права ролей сотрудников: <сущность>.<действие> (view/create/edit/archive).';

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
