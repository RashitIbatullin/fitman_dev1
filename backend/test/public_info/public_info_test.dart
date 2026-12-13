import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/public_info/controllers/public_info_controller.dart';
import 'package:fitman_backend/modules/public_info/repositories/public_info_repository.dart';
import 'package:fitman_backend/modules/public_info/services/public_info_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late _FakeRepository repository;
  late PublicInfoController controller;

  setUp(() {
    repository = _FakeRepository();
    controller = PublicInfoController(PublicInfoService(repository));
  });

  test('загрузка центра отдаётся без авторизации', () async {
    final response = await controller.getCenterLoad(
      Request('GET', Uri.parse('http://localhost/api/public/center-load')),
    );

    expect(response.statusCode, 200);
    final body = jsonDecode(await response.readAsString());
    expect(body['percent'], 22);
    expect(body['as_of'], isNotNull);
  });

  test('расписание не отдаёт клиентов и состав', () async {
    final response = await controller.getSchedule(
      Request('GET', Uri.parse('http://localhost/api/public/schedule')),
    );

    expect(response.statusCode, 200);
    final body = jsonDecode(await response.readAsString());
    expect(body['date'], '2026-12-13');
    expect(body['lessons'], hasLength(1));
    final lesson = body['lessons'][0];
    expect(lesson['title'], 'Утренняя Йога');
    expect(lesson['room_name'], 'Студия йоги');
    expect(lesson['capacity'], 12);
    expect(lesson['participants'], 10);
    expect(lesson.containsKey('client_id'), isFalse);
  });

  test('расписание принимает выбранную дату', () async {
    repository.requestedDate = null;
    final response = await controller.getSchedule(
      Request(
        'GET',
        Uri.parse('http://localhost/api/public/schedule?date=2026-12-20'),
      ),
    );

    expect(response.statusCode, 200);
    final body = jsonDecode(await response.readAsString());
    expect(body['date'], '2026-12-20');
    expect(repository.requestedDate, '2026-12-20');
  });

  test('некорректная дата отклоняется', () async {
    await expectLater(
      controller.getSchedule(
        Request(
          'GET',
          Uri.parse('http://localhost/api/public/schedule?date=20.12.2026'),
        ),
      ),
      throwsA(isA<ValidationException>()),
    );
  });
}

class _FakeRepository implements PublicInfoRepository {
  String? requestedDate;

  @override
  Future<CenterLoad> getCenterLoad() async {
    return CenterLoad(percent: 22, asOf: DateTime.utc(2026, 12, 13, 9));
  }

  @override
  Future<PublicSchedule> getSchedule({String? date}) async {
    requestedDate = date;
    return PublicSchedule(
      date: date ?? '2026-12-13',
      timezone: 'Asia/Yekaterinburg',
      lessons: [
        PublicScheduleLesson(
          id: 'lesson-1',
          title: 'Утренняя Йога',
          groupName: 'Утренняя Йога',
          roomName: 'Студия йоги',
          startAt: DateTime.utc(2026, 12, 13, 14),
          finishAt: DateTime.utc(2026, 12, 13, 15),
          capacity: 12,
          participants: 10,
        ),
      ],
    );
  }

  @override
  Future<List<PublicDirection>> getDirections() async {
    return [
      PublicDirection(
        id: 'group-1',
        name: 'Утренняя Йога',
        description: 'Мягкая практика',
      ),
    ];
  }

  @override
  Future<List<PublicScheduleLesson>> getUpcomingLessons({int limit = 3}) async {
    return [];
  }
}
