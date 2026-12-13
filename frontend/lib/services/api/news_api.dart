import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// Публичные новости и CRUD новостей в админке.
class NewsApiService extends BaseApiService {
  NewsApiService({super.client});

  Future<List<LoginNews>> getPublicNews() async {
    final data = await get('/api/public/news');
    return [
      for (final item in (data as List))
        LoginNews.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<List<LoginNews>> getAdminNews() async {
    final data = await get('/api/admin/news');
    return [
      for (final item in (data as List))
        LoginNews.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<LoginNews> createNews({
    required String title,
    required String body,
    required bool isPublished,
  }) async {
    final data = await post(
      '/api/admin/news',
      body: {'title': title, 'body': body, 'is_published': isPublished},
    );
    return LoginNews.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<LoginNews> updateNews({
    required String id,
    required String title,
    required String body,
    required bool isPublished,
  }) async {
    final data = await put(
      '/api/admin/news/$id',
      body: {'title': title, 'body': body, 'is_published': isPublished},
    );
    return LoginNews.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteNews(String id) async {
    await delete('/api/admin/news/$id');
  }
}
