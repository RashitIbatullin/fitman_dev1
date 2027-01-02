import 'config.dart';
import 'escape.dart';
import 'icons.dart';
import 'page.dart';

const _nav = <(String, String)>[
  ('/features/', 'Возможности'),
  ('/roles/admin/', 'Администратору'),
  ('/roles/trainer/', 'Тренеру'),
  ('/implementation/', 'Внедрение'),
  ('/security/', 'Безопасность'),
  ('/pricing/', 'Стоимость'),
  ('/faq/', 'FAQ'),
  ('/materials/', 'Материалы'),
];

/// Полная HTML-страница: метатеги, шапка, контент, подвал.
String renderPage(SiteConfig config, SitePage page) {
  final canonical = escapeHtml(config.canonical(page.path));
  final title = escapeHtml('${page.title} — ФитСинтез');
  final socialTitle = escapeHtml(page.title);
  final description = escapeHtml(page.description);
  final analytics = config.analyticsId.isEmpty
      ? ''
      : '<script>window.FITSINTEZ_ANALYTICS_ID=${_jsString(config.analyticsId)};</script>';
  final jsonLd = page.jsonLd == null
      ? ''
      : '<script type="application/ld+json">${safeJsonLd(page.jsonLd!)}</script>';
  final robots = page.noindex ? '<meta name="robots" content="noindex">' : '';
  final content = decorateCards(page.body);
  return '''
<!doctype html>
<html lang="ru" data-analytics-id="${escapeHtml(config.analyticsId)}">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>$title</title>
  <meta name="description" content="$description">
  <link rel="canonical" href="$canonical">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="ФитСинтез">
  <meta property="og:locale" content="ru_RU">
  <meta property="og:title" content="$socialTitle">
  <meta property="og:description" content="$description">
  <meta property="og:url" content="$canonical">
  <meta name="twitter:card" content="summary">
  <meta name="twitter:title" content="$socialTitle">
  <meta name="twitter:description" content="$description">
  $robots
  <link rel="icon" href="/assets/favicon.svg" type="image/svg+xml">
  <link rel="stylesheet" href="/assets/site.css">
  <script src="/assets/site.js" defer></script>
  $analytics
  $jsonLd
</head>
<body>
  <a class="skip-link" href="#main">К содержанию</a>
  ${_header(page)}
  <main id="main">
    $content
  </main>
  ${_footer(config, page)}
</body>
</html>
''';
}

String _jsString(String value) {
  final escaped = value
      .replaceAll('\\', '\\\\')
      .replaceAll("'", "\\'")
      .replaceAll('<', '\\u003c');
  return "'$escaped'";
}

String _header(SitePage page) {
  final links = StringBuffer();
  for (final (path, label) in _nav) {
    final current = page.path == path ? ' aria-current="page"' : '';
    links.writeln('<a href="$path"$current>$label</a>');
  }
  final contactsCurrent = page.path == '/contacts/'
      ? ' aria-current="page"'
      : '';
  return '''
  <header class="site-header">
    <div class="container header-inner">
      <a class="brand" href="/" aria-label="ФитСинтез — на главную">
        <img class="brand-logo" src="/assets/images/logo-horizontal.svg" alt="ФитСинтез" width="136" height="40">
      </a>
      <button class="nav-toggle" type="button" aria-expanded="false" aria-controls="site-nav" data-nav-toggle>Меню</button>
      <nav class="site-nav" id="site-nav" aria-label="Основная навигация">
        $links
        <a class="button button-small" href="/contacts/"$contactsCurrent>Связаться</a>
      </nav>
    </div>
  </header>
''';
}

String _footer(SiteConfig config, SitePage page) {
  final email = config.salesEmail.trim();
  final phone = config.salesPhone.trim();
  final contacts = StringBuffer();
  if (email.isNotEmpty) {
    contacts.writeln(
      '<li><a href="mailto:${escapeHtml(email)}">${escapeHtml(email)}</a></li>',
    );
  }
  if (phone.isNotEmpty) {
    contacts.writeln(
      '<li><a href="tel:${escapeHtml(phone.replaceAll(RegExp(r'[^0-9+]'), ''))}">${escapeHtml(phone)}</a></li>',
    );
  }
  return '''
  <footer class="site-footer">
    <div class="container footer-brand-row">
      <p class="brand footer-brand"><img class="brand-logo footer-logo" src="/assets/images/logo-horizontal-inverse.svg" alt="ФитСинтез" width="380" height="112"></p>
      <div class="footer-brand-text">
        <p class="footer-legal">Словесное обозначение «ФитСинтез» и фирменный логотип принадлежат правообладателю платформы.</p>
        <p class="muted">Платформа для управления фитнес-центром и тренировочным процессом. Корпоративный продукт.</p>
      </div>
    </div>
    <div class="container footer-grid">
      <div>
        <h2 class="footer-title">Продукт</h2>
        <ul class="footer-links">
          <li><a href="/features/">Возможности</a></li>
          <li><a href="/web-and-mobile/">Веб и мобильные приложения</a></li>
          <li><a href="/why/">Почему альтернатива привычному ППО</a></li>
          <li><a href="/implementation/">Внедрение и миграция</a></li>
          <li><a href="/pricing/">Стоимость</a></li>
        </ul>
      </div>
      <div>
        <h2 class="footer-title">Аудиториям</h2>
        <ul class="footer-links">
          <li><a href="/roles/admin/">Руководителю и администратору</a></li>
          <li><a href="/roles/trainer/">Тренеру и инструктору</a></li>
          <li><a href="/security/">Безопасность и развёртывание</a></li>
          <li><a href="/faq/">Вопросы и ответы</a></li>
        </ul>
      </div>
      <div>
        <h2 class="footer-title">Связь</h2>
        <ul class="footer-links">
          $contacts
          <li><a href="/contacts/">Контакты</a></li>
          <li><a href="/materials/">Материалы</a></li>
        </ul>
      </div>
    </div>
    <div class="container footer-bottom">
      <p>© 2027 ФитСинтез. Все права защищены. Информация на сайте не является публичной офертой.</p>
      <p><a href="/privacy/">Политика обработки персональных данных</a></p>
    </div>
  </footer>
''';
}
