/// Описание страницы сайта для рендера и карты сайта.
class SitePage {
  const SitePage({
    required this.path,
    required this.title,
    required this.description,
    required this.body,
    this.jsonLd,
    this.inSitemap = true,
    this.noindex = false,
    this.priority = '0.5',
    this.changefreq = 'monthly',
  });

  /// Человекопонятный путь со слэшами: `/features/`.
  final String path;
  final String title;
  final String description;

  /// Основное содержимое внутри `<main>`.
  final String body;
  final String? jsonLd;
  final bool inSitemap;
  final bool noindex;
  final String priority;
  final String changefreq;

  /// Файл относительно корня сборки.
  String get outputPath {
    if (path == '/') return 'index.html';
    final trimmed = path.endsWith('/')
        ? path.substring(0, path.length - 1)
        : path;
    return '${trimmed.substring(1)}/index.html';
  }
}
