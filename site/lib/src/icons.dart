/// Фирменные линейные SVG-иконки сайта.
///
/// Рисуются инлайном, поэтому не требуют отдельных запросов и шрифта иконок.
/// Стиль согласован с интерфейсом ФитСинтез: тонкая линия, скруглённые углы.
const Map<String, String> _iconBodies = {
  'card':
      '<rect x="2" y="5" width="20" height="14" rx="3"/>'
      '<path d="M2 10h20M6 15h4"/>',
  'building':
      '<path d="M4 21V5a2 2 0 0 1 2-2h8a2 2 0 0 1 2 2v16"/>'
      '<path d="M16 9h2a2 2 0 0 1 2 2v10M2 21h20"/>'
      '<path d="M8 7h4M8 11h4M8 15h4"/>',
  'browser':
      '<rect x="3" y="4" width="18" height="16" rx="3"/>'
      '<path d="M3 9h18M7 6.5h.01M10 6.5h.01M13 6.5h.01"/>',
  'phone':
      '<rect x="7" y="2" width="10" height="20" rx="3"/>'
      '<path d="M11 18h2"/>',
  'sync':
      '<path d="M20 7h-7a4 4 0 0 0-4 4"/><path d="m17 4 3 3-3 3"/>'
      '<path d="M4 17h7a4 4 0 0 0 4-4"/><path d="m7 20-3-3 3-3"/>',
  'calendar':
      '<rect x="3" y="5" width="18" height="16" rx="3"/>'
      '<path d="M8 3v4M16 3v4M3 10h18"/>',
  'dumbbell': '<path d="M6.5 7v10M17.5 7v10M3 9v6M21 9v6M6.5 12h11"/>',
  'users':
      '<path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/>'
      '<circle cx="9" cy="7" r="4"/>'
      '<path d="M22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75"/>',
  'chart': '<path d="M3 3v18h18"/><path d="M7 16l4-5 3 3 5-7"/>',
  'flame':
      '<path d="M12 22c4 0 7-3 7-7 0-3-2-5-4-7 0 3-2 4-3 5 '
      '0-2-1-4-3-6 0 4-4 6-4 10 0 3 2 5 7 5Z"/>',
  'chat':
      '<path d="M21 15a4 4 0 0 1-4 4H8l-5 3V7a4 4 0 0 1 4-4h10a4 4 0 0 1 4 4Z"/>',
  'bell':
      '<path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9"/>'
      '<path d="M10 21h4"/>',
  'shield':
      '<path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10Z"/>'
      '<path d="M9 12l2 2 4-4"/>',
  'offline':
      '<path d="M2 2l20 20"/>'
      '<path d="M8.5 16.5a5 5 0 0 1 7 0M5 13a10 10 0 0 1 14 0"/>'
      '<path d="M1.5 9.5a15 15 0 0 1 21 0M12 20h.01"/>',
  'plug':
      '<path d="M9 2v6M15 2v6M7 8h10v3a5 5 0 0 1-10 0Z"/>'
      '<path d="M12 16v6"/>',
  'rocket':
      '<path d="M4.5 16.5c-1.5 1.5-2 5-2 5s3.5-.5 5-2c.9-.9.9-2.4 0-3.3'
      'a2.3 2.3 0 0 0-3 0Z"/>'
      '<path d="M12 15l-3-3c1-4 4-8 9-9 1 5-2 8-6 9Z"/>'
      '<path d="M9 12H5l-2 3 4 1M12 15v4l3 2 1-4"/>',
  'wallet':
      '<path d="M3 7a2 2 0 0 1 2-2h14v4"/>'
      '<path d="M3 7v10a2 2 0 0 0 2 2h16V9H5a2 2 0 0 1-2-2Z"/>'
      '<circle cx="16" cy="14" r="1"/>',
  'clock': '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3 2"/>',
  'layers':
      '<path d="M12 2 2 7l10 5 10-5Z"/>'
      '<path d="m2 12 10 5 10-5M2 17l10 5 10-5"/>',
  'book':
      '<path d="M4 5a3 3 0 0 1 3-3h13v17H7a3 3 0 0 0-3 3Z"/>'
      '<path d="M4 19a3 3 0 0 1 3-3h13"/>',
  'alert': '<path d="M12 3 2 21h20Z"/><path d="M12 9v5M12 17h.01"/>',
  'mail':
      '<rect x="3" y="5" width="18" height="14" rx="3"/>'
      '<path d="m3 7 9 6 9-6"/>',
  'spark':
      '<path d="m12 3 2.5 6.5L21 12l-6.5 2.5L12 21l-2.5-6.5L3 12l6.5-2.5Z"/>',
};

/// SVG-иконка по имени. Неизвестное имя заменяется на фирменную искру.
String siteIcon(String name, {String className = 'icon'}) {
  final body = _iconBodies[name] ?? _iconBodies['spark']!;
  return '<svg class="$className" viewBox="0 0 24 24" fill="none" '
      'stroke="currentColor" stroke-width="1.8" stroke-linecap="round" '
      'stroke-linejoin="round" aria-hidden="true" focusable="false">'
      '$body</svg>';
}

/// Подбирает иконку по смыслу текста карточки.
String _iconNameForCard(String content) {
  final text = content.toLowerCase();
  const rules = <(String, List<String>)>[
    ('card', ['клубн']),
    ('building', ['компан', 'партнёр', 'партнер']),
    ('browser', ['веб-приложен', 'веб-интерфейс', 'браузер']),
    ('phone', ['мобильн', 'смартфон', 'android', 'ios']),
    ('sync', ['синхрониз', 'единые данные']),
    ('calendar', ['расписан', 'занят']),
    ('offline', ['офлайн', 'без сети', 'плохая связь']),
    ('chat', ['чат', 'коммуникац', 'сообщен', 'переписк']),
    ('bell', ['уведомлен', 'напомина', 'email/sms/push']),
    ('shield', ['прав', 'аудит', 'безопас', 'роли и']),
    ('plug', ['интеграц', '1с', 'xlsx', 'обмен с']),
    ('chart', ['отчёт', 'отчет', 'аналит', 'прогресс', 'загрузк']),
    ('flame', ['калори', 'дневник веса', 'замер']),
    ('layers', ['данные в разных', 'таблиц', 'файл']),
    ('dumbbell', ['тренировоч', 'план', 'упражнен']),
    ('users', ['клиент', 'посещаем']),
    ('wallet', ['стоимост', 'расчёт', 'оценк', 'тариф']),
    ('book', ['обучен', 'материал', 'сценар']),
    ('rocket', ['внедрен', 'пилот', 'запуск', 'старт']),
    ('clock', ['срок', 'время', 'этап']),
    ('alert', ['ошибк', 'конфликт', 'ограничен']),
  ];
  for (final (name, keywords) in rules) {
    for (final keyword in keywords) {
      if (text.contains(keyword)) return name;
    }
  }
  return 'spark';
}

/// Добавляет иконку в начало каждой карточки `<article class="card">`.
///
/// Делается на этапе сборки, чтобы разметка страниц оставалась простой,
/// а иконки были единообразными на всём сайте.
String decorateCards(String body) {
  final pattern = RegExp(r'<article class="card">');
  return body.replaceAllMapped(pattern, (match) {
    final start = match.end;
    final end = body.indexOf('</article>', start);
    final content = end == -1 ? '' : body.substring(start, end);
    final icon = siteIcon(_iconNameForCard(content), className: 'icon');
    return '<article class="card"><span class="card-icon" aria-hidden="true">$icon</span>';
  });
}
