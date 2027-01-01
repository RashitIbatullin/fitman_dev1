import 'dart:io';

import 'package:path/path.dart' as p;

import 'config.dart';
import 'escape.dart';
import 'layout.dart';
import 'page.dart';
import 'pages.dart';

/// Сборщик статического сайта: HTML-страницы, ассеты, sitemap и robots.
class SiteBuilder {
  SiteBuilder({required this.config, required this.assetsDirectory});

  final SiteConfig config;
  final Directory assetsDirectory;

  /// Собирает сайт в [outputDirectory]. Возвращает список страниц.
  Future<List<SitePage>> build(Directory outputDirectory) async {
    if (await outputDirectory.exists()) {
      await outputDirectory.delete(recursive: true);
    }
    await outputDirectory.create(recursive: true);

    final pages = buildPages(config);
    for (final page in pages) {
      final file = File(p.join(outputDirectory.path, page.outputPath));
      await file.parent.create(recursive: true);
      await file.writeAsString(renderPage(config, page), flush: true);
    }

    final notFound = _notFoundPage();
    await File(
      p.join(outputDirectory.path, '404.html'),
    ).writeAsString(renderPage(config, notFound), flush: true);

    await _copyAssets(outputDirectory);
    await File(
      p.join(outputDirectory.path, 'sitemap.xml'),
    ).writeAsString(_sitemap(pages), flush: true);
    await File(
      p.join(outputDirectory.path, 'robots.txt'),
    ).writeAsString(_robots(), flush: true);
    return pages;
  }

  Future<void> _copyAssets(Directory outputDirectory) async {
    if (!await assetsDirectory.exists()) {
      throw StateError('Каталог ассетов не найден: ${assetsDirectory.path}');
    }
    final target = Directory(p.join(outputDirectory.path, 'assets'));
    await target.create(recursive: true);
    await for (final entity in assetsDirectory.list(recursive: true)) {
      if (entity is! File) continue;
      final relative = p.relative(entity.path, from: assetsDirectory.path);
      final destination = File(p.join(target.path, relative));
      await destination.parent.create(recursive: true);
      await entity.copy(destination.path);
    }
  }

  String _sitemap(List<SitePage> pages) {
    final buffer = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">');
    for (final page in pages) {
      if (!page.inSitemap || page.noindex) continue;
      buffer
        ..writeln('  <url>')
        ..writeln('    <loc>${escapeHtml(config.canonical(page.path))}</loc>')
        ..writeln('    <changefreq>${page.changefreq}</changefreq>')
        ..writeln('    <priority>${page.priority}</priority>')
        ..writeln('  </url>');
    }
    buffer.writeln('</urlset>');
    return buffer.toString();
  }

  String _robots() =>
      '''
User-agent: *
Allow: /
Disallow: /api/

Sitemap: ${config.normalizedSiteUrl}/sitemap.xml
''';

  SitePage _notFoundPage() => SitePage(
    path: '/404.html',
    title: 'Страница не найдена',
    description: 'Запрошенная страница не найдена.',
    inSitemap: false,
    noindex: true,
    body: '''
<section class="page-head">
  <div class="container">
    <p class="eyebrow">Ошибка 404</p>
    <h1>Страница не найдена</h1>
    <p class="lead">Возможно, адрес изменился или страница была удалена.</p>
    <div class="actions"><a class="button" href="/">На главную</a><a class="button button-ghost" href="/features/">Возможности</a></div>
  </div>
</section>
''',
  );
}
