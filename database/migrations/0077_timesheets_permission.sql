-- Права дашборда «Табели»: просмотр для сотрудников, администратор — все действия.
WITH grants(role_name, action) AS (
  VALUES
    ('admin', 'view'),
    ('admin', 'create'),
    ('admin', 'edit'),
    ('admin', 'archive'),
    ('manager', 'view'),
    ('trainer', 'view'),
    ('instructor', 'view')
)
INSERT INTO role_permissions (role_name, permission, allowed, updated_at)
SELECT
  grants.role_name,
  'timesheets.' || grants.action,
  TRUE,
  NOW()
FROM grants
WHERE EXISTS (SELECT 1 FROM role_permissions)
ON CONFLICT (role_name, permission) DO NOTHING;
