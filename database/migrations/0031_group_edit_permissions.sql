-- Права на группы: все сотрудники смотрят, редактируют администратор и
-- ответственный менеджер группы.
--
-- На уровне матрицы роль «тренер» больше не получает create/edit:
-- конкретную группу тренеру редактировать нельзя. Ограничение «только
-- ответственный менеджер» проверяется в GroupService, потому что матрица
-- прав не знает про конкретную группу.
--
-- Уже выданные вручную персональные исключения не трогаем: администратор
-- может выдать их осознанно.

DELETE FROM role_permissions
 WHERE role_name = 'trainer'
   AND permission IN ('training_groups.create', 'training_groups.edit');

INSERT INTO role_permissions (role_name, permission, allowed)
SELECT role_name, permission, TRUE
  FROM (VALUES
    ('admin', 'training_groups.view'),
    ('manager', 'training_groups.view'),
    ('trainer', 'training_groups.view'),
    ('instructor', 'training_groups.view')
  ) AS required(role_name, permission)
ON CONFLICT (role_name, permission)
DO UPDATE SET allowed = TRUE, updated_at = NOW();
