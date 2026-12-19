-- Виды упражнений ведёт только администратор.
-- Типы и упражнения может создавать, изменять и архивировать любой тренер.
-- Доступность типов и упражнений регулируется признаком is_public:
-- TRUE — доступно всем, FALSE — только автору (и администратору).

ALTER TABLE types_exercis
  ADD COLUMN IF NOT EXISTS is_public BOOLEAN NOT NULL DEFAULT TRUE;

ALTER TABLE exercises_templates
  ADD COLUMN IF NOT EXISTS is_public BOOLEAN NOT NULL DEFAULT TRUE;

WITH rules(permission_prefix, role_name, can_write) AS (
  VALUES
    ('catalog.exercise_kinds', 'admin', true),
    ('catalog.exercise_kinds', 'manager', false),
    ('catalog.exercise_kinds', 'trainer', false),
    ('catalog.exercise_kinds', 'instructor', false),
    ('catalog.exercise_types', 'admin', true),
    ('catalog.exercise_types', 'manager', false),
    ('catalog.exercise_types', 'trainer', true),
    ('catalog.exercise_types', 'instructor', false),
    ('catalog.exercises', 'admin', true),
    ('catalog.exercises', 'manager', false),
    ('catalog.exercises', 'trainer', true),
    ('catalog.exercises', 'instructor', false)
),
actions(action) AS (
  VALUES ('view'), ('create'), ('edit'), ('archive')
),
grants AS (
  SELECT
    rules.permission_prefix,
    rules.role_name,
    actions.action,
    CASE
      WHEN actions.action = 'view' THEN true
      ELSE rules.can_write
    END AS allowed
  FROM rules
  CROSS JOIN actions
)
INSERT INTO role_permissions (role_name, permission, allowed, updated_at)
SELECT
  grants.role_name,
  grants.permission_prefix || '.' || grants.action,
  grants.allowed,
  NOW()
FROM grants
ON CONFLICT (role_name, permission) DO UPDATE SET
  allowed = EXCLUDED.allowed,
  updated_at = NOW();
