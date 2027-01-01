# Внешние каналы уведомлений: Email, SMS, Push (FCM)

**Дата:** 31.12.2026  
**Статус:** in-app и WebSocket-чат сохранены; добавлены транзакционный outbox,
воркер, адаптеры, настройки, шаблоны, предпочтения, устройства, журнал,
роли по умолчанию и кампании аналитических групп.  
**Миграция:** `database/migrations/0101_offline_sync_notifications.sql`.  
**Связанные документы:** [офлайн-режим](offline-mode.md),
[готовность модулей](module-status.md), [матрица прав](permissions-matrix.md),
[ТЗ: подсистема уведомлений](tz-split/part-2/05-podsistema-uvedomleniy-notification-service.md).

## 1. Архитектура

```
Бизнес-событие в транзакции
  → in-app notifications (как раньше)
  → notification_deliveries (outbox, status=pending/suppressed)
  → COMMIT
  → NotificationDeliveryWorker (bin/server.dart, таймер 10 с)
       claim FOR UPDATE SKIP LOCKED + lease
       рендер шаблона → адаптер (SMTP / HTTP SMS / FCM HTTP v1)
       sent | failed с next_retry_at | dead_letter | delivered
```

`NotificationService.notifyUsers`, `notifyLesson`, `notifyChatMessage` и
`LessonReminderService` создают внешние задания в той же транзакции, что и
in-app уведомление. Отправка начинается только после commit. In-app-уведомления
и WebSocket-чат не заменены: при выключенных внешних каналах поведение
прежнее. Отсутствие таблиц миграции `0101` (например, в старой тестовой БД)
безопасно отключает только внешнюю часть.

## 2. Модель данных

| Таблица | Назначение |
| --- | --- |
| `notification_channel_settings` | канал, включение, тестовый режим, провайдер, JSON-конфигурация, зашифрованные секреты/имя env-переменной, таймаут, повторы, батч, лимиты |
| `notification_templates` | событие + канал + локаль, тема/текст/HTML, активность, версия, признак шаблона по умолчанию |
| `notification_preferences` | общий переключатель, тихие часы, часовой пояс, время напоминания, согласия |
| `notification_role_defaults` | матрица «роль × событие × канал» по умолчанию |
| `notification_channel_preferences` | пользовательские переопределения матрицы |
| `notification_devices` | пользователь, платформа, SHA-256 токена, зашифрованный токен, версия приложения, active, last_seen |
| `notification_campaigns` | кампания аналитической группы: каналы, статус, фильтры, счётчики, расписание |
| `notification_campaign_recipients` | снимок состава кампании |
| `notification_deliveries` | outbox/журнал: событие, получатель, канал, шаблон, маскированный адрес, payload, статус, попытки, ошибка, внешний id, timestamps, correlation id, lease |
| `notification_channel_usage` | суточный счётчик для лимитов канала |

Уникальный ключ доставки:
`event_key | channel | user_id | device/primary | template_code`.
Повтор воркера или повторная постановка события не создаёт вторую отправку.
`event_key` для напоминания включает занятие, пользователя, время начала и
этап; для сообщения чата — id сообщения; для кампании — id кампании.

## 3. Состояния и ошибки

`pending → processing → sent | delivered | failed → processing ... → dead_letter`.
Также есть `cancelled` и `suppressed`.

- `suppressed`: нет email/телефона/токена или нет согласия; причина в
  `error_code` (`no_email`, `no_phone`, `no_consent`), текст не отправляется.
- Сеть/таймаут/408/425/429/5xx — повтор с экспоненциальной задержкой
  (`retry_base_seconds`, `retry_max_seconds`), `Retry-After` учитывается.
- 4xx вроде неверного адреса/невалидного FCM-токена — без бесконечного
  повтора; невалидный токен деактивируется.
- После исчерпания `max_attempts` — `dead_letter` и in-app уведомление
  администратору.
- Claim защищён advisory lock по каналу, lease и `FOR UPDATE SKIP LOCKED`;
  проверяются суточный лимит и число попыток за минуту. Батчи ограничены
  `batch_size`.
- `processing` с истёкшим lease может быть забран повторно; уникальность
  доставки и внешний id снижают риск дубля. Провайдеры без идемпотентности
  по внешнему id требуют отдельной настройки на стороне шлюза.

## 4. Провайдеры и секреты

Каналы по умолчанию **выключены**. SMTP/SMS/FCM-учётные данные не
подключены и не входят в репозиторий.

- **Email** — SMTP (`mailer`): host, port, ssl/starttls, from, reply_to,
  from_name; логин/пароль — только в секретах. Формируются plain-text и HTML,
  тема, Reply-To. Подключение проверяется только тестовой отправкой; отдельный
  IMAP-опрос bounce/жалоб не реализован.
- **SMS** — универсальный HTTP-адаптер, не привязанный к оператору: URL,
  method (GET/POST/PUT/PATCH), headers, auth (`bearer/basic/header/query`),
  body с `{{phone}}`, `{{message}}`, `{{sender}}`, `success_path`,
  `success_values`, `external_id_path`, `error_path`. Длина ограничена 480
  символов, в журнале можно оценить сегменты; фактическая тарификация —
  на стороне оператора.
- **Push** — FCM HTTP v1: project_id в конфигурации, сервисный аккаунт в
  секретах (`service_account_json`, строка JSON или объект). OAuth2-токен
  получается через `googleapis_auth`. Отправляются notification + data
  (`event_type`, `deep_link`, `lesson_id`, `chat_id`, `delivery_id`).
  `sent` означает принятие FCM; статус фактической доставки на устройство
  зависит от доступного FCM API и в этой итерации не опрашивается.

### Секреты

Секреты шифруются AES-256-GCM общим `AppSecretStore`. Ключ — переменная
окружения `NOTIFICATION_ENCRYPTION_KEY` (base64, 32 байта); для совместимости
допускается fallback на `INTEGRATION_1C_ENCRYPTION_KEY`. Альтернатива —
`credential_env_var`: JSON-секреты в переменной окружения, без шифротекста в
БД. API не возвращает секреты, конфигурация маскируется, аудит — через
`AuditService` с маскированием. Пароль/токен не пишется в логи и ошибки;
`NotificationContactMasker` маскирует email, телефоны и ключевые слова.

Примеры (значения условные, реальные секреты не коммитить):

```json
// Email, config
{"host":"smtp.example.test","port":587,"starttls":true,"from":"noreply@example.test","from_name":"ФитСинтез","reply_to":"support@example.test"}
```

```json
// Email, credentials (только в защищённом поле)
{"username":"smtp-user","password":"change-me"}
```

```json
// SMS, config
{
  "url":"https://sms.example.test/send",
  "method":"POST",
  "headers":{"Content-Type":"application/json"},
  "auth":{"type":"bearer"},
  "body":{"phone":"{{phone}}","message":"{{message}}","sender":"Fitman"},
  "success_path":"status",
  "success_values":["accepted","queued"],
  "external_id_path":"id"
}
```

```json
// Push, config
{"project_id":"fitman-example"}
```

```json
// Push, credentials
{"service_account_json":"{\"type\":\"service_account\",\"project_id\":\"fitman-example\",\"client_email\":\"...\",\"private_key\":\"...\"}"}
```

Настройка: `NOTIFICATION_ENCRYPTION_KEY` в окружении backend → админ-экран
«Каналы уведомлений» → конфигурация и секреты → тест → включить канал.

## 5. События и интеграция

Поддержаны существующие коды `NotificationType`: `lesson_scheduled`,
`lesson_cancelled`, `lesson_rescheduled`, `lesson_room_changed`,
`lesson_reminder`, `closure_cancelled`, `group_announcement`, `slot_booking`,
`login_lead`, `chat_message`, `integration_1c_error`, `other`.

- `slot_booking` — запись на слот; `login_lead` — новая заявка с сайта и
  назначение ответственного; `integration_1c_error` — ошибки обмена;
  `group_announcement` — объявления тренировочных групп.
- Напоминание о занятии по-прежнему проходит защиту `lesson_reminders`;
  внешние задания создаются только после успешного claim, поэтому перезапуск
  сервера не создаёт повторные SMS/Email/Push. Пользовательское
  `lesson_reminder_minutes` заменяет для него три стандартных этапа одним
  выбранным; по умолчанию (`NULL`) правила 24 ч / 2 ч / 15 мин для клиентов и
  15 мин для сотрудников сохранены.
- Чат: внешние задания создаются только для получателей, которые не находятся
  в активном чате (как и раньше для in-app); заголовок — имя/название чата,
  тело — имя отправителя и короткий фрагмент.
- **Не подключено в этой итерации:** приглашение клиента/лида по ссылке
  активации, уведомления о ТО оборудования и конфликте бронирования. В
  текущем коде нет существующих точек их создания и типов `NotificationType`;
  события не выдумывались. Инфраструктура outbox и шаблонов готова — при
  появлении источника достаточно добавить тип и вызов
  `NotificationService.notifyUsers`/`enqueueForRecipients`. `slot_booking`
  покрывает только запись на слот, а не конфликт брони.

## 6. API

Личные (доступны владельцу данных):

- `GET /api/notifications/preferences`, `PUT /api/notifications/preferences`;
- `GET /api/notifications/devices`, `POST /api/notifications/devices`,
  `DELETE /api/notifications/devices/<id>`;
- прежние `GET /api/notifications`, `/unread-count`, `/read-all`,
  `/chat/<chatId>/read`, `/<id>/read` сохранены.

Администратор (`notification_channels.*`, дополнительная проверка роли admin):

- `GET /api/notifications/channels/settings`,
  `PUT /api/notifications/channels/settings` или
  `PUT /api/notifications/channels/<channel>/settings`,
  `POST /api/notifications/channels/<channel>/test`;
- `GET/POST/PUT /api/notifications/templates`,
  `POST /api/notifications/templates/<id>/test`;
- `GET /api/notifications/deliveries` (канал, статус, событие, кампания,
  даты, limit/offset), `GET /api/notifications/deliveries/export`,
  `POST .../deliveries/<id>/retry`, `POST .../deliveries/<id>/cancel`;
- `GET/PUT /api/notifications/role-defaults`;
- `GET /api/notifications/campaigns?group_id=...`,
  `POST /api/notifications/campaigns/preview`,
  `POST /api/notifications/campaigns`,
  `GET /api/notifications/campaigns/<id>`,
  `POST .../campaigns/<id>/cancel`,
  `POST .../campaigns/<id>/retry`,
  `POST .../campaigns/process-due`.

Расширение существующей рассылки: `POST /api/analytic_groups/<id>/mailings`
при наличии `channels` создаёт кампанию и возвращает её JSON; без `channels`
работает прежний in-app-путь. Предпросмотр получателей —
`POST /api/notifications/campaigns/preview`.

## 7. Шаблоны

Переменные: `title`, `body`, `client_name`, `training_time`, `lesson_title`,
`sender_name`, `chat_fragment`, `group_name`, `deep_link`, `event_type`,
`reminder_minutes`. Неизвестная переменная и незакрытая скобка — ошибка
сохранения/рендера. HTML экранируется; SMS/Push схлопывают переводы строк и
ограничиваются по длине (SMS 480, Push title 120/body 1000, Email subject
255). Для каждого события/канала создан шаблон по умолчанию; администратор
может менять тему/текст/HTML и активность, видеть предпросмотр (через
тестовую отправку) и отправлять тест.

Вложения и полные медицинские данные в SMS/Push/Email не включаются.

## 8. Предпочтения, согласия, тихие часы

- Общий переключатель отключает in-app и внешние каналы.
- Матрица «событие × канал»: пользовательское значение приоритетнее значения
  роли; для in-app безопасное значение по умолчанию — `true`.
- Email/SMS: сервисные и маркетинговые согласия раздельны. Маркетинговые
  Email/SMS требуют явного opt-in; при отказе доставка получает
  `suppressed`. Без email/телефона — `suppressed` с причиной.
- SMS в интерфейсе сопровождается предупреждением о платности.
- Тихие часы: внешняя доставка не отправляется в это время, а переносится
  на окончание тихого периода; часовой пояс берётся из предпочтений
  (по умолчанию `Asia/Yekaterinburg`). In-app остаются доступны.
- Значения роли по умолчанию задаёт администратор; пользователь
  переопределяет их на экране «Профиль → Настройки уведомлений».
- Изменения предпочтений и значений ролей пишутся в аудит.

## 9. Массовые рассылки

- Архивная группа запрещена; пустая рассылка запрещена.
- Для автоматической группы состав пересчитывается в момент отправки, для
  фиксированной — используется текущий состав; автор исключается.
- Тема ≤ 255, текст ≤ 2000 символов. Каналы: in-app, Email, SMS, Push.
- Предпросмотр показывает число получателей по каналам и причины пропуска;
  выключенный администратором канал выбрать нельзя.
- Создаётся кампания со статусом `scheduled`/`completed`/`failed`/`cancelled`;
  доставки — асинхронно через outbox. Запланированную кампанию можно
  отменить; неудачные доставки — повторить. Повторная отправка одному
  получателю в одной кампании/канале исключена уникальным ключом.
- `in_app` создаёт прежнюю запись `analytic_group_mailings` и in-app
  уведомления; внешние каналы — задания очереди. Статистика (отправлено,
  доставлено, ошибки, пропущено) доступна в «Кампании и статистика» на
  экране аналитической группы.
- Если выбран только внешний канал, запись в `analytic_group_mailings` не
  создаётся (исторический журнал in-app рассылок не искажается); кампания
  видна в отдельном списке кампаний.

## 10. Интерфейс администратора

«Админ-панель → Каналы уведомлений»: вкладки «Каналы», «Шаблоны»,
«Журнал», «Роли». Конфигурация провайдера редактируется JSON-полями (см.
примеры выше), секреты write-only, есть тест канала, тест шаблона, фильтры
журнала, повтор/отмена доставки, экспорт CSV в буфер обмена, матрица ролей.
Журнал показывает только маскированные контакты и ошибки без секретов.

## 11. Проверка и ограничения

- `backend/test/notifications/notification_external_unit_test.dart` —
  шаблоны, ретраи, классификация ошибок, SMS-адаптер, SMTP, FCM без
  credentials.
- `backend/test/notifications/notification_queue_integration_test.dart` —
  outbox, дедупликация, воркер с `SKIP LOCKED` и повторным проходом.
- `backend/test/offline/offline_sync_integration_test.dart` — API
  синхронизации.
- Widget-тесты frontend: `offline_indicator_test.dart`,
  `offline_db_test.dart`.

Ограничения: нет web push и service worker; нет реальных учётных данных
провайдеров; нет дополнительных SMS-адаптеров кроме универсального HTTP; нет
IMAP/webhook обработки bounce и жалоб; FCM-статус доставки не опрашивается;
приглашения/ТО/конфликты броней требуют появления источников событий в
существующем коде. Воркер запускается в процессе backend и не заменяет
внешнюю очередь; при нескольких экземплярах backend конкуренция
безопасна благодаря advisory lock, lease и `SKIP LOCKED`.
