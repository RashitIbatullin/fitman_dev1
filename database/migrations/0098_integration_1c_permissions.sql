-- Право интеграции с 1С: только администратор.
--
-- Новые установки получают права из PermissionSeeder после миграций,
-- поэтому здесь строка добавляется только в уже заполненную матрицу,
-- чтобы не отключить fallback AccessPolicy на пустой таблице.
INSERT INTO role_permissions (role_name, permission, allowed)
SELECT 'admin', permission, true
  FROM (
    VALUES
      ('integration_1c.view'),
      ('integration_1c.create'),
      ('integration_1c.edit'),
      ('integration_1c.archive')
  ) AS defaults(permission)
 WHERE EXISTS (SELECT 1 FROM role_permissions LIMIT 1)
ON CONFLICT (role_name, permission) DO NOTHING;
