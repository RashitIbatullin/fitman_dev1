# Сайт платформы ФитСинтез

Статический корпоративный B2B-сайт (SSG) для руководителей, тренеров и
ИТ-специалистов фитнес-центров. Не является клиентским порталом, не
использует CanvasKit. На сайте нет форм обратной связи, сбора заявок, воронок
и подключённой аналитики по умолчанию: связь только по email
`fitsintez@mail.ru`.

Оформление использует фирменную палитру и настоящие SVG-логотипы
`frontend/assets/images` (копии лежат в `web/assets/images`). Иконки карточек —
инлайновые SVG из `lib/src/icons.dart`.

## Команды

```powershell
cd site
dart pub get
dart analyze
dart test

# Production-сборка
dart run bin/build.dart --site-url "https://ваш-домен" --out build

# Локальный просмотр собранного сайта
dart run bin/preview.dart --dir build --port 8090
```

Параметры сборки:

| Параметр | По умолчанию | Назначение |
| --- | --- | --- |
| `--site-url` | `http://localhost:8080` | canonical, Open Graph, sitemap |
| `--sales-email` | `fitsintez@mail.ru` | контакт на сайте |
| `--sales-phone` | пусто | телефон не публикуется без значения |
| `--analytics-id` | пусто | Яндекс.Метрика; загружается только после согласия |
| `--out` | `build` | каталог сборки |

Сайт не обращается к backend: все CTA ведут на `mailto:fitsintez@mail.ru`
или на страницу `/contacts/`.

Полная документация — [../docs/platform-site.md](../docs/platform-site.md).
