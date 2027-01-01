import 'dart:convert';

/// Ошибка шаблона: неизвестная переменная, незакрытая подстановка или
/// превышение лимита канала. Текст пригоден для журнала и ответа API.
class NotificationTemplateException implements Exception {
  const NotificationTemplateException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Подстановка `{{variable}}` с проверкой шаблона и экранированием.
///
/// Движок намеренно небольшой: условия и циклы не поддерживаются, чтобы
/// администратор не мог исполнить код через шаблон. Для HTML выполняется
/// экранирование, для SMS/Push переводы строк схлопываются, а управляющие
/// символы удаляются.
abstract final class NotificationTemplateRenderer {
  static final RegExp _variable = RegExp(r'\{\{\s*([a-zA-Z0-9_]+)\s*\}\}');
  static final RegExp _anyBraces = RegExp(r'\{\{|\}\}');

  static const int smsMaxLength = 480;
  static const int pushTitleMaxLength = 120;
  static const int pushBodyMaxLength = 1000;
  static const int emailSubjectMaxLength = 255;

  /// Проверяет шаблон и возвращает имена переменных.
  static Set<String> validate(String template) {
    final names = <String>{};
    var cursor = 0;
    for (final match in _variable.allMatches(template)) {
      final gap = template.substring(cursor, match.start);
      if (_anyBraces.hasMatch(gap)) {
        throw const NotificationTemplateException(
          'Незакрытая или лишняя фигурная скобка в шаблоне',
        );
      }
      names.add(match.group(1)!);
      cursor = match.end;
    }
    final tail = template.substring(cursor);
    if (_anyBraces.hasMatch(tail)) {
      throw const NotificationTemplateException(
        'Незакрытая или лишняя фигурная скобка в шаблоне',
      );
    }
    return names;
  }

  /// Рендерит шаблон. Неизвестные переменные — ошибка, а не пустая строка:
  /// так администратор замечает опечатку до отправки.
  static String render(
    String template,
    Map<String, Object?> variables, {
    required NotificationRenderFormat format,
  }) {
    final names = validate(template);
    for (final name in names) {
      if (!variables.containsKey(name)) {
        throw NotificationTemplateException('Неизвестная переменная: $name');
      }
    }
    final rendered = template.replaceAllMapped(_variable, (match) {
      final value = variables[match.group(1)!];
      if (value == null) return '';
      final text = value.toString();
      return switch (format) {
        NotificationRenderFormat.html => const HtmlEscape().convert(text),
        NotificationRenderFormat.emailSubject => _sanitizeLine(text),
        NotificationRenderFormat.plain ||
        NotificationRenderFormat.sms ||
        NotificationRenderFormat.pushTitle ||
        NotificationRenderFormat.pushBody => _sanitizeLine(text),
      };
    });
    final limited = _applyChannelLimit(rendered, format);
    return switch (format) {
      NotificationRenderFormat.html ||
      NotificationRenderFormat.plain => limited,
      NotificationRenderFormat.emailSubject ||
      NotificationRenderFormat.sms ||
      NotificationRenderFormat.pushTitle ||
      NotificationRenderFormat.pushBody => _sanitizeLine(limited),
    };
  }

  static String _sanitizeLine(String value) {
    return value
        .replaceAll(RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F]'), '')
        .replaceAll(RegExp(r'\r?\n'), ' ')
        .trim();
  }

  static String _applyChannelLimit(
    String value,
    NotificationRenderFormat format,
  ) {
    return switch (format) {
      NotificationRenderFormat.sms => _truncate(value, smsMaxLength),
      NotificationRenderFormat.pushTitle => _truncate(
        value,
        pushTitleMaxLength,
      ),
      NotificationRenderFormat.pushBody => _truncate(value, pushBodyMaxLength),
      NotificationRenderFormat.emailSubject => _truncate(
        value,
        emailSubjectMaxLength,
      ),
      NotificationRenderFormat.html || NotificationRenderFormat.plain => value,
    };
  }

  static String _truncate(String value, int max) {
    if (value.length <= max) return value;
    return '${value.substring(0, max - 1)}…';
  }

  /// Число SMS-сегментов в UTF-16: GSM-7 считается приближённо, но для
  /// русского текста и эмодзи используется UCS-2 (70 / 67 символов).
  static int smsSegments(String text) {
    if (text.isEmpty) return 0;
    final gsm = RegExp(
      r'^[\x20-\x7E\n\r\t@£$¥èéùìòÇØøÅåΔ_ΦΓΛΩΠΨΣΘΞÆæßÉ!"#¤%&()*+,./:;<=>?ÄÖÑÜ§¿äöñüà]*$',
    );
    if (gsm.hasMatch(text)) {
      return text.length <= 160 ? 1 : (text.length / 153).ceil();
    }
    return text.length <= 70 ? 1 : (text.length / 67).ceil();
  }

  /// Безопасно сериализует данные для журнала payload без лишних ПДн.
  static String shortPreview(Object? value) {
    final text = value?.toString() ?? '';
    return text.length <= 200 ? text : '${text.substring(0, 199)}…';
  }
}

enum NotificationRenderFormat {
  plain,
  html,
  emailSubject,
  sms,
  pushTitle,
  pushBody,
}
