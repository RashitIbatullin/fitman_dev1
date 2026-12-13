import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/news/controllers/news_controller.dart';
import 'package:fitman_backend/modules/news/repositories/news_repository.dart';
import 'package:fitman_backend/modules/news/services/news_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late _FakeNewsRepository repository;
  late NewsController controller;

  setUp(() {
    repository = _FakeNewsRepository();
    controller = NewsController(NewsService(repository));
  });

  test('публичный список отдаёт только опубликованные новости', () async {
    final response = await controller.getPublic(
      Request('GET', Uri.parse('http://localhost/api/public/news')),
    );

    expect(response.statusCode, 200);
    final body = jsonDecode(await response.readAsString()) as List;
    expect(body, hasLength(1));
    expect(body.first['title'], 'Опубликованная');
  });

  test('не-администратор не получает админский список', () async {
    final request = Request(
      'GET',
      Uri.parse('http://localhost/api/admin/news'),
      context: {'user': _user('client')},
    );

    await expectLater(
      controller.getAll(request),
      throwsA(isA<ForbiddenException>()),
    );
  });

  test('администратор создаёт и публикует новость', () async {
    final response = await controller.create(
      Request(
        'POST',
        Uri.parse('http://localhost/api/admin/news'),
        body: jsonEncode({
          'title': 'Новая новость',
          'body': 'Текст новости',
          'is_published': true,
        }),
        context: {'user': _user('admin')},
      ),
    );

    expect(response.statusCode, 201);
    final created = jsonDecode(await response.readAsString());
    expect(created['is_published'], isTrue);
    expect(created['published_at'], isNotNull);

    final public = await controller.getPublic(
      Request('GET', Uri.parse('http://localhost/api/public/news')),
    );
    final list = jsonDecode(await public.readAsString()) as List;
    expect(list.map((item) => item['title']), contains('Новая новость'));
  });

  test('пустой заголовок отклоняется', () async {
    await expectLater(
      controller.create(
        Request(
          'POST',
          Uri.parse('http://localhost/api/admin/news'),
          body: jsonEncode({
            'title': '   ',
            'body': 'Текст',
            'is_published': true,
          }),
          context: {'user': _user('admin')},
        ),
      ),
      throwsA(isA<ValidationException>()),
    );
  });
}

User _user(String role) {
  return User(
    id: '$role-id',
    passwordHash: '',
    firstName: 'Тест',
    lastName: role,
    roles: [Role(id: role, name: role, title: role)],
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
}

class _FakeNewsRepository implements NewsRepository {
  final List<LoginNews> _items = [
    LoginNews(
      id: '1',
      title: 'Опубликованная',
      body: 'Текст',
      isPublished: true,
      publishedAt: DateTime.utc(2026, 12, 13),
    ),
    LoginNews(id: '2', title: 'Черновик', body: 'Текст'),
  ];

  @override
  Future<LoginNews> create(LoginNews news) async {
    final created = news.copyWith(
      id: '${_items.length + 1}',
      publishedAt: news.isPublished ? DateTime.utc(2026, 12, 13) : null,
      createdAt: DateTime.utc(2026, 12, 13),
      updatedAt: DateTime.utc(2026, 12, 13),
    );
    _items.add(created);
    return created;
  }

  @override
  Future<bool> delete(String id) async {
    final before = _items.length;
    _items.removeWhere((item) => item.id == id);
    return _items.length != before;
  }

  @override
  Future<List<LoginNews>> getAll({bool publishedOnly = false}) async {
    return publishedOnly
        ? _items.where((item) => item.isPublished).toList()
        : List.of(_items);
  }

  @override
  Future<LoginNews?> update(String id, LoginNews news) async {
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return null;
    final updated = news.copyWith(
      id: id,
      publishedAt: news.isPublished
          ? (_items[index].publishedAt ?? DateTime.utc(2026, 12, 13))
          : _items[index].publishedAt,
      updatedAt: DateTime.utc(2026, 12, 13),
    );
    _items[index] = updated;
    return updated;
  }
}
