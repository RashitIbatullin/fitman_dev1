import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/news/repositories/news_repository.dart';
import 'package:fitman_common/fitman_common.dart';

class NewsService {
  NewsService(this._repository);

  static const int maxTitleLength = 200;
  static const int maxBodyLength = 20000;

  final NewsRepository _repository;

  Future<List<LoginNews>> getAll({bool publishedOnly = false}) =>
      _repository.getAll(publishedOnly: publishedOnly);

  Future<LoginNews> create({
    required String title,
    required String body,
    required bool isPublished,
  }) {
    final normalized = _validate(title, body, isPublished);
    return _repository.create(normalized);
  }

  Future<LoginNews> update(
    String id, {
    required String title,
    required String body,
    required bool isPublished,
  }) async {
    final normalized = _validate(title, body, isPublished);
    final updated = await _repository.update(id, normalized);
    if (updated == null) {
      throw const NotFoundException('Новость не найдена');
    }
    return updated;
  }

  Future<void> delete(String id) async {
    if (!await _repository.delete(id)) {
      throw const NotFoundException('Новость не найдена');
    }
  }

  LoginNews _validate(String title, String body, bool isPublished) {
    final normalizedTitle = title.trim();
    final normalizedBody = body.trim();
    if (normalizedTitle.isEmpty) {
      throw const ValidationException('Укажите заголовок новости');
    }
    if (normalizedTitle.length > maxTitleLength) {
      throw const ValidationException(
        'Заголовок новости — не более $maxTitleLength символов',
      );
    }
    if (normalizedBody.isEmpty) {
      throw const ValidationException('Введите текст новости');
    }
    if (normalizedBody.length > maxBodyLength) {
      throw const ValidationException('Текст новости слишком длинный');
    }
    return LoginNews(
      title: normalizedTitle,
      body: normalizedBody,
      isPublished: isPublished,
    );
  }
}
