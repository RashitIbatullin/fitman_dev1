/// Экранирование текста для HTML-шаблонов.
String escapeHtml(String value) {
  return value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
}

/// Простой список для JSON-LD: экранируем только закрывающий `</script`.
String safeJsonLd(String json) => json.replaceAll('</', '<\\/');
