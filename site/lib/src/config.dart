/// Конфигурация сборки сайта.
///
/// Сайт статический: контакты, домен и идентификатор аналитики
/// задаются при сборке и не требуют CMS.
class SiteConfig {
  const SiteConfig({
    this.siteUrl = 'http://localhost:8080',
    this.salesEmail = 'fitsintez@mail.ru',
    this.salesPhone = '',
    this.analyticsId = '',
  });

  /// Публичный адрес сайта без завершающего слэша.
  final String siteUrl;

  final String salesEmail;
  final String salesPhone;

  /// Идентификатор Яндекс.Метрики. Пустая строка — аналитика не подключается.
  final String analyticsId;

  String get normalizedSiteUrl => siteUrl.endsWith('/')
      ? siteUrl.substring(0, siteUrl.length - 1)
      : siteUrl;

  String canonical(String path) => '$normalizedSiteUrl$path';
}
