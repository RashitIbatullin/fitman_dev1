-- Каталоги упражнений ведёт тренер; менеджер и инструктор только смотрят.
-- Права кладём явными записями, чтобы это работало и при заполненной
-- матрице role_permissions.

WITH exercise_catalogs(permission_prefix) AS (
  VALUES
    ('catalog.exercise_kinds'),
    ('catalog.exercise_types'),
    ('catalog.exercises'),
    ('catalog.exercise_sets'),
    ('catalog.training_plans')
),
grants(role_name, action, allowed) AS (
  VALUES
    ('trainer', 'view', true),
    ('trainer', 'create', true),
    ('trainer', 'edit', true),
    ('manager', 'view', true),
    ('manager', 'create', false),
    ('manager', 'edit', false),
    ('instructor', 'view', true),
    ('instructor', 'create', false),
    ('instructor', 'edit', false)
)
INSERT INTO role_permissions (role_name, permission, allowed, updated_at)
SELECT
  grants.role_name,
  exercise_catalogs.permission_prefix || '.' || grants.action,
  grants.allowed,
  NOW()
FROM exercise_catalogs
CROSS JOIN grants
ON CONFLICT (role_name, permission) DO UPDATE SET
  allowed = EXCLUDED.allowed,
  updated_at = NOW();
