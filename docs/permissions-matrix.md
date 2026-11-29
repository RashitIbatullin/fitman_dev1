# Матрица прав в БД

**Дата:** 29.11.2026  
**Ветка:** `feature/permissions-matrix-db`  
**Связанные документы:** [module-template.md](module-template.md),
[module-status.md](module-status.md), [logging-audit-plan.md](logging-audit-plan.md)

Права переехали из кода в PostgreSQL. `AccessPolicy` остаётся fallback:
пока матрица пуста или БД недоступна, поведение не меняется.

---

## 1. Схема

`database/migrations/0008_permissions.sql`:

| Таблица | Назначение |
| --- | --- |
| `role_permissions` | право роли: `allowed = true` разрешает, `false` запрещает; отсутствие строки — запрещено |
| `user_permission_overrides` | персональное исключение поверх ролей, с причиной |

- ключ роли — `role_name` (совпадает с `roles.name`), ключ права — код из
  `Permissions` (`users.view`, `services.catalog.manage` и т. д.);
- персональное исключение сильнее роли: `allowed = true` выдаёт право,
  `allowed = false` отзывает;
- миграция заполняет матрицу значениями, которые до этого были в
  `AccessPolicy`, поэтому включение ничего не меняет для сотрудников;
- каждая таблица имеет `id` для `audit_log.row_pk`;
- изменять матрицу может только администратор, изменения пишутся в аудит
  в той же транзакции.

Коды, русские названия и группы прав — в
`backend/lib/security/permission_catalog.dart`; экран получает их с сервера,
а не хранит копию.

---

## 2. Разрешение прав

`PermissionService` (backend):

1. читает `role_permissions` и кэширует разрешённые права по ролям;
2. объединяет права всех ролей пользователя;
3. применяет `user_permission_overrides`;
4. кэширует персональные исключения по пользователю.

Особенности:

- `admin` всегда проходит проверку (`AccessPolicy.isAdmin`) — защита от
  блокировки администратора собственной матрицей;
- ошибка чтения БД или пустая таблица → fallback на `AccessPolicy`
  с предупреждением в лог;
- первое изменение матрицы на пустой таблице сначала переносит в неё
  политику из кода, затем применяет правку;
- после записи кэш сбрасывается.

`requirePermission(permission, service)` в middleware спрашивает
`PermissionService`, поэтому все существующие маршруты автоматически
работают через БД.

---

## 3. API

| Метод | Путь | Назначение |
| --- | --- | --- |
| GET | `/api/permissions/matrix` | роли, права, текущие разрешения |
| PUT | `/api/permissions/matrix` | `{role, permission, allowed}` — право роли |
| GET | `/api/permissions/me` | итоговые права текущего пользователя |
| GET | `/api/users/<id>/permissions` | права пользователя, роли, исключения |
| PUT | `/api/users/<id>/permissions/<permission>` | `{allowed, reason}` — личное право |
| DELETE | `/api/users/<id>/permissions/<permission>` | сброс личного права |

- все маршруты, кроме `/api/permissions/me`, требуют `system.admin`;
- ошибки — по общему контракту `{"error":{"code","message","requestId"}}`;
- аудит: `role_permissions` (`INSERT`/`UPDATE`),
  `user_permission_overrides` (`INSERT`/`UPDATE`/`DELETE`).

---

## 4. Экран

`frontend/lib/modules/permissions/screens/permissions_matrix_screen.dart`,
вход — меню администратора «Права доступа»:

- вкладка «Роли» — матрица по группам прав, переключение чипа сохраняет
  изменение сразу;
- вкладка «Персональные права» — выбор пользователя, его роли, эффективные
  права, переключатели с причиной и сброс личного права;
- ошибки — `SnackBar`, пустое состояние и ошибка различаются.

---

## 5. Тесты и раскатка

```powershell
# backend, без БД
dart test

# интеграционные тесты матрицы
$env:RUN_DB_TESTS='true'
$env:TEST_DB_NAME='fitman_audit_test'
dart test test/permissions/permission_service_integration_test.dart
```

Тестовая БД: `.\utils\init_db_test.ps1 -DbName fitman_audit_test`, затем
накатить миграции (`dart run bin/migrate.dart` или `psql -f`).

Порядок раскатки:

1. применить `0008_permissions.sql`;
2. проверить, что матрица заполнена (64 строки стартовых разрешений);
3. открыть «Права доступа» и сверить с ожиданиями;
4. только после этого менять права ролей.

До применения миграции сервер продолжает работать на `AccessPolicy`;
экран вернёт ошибку загрузки, запись прав недоступна.

---

## 6. Осознанно не сделано

- RLS и контекст актора на уровне PostgreSQL;
- матрица по компаниям (мультитенантность остаётся schema-based);
- наследование ролей и составные условия (время, филиал);
- экран истории изменений прав — используется общий журнал аудита.
