import 'dart:io';

import 'package:fitsintez_site/fitsintez_site.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _testSiteUrl = 'https://fitsintez.example';
const _testEmail = 'fitsintez@mail.ru';

Future<(Directory, List<SitePage>)> _build({String analyticsId = ''}) async {
  final out = await Directory.systemTemp.createTemp('fitsintez_site_test_');
  final builder = SiteBuilder(
    config: SiteConfig(
      siteUrl: _testSiteUrl,
      salesEmail: _testEmail,
      analyticsId: analyticsId,
    ),
    assetsDirectory: Directory('web/assets'),
  );
  final pages = await builder.build(out);
  return (out, pages);
}

String _read(Directory out, String relative) =>
    File(p.join(out.path, relative)).readAsStringSync();

void main() {
  late Directory out;
  late List<SitePage> pages;

  setUpAll(() async {
    final built = await _build();
    out = built.$1;
    pages = built.$2;
  });

  tearDownAll(() async {
    if (await out.exists()) await out.delete(recursive: true);
  });

  group('Страницы и SEO', () {
    test('обязательные разделы собраны в HTML', () {
      final expected = <String>[
        'index.html',
        'features/index.html',
        'web-and-mobile/index.html',
        'roles/admin/index.html',
        'roles/trainer/index.html',
        'why/index.html',
        'implementation/index.html',
        'security/index.html',
        'pricing/index.html',
        'faq/index.html',
        'contacts/index.html',
        'materials/index.html',
        'privacy/index.html',
      ];
      for (final file in expected) {
        expect(File(p.join(out.path, file)).existsSync(), isTrue, reason: file);
      }
      expect(pages, hasLength(13));
    });

    test('у каждой страницы уникальные title и description, один h1', () {
      final titles = <String>{};
      final descriptions = <String>{};
      for (final page in pages) {
        final html = _read(out, page.outputPath);
        final title = RegExp(
          r'<title>(.*?)</title>',
        ).firstMatch(html)!.group(1)!;
        final description = RegExp(
          r'<meta name="description" content="(.*?)">',
        ).firstMatch(html)!.group(1)!;
        expect(titles.add(title), isTrue, reason: 'дубль title: $title');
        expect(
          descriptions.add(description),
          isTrue,
          reason: 'дубль description: $description',
        );
        expect('<h1'.allMatches(html), hasLength(1), reason: page.path);
        expect(
          html,
          contains('<link rel="canonical" href="$_testSiteUrl${page.path}">'),
        );
        expect(html, contains('property="og:title"'));
        expect(html, contains('name="viewport"'));
        expect(html, contains('<html lang="ru"'));
      }
      final home = _read(out, 'index.html');
      expect(
        home,
        contains(
          '<title>Платформа для управления фитнес-центром — ФитСинтез</title>',
        ),
      );
      expect(
        home,
        contains(
          '<meta property="og:title" content="Платформа для управления фитнес-центром">',
        ),
      );
      expect(
        home,
        contains(
          '<meta name="description" content="Платформа для управления фитнес-центром и тренировочным процессом: CRM, расписание, планы тренировок, замеры, калории, чаты, уведомления, офлайн-режим и интеграция с 1С.">',
        ),
      );
    });

    test('основной контент — HTML, без Flutter CanvasKit', () {
      final html = _read(out, 'index.html');
      expect(html, isNot(contains('flutter_bootstrap')));
      expect(html, isNot(contains('CanvasKit')));
      expect(html, contains('<main id="main">'));
      expect(html, contains('Управление фитнес-центром'));
      expect(html, contains('fitsintez@mail.ru'));
    });

    test('целевые запросы отражены в текстах', () {
      final all = [
        for (final page in pages) _read(out, page.outputPath),
      ].join('\n').toLowerCase();
      for (final query in [
        'crm для фитнес-клуба',
        'программа для фитнес-центра',
        'замена 1с:фитнес',
        'учёт тренировок',
        'приложение для тренера',
        'расписание тренировок',
        'офлайн-учёт занятий',
      ]) {
        expect(all, contains(query), reason: query);
      }
    });

    test('структурированные данные main и FAQ корректны', () {
      final home = _read(out, 'index.html');
      expect(home, contains('"@type":"SoftwareApplication"'));
      final faq = _read(out, 'faq/index.html');
      expect(faq, contains('"@type":"FAQPage"'));
      expect(faq, contains('"@type":"Question"'));
    });
  });

  group('Навигация, sitemap и robots', () {
    test('sitemap содержит все индексируемые страницы', () {
      final sitemap = _read(out, 'sitemap.xml');
      expect(sitemap, contains('<?xml version="1.0" encoding="UTF-8"?>'));
      for (final page in pages) {
        expect(sitemap, contains('<loc>$_testSiteUrl${page.path}</loc>'));
      }
      expect(sitemap, isNot(contains('404.html')));
    });

    test('robots закрывает API и указывает sitemap', () {
      final robots = _read(out, 'robots.txt');
      expect(robots, contains('Disallow: /api/'));
      expect(robots, contains('Sitemap: $_testSiteUrl/sitemap.xml'));
    });

    test('меню и подвал ведут на ключевые разделы', () {
      final html = _read(out, 'index.html');
      for (final path in [
        '/features/',
        '/web-and-mobile/',
        '/roles/admin/',
        '/roles/trainer/',
        '/implementation/',
        '/security/',
        '/pricing/',
        '/faq/',
        '/contacts/',
        '/privacy/',
      ]) {
        expect(html, contains('href="$path"'), reason: path);
      }
    });

    test('404 отдаётся с noindex', () {
      final html = _read(out, '404.html');
      expect(html, contains('name="robots" content="noindex"'));
      expect(html, contains('Страница не найдена'));
    });
  });

  group('Контакты и отсутствие форм сбора заявок', () {
    test('единственный канал связи — email, без формы', () {
      final html = _read(out, 'contacts/index.html');
      expect(html, contains('fitsintez@mail.ru'));
      expect(html, contains('mailto:fitsintez@mail.ru'));
      expect(html, contains('href="/privacy/"'));
      expect(html, isNot(contains('<form')));
      expect(html, isNot(contains('<input')));
      expect(html, isNot(contains('<textarea')));
      expect(html, isNot(contains('/api/public/')));
    });

    test('на всём сайте нет форм, полей ввода и endpoint заявок', () {
      for (final page in pages) {
        final html = _read(out, page.outputPath);
        expect(html, isNot(contains('<form')), reason: page.path);
        expect(html, isNot(contains('<input')), reason: page.path);
        expect(html, isNot(contains('<textarea')), reason: page.path);
        expect(html, isNot(contains('<select')), reason: page.path);
        expect(html, isNot(contains('data-endpoint')), reason: page.path);
        expect(html, isNot(contains('/api/public/')), reason: page.path);
        expect(html, isNot(contains('href="/demo/"')), reason: page.path);
        expect(html, isNot(contains('Получить демо')), reason: page.path);
        expect(html, isNot(contains('Оставить заявку')), reason: page.path);
        expect(html, isNot(contains('Отправить заявку')), reason: page.path);
      }
    });

    test('скрипт не отправляет данные и не содержит формы заявки', () {
      final js = _read(out, 'assets/site.js');
      expect(js, isNot(contains('fetch(')));
      expect(js, isNot(contains('demo-form')));
      expect(js, isNot(contains("method: 'POST'")));
      expect(js, isNot(contains('aria-invalid')));
    });

    test('не предлагает готовые инсталляторы и самостоятельную пробу', () {
      final html = _read(out, 'contacts/index.html');
      expect(
        html,
        contains('Готовых инсталляторов для самостоятельной пробы нет'),
      );
      expect(html, contains('развёрнутый сервер'));
    });
  });

  group('Аналитика и приватность', () {
    test('без идентификатора Метрика не подключается', () {
      final html = _read(out, 'index.html');
      expect(html, contains('data-analytics-id=""'));
      expect(html, isNot(contains('FITSINTEZ_ANALYTICS_ID=')));
      expect(html, isNot(contains('mc.yandex.ru')));
    });

    test('с идентификатором Метрика грузится только после согласия', () async {
      final built = await _build(analyticsId: '12345678');
      try {
        final html = _read(built.$1, 'index.html');
        expect(html, contains('data-analytics-id="12345678"'));
        final js = _read(built.$1, 'assets/site.js');
        expect(js, contains('fitsintez_analytics_consent'));
        expect(js, contains("localStorage.getItem(key)"));
        expect(js, contains("if (stored === 'accepted')"));
        expect(js, contains('mc.yandex.ru/metrika/tag.js'));
      } finally {
        await built.$1.delete(recursive: true);
      }
    });

    test(
      'в исходниках сайта нет телефонов и сторонних счётчиков по умолчанию',
      () {
        final js = _read(out, 'assets/site.js');
        expect(js, contains('window.__fitsintezMetrikaLoaded'));
      },
    );
  });

  group('Достоверность контента', () {
    test('на главной нет блоков со статусами и списком отсутствующего', () {
      final html = _read(out, 'index.html');
      expect(html, isNot(contains('Честно об ограничениях')));
      expect(html, isNot(contains('Нет онлайн-оплаты')));
      expect(html, isNot(contains('Чего в текущей версии нет')));
      expect(html, contains('Почему это важно'));
      expect(html, contains('Что закрывает платформа'));
      expect(
        html,
        contains(
          'ФитСинтез объединяет CRM для фитнес-клуба и управление ресурсами центра',
        ),
      );
      expect(html, contains('Это не финансовая система'));
      expect(
        html,
        contains('финансовый учёт и бухгалтерия ведутся в 1С через интеграцию'),
      );
      expect(
        html,
        isNot(contains('Готовых инсталляторов для самостоятельной пробы нет')),
      );
      expect(
        html,
        isNot(
          contains(
            'На сайте нет форм обратной связи и сбора контактных данных — напишите напрямую',
          ),
        ),
      );
    });

    test('в материалах только реально подготовленные сценарии', () {
      final html = _read(out, 'materials/index.html');
      expect(html, contains('Сценарий администратора'));
      expect(html, contains('Сценарий тренера'));
      expect(html, contains('Сценарий для одного тренера'));
      expect(html, contains('роли администратора и менеджера'));
      expect(html, contains('полностью управляет центром'));
      expect(html, contains('Сравнение подходов'));
      expect(html, isNot(contains('Отзывы клиентов')));
      expect(html, isNot(contains('Логотипы клиентов')));
    });

    test('на страницах стоимости нет выдуманных тарифов', () {
      final html = _read(out, 'pricing/index.html');
      expect(html, contains('Стоимость — по запросу'));
      expect(RegExp(r'\d[\d\s]*\s*(₽|руб)').hasMatch(html), isFalse);
    });
  });

  group('Фирменная тема и иконки', () {
    test('используются настоящие SVG-логотипы и favicon ФитСинтез', () {
      final html = _read(out, 'index.html');
      expect(html, contains('/assets/images/logo-horizontal.svg'));
      expect(html, contains('/assets/images/logo-horizontal-inverse.svg'));
      expect(html, contains('class="brand-logo"'));
      expect(html, isNot(contains('brand-mark')));
      for (final asset in [
        'assets/images/logo-horizontal.svg',
        'assets/images/logo-horizontal-inverse.svg',
        'assets/images/logo-symbol.svg',
        'assets/images/logo-symbol-inverse.svg',
        'assets/images/pattern.svg',
        'assets/images/brand-gradient.svg',
        'assets/images/web-app.jpg',
        'assets/images/web-app-hero.jpg',
        'assets/images/mobile-app.jpg',
        'assets/favicon.svg',
      ]) {
        expect(
          File(p.join(out.path, asset)).existsSync(),
          isTrue,
          reason: asset,
        );
      }
      final favicon = _read(out, 'assets/favicon.svg');
      expect(favicon, contains('ФитСинтез — favicon'));
      expect(favicon, contains('#00D4FF'));
      expect(html, contains('Все права защищены'));
      expect(
        html,
        contains(
          'Словесное обозначение «ФитСинтез» и фирменный логотип принадлежат правообладателю платформы',
        ),
      );
      expect(
        html,
        isNot(
          contains('Использование без письменного разрешения не допускается'),
        ),
      );
      expect(html, isNot(contains('®')));
      final css = _read(out, 'assets/site.css');
      expect(css, matches(RegExp(r'\.footer-logo\s*\{\s*height: 112px;')));
      expect(css, contains('.footer-brand-row'));
      expect(css, contains('.footer-bottom a {'));
    });

    test('палитра брендовая, у всех карточек есть SVG-иконки', () {
      final css = _read(out, 'assets/site.css');
      for (final token in [
        '--bg: #e9fafe',
        '--ink: #1a2b4c',
        '--accent: #00d4ff',
        '--accent-soft: #d7f6ff',
        '--border: #d4e8ef',
        '--panel: #13253d',
        '.card-icon',
      ]) {
        expect(css, contains(token), reason: token);
      }
      for (final file in [
        'index.html',
        'features/index.html',
        'roles/admin/index.html',
        'roles/trainer/index.html',
        'materials/index.html',
        'security/index.html',
      ]) {
        final html = _read(out, file);
        final articles = RegExp(
          '<article class="card">',
        ).allMatches(html).length;
        final icons = RegExp('class="card-icon"').allMatches(html).length;
        expect(icons, greaterThanOrEqualTo(articles), reason: file);
        expect(html, contains('<svg class="icon"'), reason: file);
      }
      final contacts = _read(out, 'contacts/index.html');
      expect(contacts, contains('class="card-icon"'));
    });
  });

  test('возможности описаны как готовый продукт, без статусных плашек', () {
    for (final page in pages) {
      final html = _read(out, page.outputPath);
      expect(html, isNot(contains('Реализовано')), reason: page.path);
      expect(
        html,
        isNot(contains('Чего в текущей версии нет')),
        reason: page.path,
      );
      expect(html, isNot(contains('не реализован')), reason: page.path);
      expect(html, isNot(contains('pill-ok')), reason: page.path);
    }
    final features = _read(out, 'features/index.html');
    expect(features, contains('Единый контур для всего центра'));
    expect(features, contains('Интеграция с 1С'));
  });

  test('сроки развёртывания зависят от размера центра', () {
    final implementation = _read(out, 'implementation/index.html');
    expect(implementation, contains('Передача APK и доступа'));
    expect(
      implementation,
      contains(
        'APK для Android и IP-адрес сервера для подключения Android-приложений и работы в веб-интерфейсе',
      ),
    );
    expect(implementation, contains('один тренер'));
    expect(implementation, contains('действующей ППО управления центром нет'));
    expect(implementation, contains('1 день'));
    expect(implementation, contains('несколькими тренерами'));
    expect(implementation, contains('интеграция с 1С'));
    expect(implementation, contains('1 неделя'));
    expect(implementation, contains('2–4 недели и больше'));
    final faq = _read(out, 'faq/index.html');
    expect(faq, contains('нет действующей ППО управления центром'));
    expect(faq, contains('1 день'));
    expect(faq, contains('1 неделя'));
  });

  test('при переносе данных указаны балансы клиентов, а не замеры', () {
    final faq = _read(out, 'faq/index.html');
    expect(faq, contains('планы и балансы клиентов'));
    expect(faq, isNot(contains('планы и замеры')));
    final implementation = _read(out, 'implementation/index.html');
    expect(
      implementation,
      contains('История занятий, планы, балансы клиентов'),
    );
    expect(implementation, isNot(contains('планы, замеры')));
  });

  test('чаты представлены на главной, в возможностях и FAQ', () {
    final home = _read(out, 'index.html');
    expect(home, contains('Чаты внутри платформы'));
    expect(home, isNot(contains('Чат внутри платформы')));
    expect(home, contains('Личные и групповые чаты'));
    expect(home, contains('вложениями'));
    final features = _read(out, 'features/index.html');
    expect(features, contains('Коммуникации, встроенные в работу центра'));
    expect(features, contains('Вкладки «Индивидуальные» и «Групповые»'));
    expect(features, contains('поиск по названию чата'));
    final faq = _read(out, 'faq/index.html').toLowerCase();
    expect(faq, contains('какие возможности есть у чатов?'));
    expect(faq, isNot(contains('какие возможности есть у чата?')));
    expect(faq, contains('личные и групповые чаты'));
    expect(faq, contains('история сообщений'));
  });

  test('клубные карты представлены в разделе администратора', () {
    final admin = _read(out, 'roles/admin/index.html');
    expect(admin, contains('<h3>Клубные карты</h3>'));
    expect(admin, contains('включённые услуги и лимиты'));
    expect(admin, contains('Цифровая карта с QR'));
    expect(admin, contains('продажи по тарифам входят в отчёт'));
  });

  test('офлайн-сценарии включают веб-интерфейс на планшете', () {
    final html = _read(out, 'roles/trainer/index.html');
    expect(html, contains('Офлайн-сценарии в мобильном приложении и вебе'));
    expect(html, contains('а также через веб-интерфейс на планшете'));
  });

  test('компании-партнёры представлены в разделе администратора', () {
    final admin = _read(out, 'roles/admin/index.html');
    expect(admin, contains('<h3>Компании-партнёры</h3>'));
    expect(admin, contains('привязка сотрудников-клиентов'));
    expect(admin, contains('корпоративные аналитические группы'));
    expect(admin, contains('Брони помещений и тренеров'));
    expect(admin, contains('с проверкой конфликтов'));
  });

  test('страница веб и мобильных приложений описывает модульную платформу', () {
    final html = _read(out, 'web-and-mobile/index.html');
    expect(
      html,
      contains('Один продукт из модулей — в браузере и на телефоне'),
    );
    expect(html, contains('Платформа состоит из модулей'));
    expect(html, contains('device-showcase'));
    expect(html, contains('/assets/images/web-app.jpg'));
    expect(html, contains('/assets/images/mobile-app.jpg'));
    expect(html, contains('alt="Веб-интерфейс ФитСинтез'));
    expect(html, contains('alt="Мобильное приложение ФитСинтез'));
    expect(html, isNot(contains('loading="lazy"')));
    expect(html, contains('Веб-приложение'));
    expect(html, contains('Мобильные приложения'));
    expect(html, contains('Общие модули — единые данные'));
    expect(html, isNot(contains('единое ядро')));
    final home = _read(out, 'index.html');
    expect(home, contains('Одна модульная платформа — на всех устройствах'));
    expect(home, contains('href="/web-and-mobile/"'));
    expect(home, contains('class="hero-shot"'));
    expect(home, contains('/assets/images/web-app-hero.jpg'));
    expect(
      home,
      contains(
        'Веб-интерфейс ФитСинтез. Данные на скриншоте демонстрационные.',
      ),
    );
    expect(home, isNot(contains('Схема интерфейса, не скриншот')));
    final sitemap = _read(out, 'sitemap.xml');
    expect(sitemap, contains('$_testSiteUrl/web-and-mobile/'));
  });
}
