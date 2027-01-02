# DEMO-окружение ФитСинтез

**Назначение:** отдельный профиль для демонстрационного стенда и показа
заказчику. Не является production-окружением.

## Состав

| Файл | Назначение |
| --- | --- |
| `backend/.env.demo` | Полный набор серверных настроек demo-инстанса 1: PostgreSQL, JWT, CORS, логирование, часовой пояс, параметры сервера, демо-ключи 1С и уведомлений |
| `frontend/.env.demo` | `BASE_URL=https://fitsintez.ru` для demo-сборки клиента |
| `utils/init_db_demo.ps1` | Параметризованное создание/пересоздание demo-БД, базовой схемы, миграций и demo-данных |
| `utils/build_demo_release.ps1` | Сборка demo APK с `--dart-define=env=demo` |
| `utils/build_demo_web.ps1` | Сборка demo Flutter Web с `--dart-define=env=demo`; поддерживает `-BaseHref`, `-BaseUrl`, `-OutputDir` |

`.env.demo` добавлен в assets пакета `frontend` и доступен при сборке
через `--dart-define=env=demo`.

## База данных

По умолчанию `init_db_demo.ps1` создаёт базу `fitman_demo_1`. Номер
инстанса задаётся параметром `-Instance`: например, `-Instance 2` использует
`fitman_demo_2`. Базы `fitman_dev1`, `fitman_test_1` и
`fitman` не затрагиваются.

Скрипт пересоздаёт выбранную demo-базу целиком: базовые SQL-файлы из
`database/`, все миграции, затем сид. Перед запуском убедитесь, что данные
в этой базе не нужны.

Параметры:

- `-Instance` — номер demo-инстанса, по умолчанию `1`;
- `-DbName`, `-DbHost`, `-DbPort`, `-DbUser`, `-DbPass` — переопределение
  подключения;
- `-AdminUser`, `-AdminPass` — учётная запись с правом создавать базы;
- `-Mode` — `demo` или `medium`, по умолчанию `medium`;
- `-WithScheduleDemo` — дополнительно создать демо-расписание и занятия;
- `-SkipSeed` — только схема и миграции;
- `-KeepDatabase` — не удалять существующую базу (не рекомендуется);
- `-EnvFile` — базовый env-файл, по умолчанию `backend\.env.demo`.

Для миграций и сида скрипт создаёт временный env-файл и задаёт
`DART_ENV`, поэтому выбранная база не подменяется значениями из
`backend\.env.demo`.

Примеры:

```powershell
.\utils\init_db_demo.ps1
.\utils\init_db_demo.ps1 -Instance 2 -Mode demo
.\utils\init_db_demo.ps1 -Instance 1 -Mode medium -WithScheduleDemo
.\utils\init_db_demo.ps1 -DbName fitman_demo_2 -DbUser fitman_demo_2 -DbPass '***'
```

По умолчанию используется режим `medium`. Флаг `-WithScheduleDemo`
дополнительно создаёт демо-расписание и занятия и доступен только с
`-Mode medium`.

## Запуск backend локально

```powershell
cd backend
$env:DART_ENV = "demo"
dart run bin/server.dart
```

`init_db_demo.ps1` сам выставляет `DART_ENV` на временный demo-env для
миграций и сида.

## Сборка Demo-клиента

```powershell
.\utils\build_demo_release.ps1
.\utils\build_demo_web.ps1
.\utils\build_demo_web.ps1 -BaseHref /demo/1/ -BaseUrl https://fitsintez.ru/demo/1 -OutputDir C:\temp\demo1-web
```

APK появится в корне проекта с именем `app_demo_release_*.apk`.
Веб-сборка будет в `build/web`.

`frontend/.env.demo` направлен на текущий демонстрационный сервер
`https://fitsintez.ru`. Для локального Flutter Web измените `BASE_URL`
на `http://127.0.0.1:8081`.

## Demo-инстансы на сервере

На сервере `159.200.2.82` развёрнуты два изолированных инстанса:

| Инстанс | URL | Backend | База | Каталог |
| --- | --- | --- | --- | --- |
| 1 | `https://fitsintez.ru/demo/1/` | `127.0.0.1:8081` | `fitman_demo_1` | `/opt/fitman_demo_1` |
| 2 | `https://fitsintez.ru/demo/2/` | `127.0.0.1:8082` | `fitman_demo_2` | `/opt/fitman_demo_2` |

У каждого инстанса свои роль PostgreSQL, `.env.demo`, каталоги `uploads`
и `logs`, systemd-сервис (`fitman-demo-1`, `fitman-demo-2`) и web-сборка.
Nginx проксирует `/<demo>/api/`, `/<demo>/uploads/` и WebSocket
`/<demo>/api/chat/ws` на соответствующий локальный порт.

На сервере включён swap 2 ГБ; backend-сервисы работают под systemd и
перезапускаются автоматически.

Конфигурация nginx: `/etc/nginx/sites-available/fitsintez-site`.

## Демо-доступы

- администратор: `admin@fitman.ru` / `admin123`;
- менеджер: `manager@fitman.ru` / `manager123`;
- тренер: `trainer@fitman.ru` / `trainer123`;
- инструктор: `instructor@fitman.ru` / `instructor123`;
- клиент: `client@fitman.ru` / `client123`.

Перед публичным показом эти пароли стоит заменить.
