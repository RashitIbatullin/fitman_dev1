# Фитнес-менеджер (ФитСинтез) - DEV1

Система автоматизации процессов фитнес-центра.

## 🚀 Возможности

- Управление помещениями
- Управление оборудованием
- Управление пользователями (Клиенты, Инструкторы, Тренеры, Администраторы)
- Планы тренировок
- Контроль антропометрии
- Расписание занятий
- Интеграция с фин.системами

## 🛠 Технологии

### Backend
- Dart Frog (Dart)
- Shelf (Server) 
- PostgreSQL
- JWT аутентификация

### Frontend
- Flutter (Dart)
- Riverpod для управления состоянием
- Go Router для навигации

## 📦 Установка

### Предварительные требования
- Dart SDK 3.0+
- Flutter SDK 3.0+
- PostgreSQL 15+

## Окружения

- `dev` — локальная разработка: `backend/.env.dev`, `frontend/.env.dev`;
- `test` — тестовая база: `backend/.env.test`, `frontend/.env.test`;
- `demo` — демонстрационный стенд: `backend/.env.demo`,
  `frontend/.env.demo`, `utils/init_db_demo.ps1`; базы `fitman_demo_1` и
  `fitman_demo_2` для двух demo-инстансов;
- `prod` — production: `backend/.env.prod`, `frontend/.env.prod`.

Подробнее о demo-профиле, отдельной базе `fitman_demo` и сборке Demo-клиента:
[docs/demo-environment.md](docs/demo-environment.md).
"# fitman_dev1" 
