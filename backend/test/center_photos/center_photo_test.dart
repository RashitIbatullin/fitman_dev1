import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/center_photos/controllers/center_photo_controller.dart';
import 'package:fitman_backend/modules/center_photos/services/center_photo_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late CenterPhotoController controller;

  setUp(() {
    controller = CenterPhotoController(_FakeService());
  });

  test('публичный список фотографий отдаётся без авторизации', () async {
    final response = await controller.getPublic(
      Request('GET', Uri.parse('http://localhost/api/public/center-photos')),
    );

    expect(response.statusCode, 200);
    final body = jsonDecode(await response.readAsString()) as List;
    expect(body, hasLength(1));
    expect(body.first['url'], '/uploads/center_photos/photo.jpg');
    expect(body.first['caption'], 'Зал');
  });

  test('загрузка фотографии доступна только администратору', () async {
    await expectLater(
      controller.upload(
        Request('POST', Uri.parse('http://localhost/api/admin/center-photos')),
      ),
      throwsA(isA<UnauthorizedException>()),
    );
    await expectLater(
      controller.upload(
        Request(
          'POST',
          Uri.parse('http://localhost/api/admin/center-photos'),
          context: {'user': _user('client')},
        ),
      ),
      throwsA(isA<ForbiddenException>()),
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

class _FakeService implements CenterPhotoService {
  @override
  Future<List<CenterPhoto>> getPublic() async {
    return const [
      CenterPhoto(
        id: 'photo-1',
        url: '/uploads/center_photos/photo.jpg',
        caption: 'Зал',
      ),
    ];
  }

  @override
  Future<CenterPhoto> upload({
    required List<int> fileBytes,
    required String fileName,
    required String actorId,
    String caption = '',
  }) async {
    return CenterPhoto(
      id: 'photo-2',
      url: '/uploads/center_photos/new.jpg',
      caption: caption,
    );
  }

  @override
  Future<void> delete(String id) async {}
}
