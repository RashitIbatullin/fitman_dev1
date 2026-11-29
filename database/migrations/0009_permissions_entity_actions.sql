-- Переход к правам «сущность × действие».
--
-- Матрица теперь состоит из четырёх действий на каждую сущность:
-- view, create, edit, archive. Коды собираются как `<сущность>.<действие>`
-- (например, `catalog.work_schedule.edit`), поэтому выдача одного
-- справочника не открывает остальные.
--
-- В матрицу входят только сотрудники: администратор, менеджер, тренер,
-- инструктор. Исполнитель и клиент работают по фиксированным правилам
-- в коде (AccessPolicy) и из матрицы удаляются.
--
-- Старые агрегированные коды (users.manage, catalogs.manage,
-- services.catalog.manage и т. п.) больше не проверяются маршрутами,
-- поэтому их строки удаляются. После миграции таблица пуста, и
-- PermissionService показывает и применяет стартовые права из
-- AccessPolicy; первое изменение в матрице переносит их в БД.

DELETE FROM user_permission_overrides
WHERE permission IN (
  'system.manage',
  'users.view',
  'users.manage',
  'roles.manage',
  'staff.view',
  'clients.view',
  'clients.manage',
  'instructor.view',
  'groups.view',
  'groups.manage',
  'schedule.manage',
  'appointments.view',
  'appointments.act',
  'rooms.manage',
  'equipment.manage',
  'support_staff.manage',
  'catalogs.manage',
  'services.catalog.view',
  'services.catalog.manage',
  'services.purchases.view',
  'services.purchases.create',
  'services.purchases.manage',
  'services.staff',
  'audit.view',
  'analytics.manage'
);

DELETE FROM role_permissions
WHERE permission IN (
  'system.manage',
  'users.view',
  'users.manage',
  'roles.manage',
  'staff.view',
  'clients.view',
  'clients.manage',
  'instructor.view',
  'groups.view',
  'groups.manage',
  'schedule.manage',
  'appointments.view',
  'appointments.act',
  'rooms.manage',
  'equipment.manage',
  'support_staff.manage',
  'catalogs.manage',
  'services.catalog.view',
  'services.catalog.manage',
  'services.purchases.view',
  'services.purchases.create',
  'services.purchases.manage',
  'services.staff',
  'audit.view',
  'analytics.manage'
);

-- Исполнитель и клиент больше не настраиваются матрицей.
DELETE FROM role_permissions
WHERE role_name IN ('executor', 'client');

COMMENT ON TABLE role_permissions IS
  'Права ролей сотрудников: <сущность>.<действие> (view/create/edit/archive).';
