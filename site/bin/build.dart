import 'dart:io';

import 'package:args/args.dart';
import 'package:fitsintez_site/fitsintez_site.dart';
import 'package:path/path.dart' as p;

/// Production-сборка статического сайта:
/// `dart run bin/build.dart --site-url https://example.ru --out build`.
Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('out', abbr: 'o', defaultsTo: 'build', help: 'Каталог сборки')
    ..addOption(
      'site-url',
      defaultsTo: Platform.environment['SITE_URL'] ?? 'http://localhost:8080',
      help: 'Публичный URL сайта для canonical и sitemap',
    )
    ..addOption(
      'sales-email',
      defaultsTo: Platform.environment['SALES_EMAIL'] ?? 'fitsintez@mail.ru',
      help: 'Контактный email для связи',
    )
    ..addOption(
      'sales-phone',
      defaultsTo: Platform.environment['SALES_PHONE'] ?? '',
      help: 'Телефон для публикации (необязательно)',
    )
    ..addOption(
      'analytics-id',
      defaultsTo: Platform.environment['ANALYTICS_ID'] ?? '',
      help: 'Идентификатор Яндекс.Метрики (подключается только с согласия)',
    )
    ..addOption(
      'assets',
      defaultsTo: 'web/assets',
      help: 'Каталог исходных CSS/JS/иконок',
    );
  final args = parser.parse(arguments);
  final config = SiteConfig(
    siteUrl: args.option('site-url')!,
    salesEmail: args.option('sales-email')!,
    salesPhone: args.option('sales-phone')!,
    analyticsId: args.option('analytics-id')!,
  );
  final out = Directory(args.option('out')!);
  final builder = SiteBuilder(
    config: config,
    assetsDirectory: Directory(args.option('assets')!),
  );
  final pages = await builder.build(out);
  stdout.writeln(
    'Сайт собран: ${pages.length} страниц + 404.html, '
    '${p.absolute(out.path)}',
  );
  stdout.writeln('Canonical: ${config.normalizedSiteUrl}');
  stdout.writeln('Контакт: ${config.salesEmail}');
  if (config.analyticsId.isEmpty) {
    stdout.writeln(
      'Аналитика не подключена. Для Метрики задайте --analytics-id.',
    );
  }
}
