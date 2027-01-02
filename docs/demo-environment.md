# DEMO-окружение ФитСинтез

**Назначение:** отдельный профиль для демонстрационного стенда и показа
заказчику. Не является production-окружением.

## Состав

| Файл | Назначение |
| --- | --- |
| `backend/.env.demo` | Полный набор серверных настроек: PostgreSQL, JWT, CORS, логирование, часовой пояс, параметры сервера, демо-ключи 1С и уведомлений |
| `frontend/.env.demo` | `BASE_URL=https://fitsintez.ru` для demo-сборки клиента |
| `utils/init_db_demo.ps1` | Создание/пересоздание отдельной БД `fitman_demo`, базовой схемы, миграций и demo-данных |
| `utils/build_demo_release.ps1` | Сборка demo APK с `--dart-define=env=demo` |
| `utils/build_demo_web.ps1` | Сборка demo Flutter Web с `--dart-define=env=demo` |

`.env.demo` добавлен в assets пакета `frontend` и доступен при сборке
через `--dart-define=env=demo`.

## База данных

`init_db_demo.ps1` использует собственную базу `fitman_demo`; базы
`fitman_dev1` и `fitman_test_1` не затрагиваются.

Скрипт пересоздаёт `fitman_demo` целиком: базовые SQL-файлы из `database/`,
все миграции, затем сид. Перед запуском убедитесь, что данные в
`fitman_demo` не нужны.

Примеры:

```powershell
.\utils\init_db_demo.ps1
.\utils\init_db_demo.ps1 -Mode demo
.\utils\init_db_demo.ps1 -SkipSeed
.\utils\init_db_demo.ps1 -Mode medium -WithScheduleDemo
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

`init_db_demo.ps1` сам выставляет `DART_ENV=demo` для миграций и сида.

## Сборка Demo-клиента

```powershell
.\utils\build_demo_release.ps1
.\utils\build_demo_web.ps1
```

APK появится в корне проекта с именем `app_demo_release_*.apk`.
Веб-сборка будет в `build/web`.

`frontend/.env.demo` направлен на текущий демонстрационный сервер
`https://fitsintez.ru`. Для локального Flutter Web измените `BASE_URL`
на `http://127.0.0.1:8080`.

## Демо-доступы

- администратор: `admin@fitman.ru` / `admin123`;
- менеджер: `manager@fitman.ru` / `manager123`;
- тренер: `trainer@fitman.ru` / `trainer123`;
- инструктор: `instructor@fitman.ru` / `instructor123`;
- клиент: `client@fitman.ru` / `client123`.

Перед публичным показом эти пароли стоит заменить.
