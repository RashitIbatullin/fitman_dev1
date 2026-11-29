# Матрица готовности модулей FitMan

Обновляется после каждой модульной сессии. Обозначения: ✅ — сделано,
⚠️ — частично, ⬜ — не начато.

## Сессия 2. Пользователи и доступ

**Дата:** 23.11.2026  
**Ветка:** `feature/logging-foundation`  
**Связанные документы:** [план логирования и аудита](logging-audit-plan.md),
[шаблон модуля](module-template.md)

| Модуль | Схема | API | UI | Тесты | Лог | Аудит | Статус |
| --- | --- | --- | --- | --- | --- | --- | --- |
| users | ✅ | ✅ | ✅ | ⚠️ | ✅ | ✅ | вертикальный срез |
| rooms | ✅ | ✅ | ✅ | ⚠️ | ✅ | ✅ | вертикальный срез (1b) |
| schedule | ✅ | ⚠️ | ⬜ | ⬜ | ⬜ | ⬜ | — |

### Что сделано по users/access

- миграция `0002_users_settings.sql`: строки `user_settings` для существующих
  пользователей, индексы `users(archived_at)`, `users(last_name, first_name)`,
  `user_roles(role_id)`;
- слои `UsersController → UserService → UserRepository`; сервис владеет
  транзакцией, репозиторий принимает `Session?`;
- аудит в транзакции: `users` (`INSERT/UPDATE/ARCHIVE/RESTORE`),
  `user_roles` (`INSERT/UPDATE`), `user_settings` (`INSERT/UPDATE`),
  `client_profiles`, `employee_profiles`;
- `AuditService` маскирует `password_hash`, `sms_code`, `jwt_refresh_token`
  и токены во вложенных снимках;
- ошибки — через `AppException` (`VALIDATION_ERROR`, `UNAUTHORIZED`,
  `FORBIDDEN`, `NOT_FOUND`, `CONFLICT`), клиенту не уходят SQL и стек;
- чтение и запись `user_settings` (`send_notifications`, `hour_notification`)
  в payload пользователя; `GET/PUT /api/profile/settings` и админские
  `/api/users/<id>/settings`;
- `POST /api/users/<id>/reset-password` и legacy-сброс по email;
  `POST /api/users/<id>/restore`;
- поля фронтенда принимаются и в camelCase, и в snake_case
  (`first_name`, `send_notification`, `archived_at` и т. д.);
- аутентификация: вход только по телефону, архивная учётная запись
  блокируется; самостоятельная регистрация — только роль `client`;
- логи: создание/обновление/архивация/восстановление/смена ролей/сброс пароля/
  настройки/аватар пишут `entity`, `entity_id`, `actor_id`, `request_id`;
  телефоны, email и пароли не логируются.

### Тесты

- `backend/test/users/user_policy_test.dart` — политика паролей, ролей,
  архивации (всегда);
- `backend/test/users/user_service_integration_test.dart` — транзакционный
  сервис на фейковом репозитории: аудит, конфликт email, отказ по ролям;
- `backend/test/audit/audit_integration_test.dart` — маскирование снимков;
  DB-тесты требуют `RUN_DB_TESTS=true`.

### Осознанно не сделано в сессии 2

- RLS и контекст актора на уровне PostgreSQL — техдолг из плана (этап 7);
- пагинация списка пользователей;
- блокировка после 5 неудачных входов и словарная проверка паролей;
- вход по email (сейчас только телефон) и смена пароля при первом входе;
- `notification_email`/`notification_push` в API и UI;
- экран истории аудита и frontend-контракт `ApiException` — сессии 5 и 14;
- аудит связей менеджер–клиент/инструктор/тренер — до сессии групп.

### Следующая сессия

Сессия 3 — справочники: цели, уровни, виды активности, типы тела,
типы упражнений, BMR-формулы; API справочников и экраны-заглушки.

## Итерация: аудит оставшихся write-path MVP

**Дата:** 29.11.2026  
**Ветка:** `feature/audit-mvp-write-paths`  
**Связанные документы:** [план логирования и аудита](logging-audit-plan.md),
[шаблон модуля](module-template.md)

### Что сделано

- `equipment_items`: аудит `INSERT`/`UPDATE` при создании, изменении и
  изменении фото (`POST/DELETE .../photos`); `ARCHIVE`/`RESTORE` переведены
  с контроллера на сервис и пишут снимки до/после;
- `equipment_types`: аудит `INSERT`/`UPDATE`/`ARCHIVE`/`RESTORE`;
- `training_groups`: аудит `INSERT`/`UPDATE`/`ARCHIVE`, добавления и удаления
  участника (`training_group_members`), перемещения клиента
  (`training_group_member_movements` / `training_group_users_remove`),
  замены и удаления сотрудника группы (снимок `training_groups` + причина);
- `support_staff`: аудит `INSERT`/`UPDATE`/`ARCHIVE`/`RESTORE`;
- транзакция принадлежит сервису: `EquipmentServiceImpl`, `GroupService`,
  `SupportStaffService`; репозитории принимают `Session?` и не открывают
  вложенных `runTx`;
- контроллеры передают `AuditContext.fromRequest(...)`, внутренние ошибки
  уходят через `AppException`, без `e.toString()` клиенту;
- `ServiceCatalogService` принимает `AuditService` для тестов подмены сбоя
  записи аудита.

### Тесты

- `backend/test/services/service_audit_integration_test.dart` — реальная
  PostgreSQL: commit создания и изменения услуги → запись `audit_log`;
  сбой записи аудита → откат услуги; изменение несуществующей услуги →
  `NOT_FOUND` и без записи аудита.
- запуск: `RUN_DB_TESTS=true dart test test/services/service_audit_integration_test.dart`;
- тестовая БД: `.\utils\init_db_test.ps1 -DbName fitman_audit_test`, затем
  `TEST_DB_NAME=fitman_audit_test`.

### Следующий шаг

Матрица прав в БД: `role_permissions`, `user_permission_overrides`,
экраны управления правами; `AccessPolicy` остаётся fallback до миграции.

## Итерация: матрица прав в БД

**Дата:** 29.11.2026  
**Ветка:** `feature/permissions-matrix-db`  
**Связанные документы:** [матрица прав](permissions-matrix.md),
[шаблон модуля](module-template.md)

| Модуль | Схема | API | UI | Тесты | Лог | Аудит | Статус |
| --- | --- | --- | --- | --- | --- | --- | --- |
| permissions | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | вертикальный срез |

### Что сделано

- миграция `0008_permissions.sql`: `role_permissions` и
  `user_permission_overrides`, индексы, стартовое заполнение из
  `AccessPolicy` (64 разрешения);
- `PermissionRepository` и `PermissionService`: кэш прав ролей и
  персональных исключений, fallback на `AccessPolicy`, защита
  администратора от блокировки;
- middleware `requirePermission` получает право из БД; `AccessPolicy`
  остаётся резервом;
- API: матрица, права пользователя, личные исключения, `GET /api/permissions/me`;
- аудит изменений прав в транзакции (`role_permissions`,
  `user_permission_overrides`);
- экран «Права доступа» в меню администратора: матрица ролей и
  персональные права с причиной и сбросом;
- интеграционные тесты: роли из БД, исключения, аудит, откат при сбое
  записи аудита, неприкосновенность администратора.

### Осознанно не сделано

- RLS и контекст актора на уровне PostgreSQL;
- матрица по компаниям;
- наследование ролей и условные права (время, филиал);
- отдельный экран истории прав — используется общий аудит.



## Итерация: права «сущность × действие»

**Дата:** 29.11.2026  
**Ветка:** `feature/permissions-entity-actions`  
**Связанные документы:** [матрица прав](permissions-matrix.md),
[шаблон модуля](module-template.md)

| Модуль | Схема | API | UI | Тесты | Лог | Аудит | Статус |
| --- | --- | --- | --- | --- | --- | --- | --- |
| permissions | ⚠️ | ✅ | ✅ | ✅ | ✅ | ✅ | вертикальный срез |

### Что сделано

- каждая сущность получает четыре права: `view`, `create`, `edit`,
  `archive` (33 сущности, 132 права);
- каталоги живут в своих разделах и помечаются в списке: право на
  «Расписание работы центра» не открывает остальные справочники;
- экран «Права доступа»: раздел → список сущностей и каталогов →
  карточка сущности с четырьмя действиями;
- в матрице остались только сотрудники (админ, менеджер, тренер,
  инструктор); исполнитель и клиент исключены и работают по
  фиксированным правилам в `AccessPolicy`;
- проверка прав на маршрутах — по таблице `ResourceRoutePolicy`:
  сущность из пути, действие из метода; неизвестный маршрут доступен
  только администратору;
- стартовые права живут только в `AccessPolicy`: SQL-сид не дублируется,
  `bin/migrate.dart` после миграций заполняет пустую матрицу тем же
  сидером, что и `PermissionService`;
- fallback-матрица показывает стартовые права из кода, а не нули;
- тесты: `access_policy_test.dart`, `resource_route_policy_test.dart`.

### Осознанно не сделано

- отдельное право «открытие раздела» — следствие просмотра;
- права на self-service маршруты клиента (своя карточка, калории)
  остаются проверкой авторизации, а не правом сущности;
- RLS и контекст актора на уровне PostgreSQL.
