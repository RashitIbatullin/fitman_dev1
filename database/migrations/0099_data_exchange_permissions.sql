-- Право файлового импорта/экспорта основных таблиц: только администратор.
-- Строки добавляются только в уже заполненную матрицу; новые установки
-- получают права из PermissionSeeder.
INSERT INTO role_permissions (role_name, permission, allowed)
SELECT 'admin', permission, true
  FROM (
    VALUES
      ('data_exchange.view'),
      ('data_exchange.create'),
      ('data_exchange.edit'),
      ('data_exchange.archive')
  ) AS defaults(permission)
 WHERE EXISTS (SELECT 1 FROM role_permissions LIMIT 1)
ON CONFLICT (role_name, permission) DO NOTHING;
