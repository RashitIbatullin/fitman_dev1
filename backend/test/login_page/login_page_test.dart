import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/login_page/controllers/login_page_controller.dart';
import 'package:fitman_backend/modules/login_page/repositories/login_page_repository.dart';
import 'package:fitman_backend/modules/login_page/services/login_page_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:postgres/postgres.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late _FakeLoginPageRepository repository;
  late LoginPageService service;
  late LoginPageController controller;

  setUp(() {
    repository = _FakeLoginPageRepository();
    service = LoginPageService(repository);
    controller = LoginPageController(service);
  });

  group('Публичный endpoint', () {
    test('отдаёт настройки и слайды без пользователя в контексте', () async {
      final response = await controller.getPublic(
        Request('GET', Uri.parse('http://localhost/api/public/login-page')),
      );

      expect(response.statusCode, 200);
      final body = jsonDecode(await response.readAsString());
      expect(body['settings']['headline'], 'Фитнес-центр');
      expect(body['slides'], hasLength(2));
      expect(body['slides'][0]['url'], contains('/api/public/login-page/'));
      expect(body['slides'][0]['group_description'], 'Описание группы');
      expect(body['slides'][0]['next_lesson_at'], isNotNull);
      expect(body.containsKey('groups'), isFalse);
    });

    test('при выключенной карусели не отдаёт слайды', () async {
      repository.settings = repository.settings.copyWith(isEnabled: false);

      final response = await controller.getPublic(
        Request('GET', Uri.parse('http://localhost/api/public/login-page')),
      );

      final body = jsonDecode(await response.readAsString());
      expect(body['settings']['is_enabled'], isFalse);
      expect(body['slides'], isEmpty);
    });

    test('в авторежиме отдаёт фото группы с ближайшим занятием', () async {
      repository.settings = repository.settings.copyWith(
        carouselMode: LoginPageCarouselMode.auto,
      );

      final response = await controller.getPublic(
        Request('GET', Uri.parse('http://localhost/api/public/login-page')),
      );

      expect(response.statusCode, 200);
      final body = jsonDecode(await response.readAsString());
      expect(body['settings']['carousel_mode'], 'auto');
      expect(body['slides'], hasLength(2));
      expect(
        body['slides'][0]['url'],
        contains('/api/public/login-page/slides/auto:g1:0/photo'),
      );
      expect(body['slides'][0]['group_name'], 'Группа 1');
      expect(body['slides'][1]['group_name'], 'Группа 1');
      expect(body['slides'][0]['next_lesson_at'], isNotNull);
    });
  });

  group('Доступ в админку', () {
    test('не-администратор получает 403', () async {
      final request = Request(
        'GET',
        Uri.parse('http://localhost/api/admin/login-page'),
        context: {'user': _user('client')},
      );

      await expectLater(
        controller.getAdmin(request),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('без пользователя — 401', () async {
      final request = Request(
        'GET',
        Uri.parse('http://localhost/api/admin/login-page'),
      );

      await expectLater(
        controller.getAdmin(request),
        throwsA(isA<UnauthorizedException>()),
      );
    });

    test('администратор сохраняет порядок и получает его обратно', () async {
      final response = await controller.updateAdmin(
        Request(
          'PUT',
          Uri.parse('http://localhost/api/admin/login-page'),
          body: jsonEncode({
            'is_enabled': true,
            'headline': 'Новый заголовок',
            'slides': [
              _slideJson('g1', _photo(1), caption: 'Третий'),
              _slideJson('g1', _photo(0), caption: 'Первый'),
              _slideJson('g2', _photo(2), caption: 'Второй'),
            ],
          }),
          context: {'user': _user('admin')},
        ),
      );

      expect(response.statusCode, 200);
      final body = jsonDecode(await response.readAsString());
      expect(body['settings']['headline'], 'Новый заголовок');
      expect(
        [for (final slide in body['slides']) slide['caption']],
        ['Третий', 'Первый', 'Второй'],
      );
      expect(
        [for (final slide in body['slides']) slide['sort_order']],
        [0, 1, 2],
      );

      final public = await controller.getPublic(
        Request('GET', Uri.parse('http://localhost/api/public/login-page')),
      );
      final publicBody = jsonDecode(await public.readAsString());
      expect(
        [for (final slide in publicBody['slides']) slide['caption']],
        ['Третий', 'Первый', 'Второй'],
      );
    });

    test('администратор сохраняет автоматический режим карусели', () async {
      final response = await controller.updateAdmin(
        Request(
          'PUT',
          Uri.parse('http://localhost/api/admin/login-page'),
          body: jsonEncode({
            'is_enabled': true,
            'carousel_mode': 'auto',
            'headline': 'Новый заголовок',
            'slides': [],
          }),
          context: {'user': _user('admin')},
        ),
      );

      expect(response.statusCode, 200);
      final body = jsonDecode(await response.readAsString());
      expect(body['settings']['carousel_mode'], 'auto');
    });

    test('некорректный режим карусели отклоняется', () async {
      await expectLater(
        controller.updateAdmin(
          Request(
            'PUT',
            Uri.parse('http://localhost/api/admin/login-page'),
            body: jsonEncode({
              'is_enabled': true,
              'carousel_mode': 'random',
              'headline': 'Заголовок',
              'slides': [],
            }),
            context: {'user': _user('admin')},
          ),
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('авторежим не меняет сохранённые ручные слайды', () async {
      final before = [for (final slide in repository.slides) slide.photoUrl];

      final response = await controller.updateAdmin(
        Request(
          'PUT',
          Uri.parse('http://localhost/api/admin/login-page'),
          body: jsonEncode({
            'is_enabled': true,
            'carousel_mode': 'auto',
            'headline': 'Заголовок',
            'slides': [],
          }),
          context: {'user': _user('admin')},
        ),
      );

      expect(response.statusCode, 200);
      expect([for (final slide in repository.slides) slide.photoUrl], before);
    });
  });

  group('Валидация слайдов', () {
    test('больше пяти слайдов отклоняется', () async {
      await expectLater(
        service.save(
          settings: repository.settings,
          slides: [
            for (var index = 0; index < 6; index++)
              LoginPageSlide(groupId: 'g1', photoUrl: _photo(index)),
          ],
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.message,
            'message',
            contains('не более 5'),
          ),
        ),
      );
    });

    test('одинаковое фото нельзя добавить дважды', () async {
      await expectLater(
        service.save(
          settings: repository.settings,
          slides: [
            LoginPageSlide(groupId: 'g1', photoUrl: _photo(0)),
            LoginPageSlide(groupId: 'g1', photoUrl: _photo(0)),
          ],
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.message,
            'message',
            contains('дважды'),
          ),
        ),
      );
    });

    test('фото чужой или архивной группы отклоняется', () async {
      await expectLater(
        service.save(
          settings: repository.settings,
          slides: [LoginPageSlide(groupId: 'archived', photoUrl: _photo(3))],
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('удалённое из галереи фото отклоняется', () async {
      await expectLater(
        service.save(
          settings: repository.settings,
          slides: [
            LoginPageSlide(
              groupId: 'g1',
              photoUrl: '/uploads/group_photos/x.jpg',
            ),
          ],
        ),
        throwsA(
          isA<ValidationException>().having(
            (error) => error.message,
            'message',
            contains('не принадлежит'),
          ),
        ),
      );
    });

    test('подпись длиннее 200 символов отклоняется', () async {
      await expectLater(
        service.save(
          settings: repository.settings,
          slides: [
            LoginPageSlide(
              groupId: 'g1',
              photoUrl: _photo(0),
              caption: 'а' * 201,
            ),
          ],
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });
}

String _photo(int index) => '/uploads/group_photos/foto-$index.jpg';

Map<String, dynamic> _slideJson(
  String groupId,
  String photoUrl, {
  required String caption,
}) {
  return {
    'group_id': groupId,
    'photo_url': photoUrl,
    'caption': caption,
    'is_active': true,
  };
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

class _FakeLoginPageRepository implements LoginPageRepository {
  _FakeLoginPageRepository() {
    settings = const LoginPageSettings();
    groups = [
      LoginPageGroupOption(
        id: 'g1',
        name: 'Группа 1',
        description: 'Описание группы',
        photoUrls: [_photo(0), _photo(1)],
        nextLessonAt: DateTime.utc(2026, 12, 14, 13),
      ),
      LoginPageGroupOption(id: 'g2', name: 'Группа 2', photoUrls: [_photo(2)]),
    ];
    slides = [
      LoginPageSlide(
        id: 'slide-1',
        groupId: 'g1',
        groupName: 'Группа 1',
        photoUrl: _photo(0),
        caption: 'Первая',
        sortOrder: 0,
        groupDescription: 'Описание группы',
        nextLessonAt: DateTime.utc(2026, 12, 14, 13),
      ),
      LoginPageSlide(
        id: 'slide-2',
        groupId: 'g2',
        groupName: 'Группа 2',
        photoUrl: _photo(2),
        caption: 'Вторая',
        sortOrder: 1,
      ),
    ];
  }

  LoginPageSettings settings = const LoginPageSettings();
  List<LoginPageSlide> slides = [];
  List<LoginPageGroupOption> groups = [];

  @override
  Future<LoginPageAdminData> getAdminData() async {
    return LoginPageAdminData(
      settings: settings,
      slides: slides,
      groups: groups,
    );
  }

  @override
  Future<LoginPageSlide?> getActiveSlideById(String id) async {
    for (final slide in slides) {
      if (slide.id == id && slide.isActive) return slide;
    }
    return null;
  }

  @override
  Future<List<LoginPageGroupOption>> getGroups({Session? session}) async {
    return groups;
  }

  @override
  Future<LoginPageGroupOption?> getNearestScheduledGroup({
    Session? session,
  }) async {
    for (final group in groups) {
      if (group.photoUrls.isNotEmpty) return group;
    }
    return null;
  }

  @override
  Future<LoginPageSlide?> getActiveAutoSlide({
    required String groupId,
    required int index,
    Session? session,
  }) async {
    for (final group in groups) {
      if (group.id != groupId) continue;
      if (index < 0 || index >= group.photoUrls.length) return null;
      return LoginPageSlide(
        id: 'auto:$groupId:$index',
        groupId: groupId,
        groupName: group.name,
        groupDescription: group.description,
        photoUrl: group.photoUrls[index],
        sortOrder: index,
        nextLessonAt: group.nextLessonAt,
      );
    }
    return null;
  }

  @override
  Future<LoginPageSettings> getSettings({Session? session}) async {
    return settings;
  }

  @override
  Future<List<LoginPageSlide>> getSlides({
    Session? session,
    bool onlyActive = false,
  }) async {
    final result = onlyActive
        ? slides.where((slide) => slide.isActive).toList()
        : slides;
    result.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return result;
  }

  @override
  Future<LoginPageAdminData> replace(
    LoginPageSettings settings,
    List<LoginPageSlide> slides,
  ) async {
    this.settings = settings;
    this.slides = [
      for (var index = 0; index < slides.length; index++)
        slides[index].copyWith(id: 'slide-${index + 1}', sortOrder: index),
    ];
    return getAdminData();
  }
}
