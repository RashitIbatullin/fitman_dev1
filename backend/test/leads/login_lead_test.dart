import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/leads/controllers/login_lead_controller.dart';
import 'package:fitman_backend/modules/leads/repositories/login_lead_repository.dart';
import 'package:fitman_backend/modules/leads/services/login_lead_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

void main() {
  late _FakeLeadRepository repository;
  late LoginLeadController controller;

  setUp(() {
    repository = _FakeLeadRepository();
    controller = LoginLeadController(LoginLeadService(repository));
  });

  test('заявка принимается без авторизации', () async {
    final response = await controller.createPublic(
      Request(
        'POST',
        Uri.parse('http://localhost/api/public/leads'),
        body: jsonEncode({
          'name': 'Иван',
          'phone': '+79990000000',
          'direction': 'Йога',
          'comment': 'Утро',
          'consent': true,
        }),
      ),
    );

    expect(response.statusCode, 201);
    expect(repository.items, hasLength(2));
    expect(repository.items.last.consent, isTrue);
    expect(repository.items.last.direction, 'Йога');
  });

  test('без согласия заявка отклоняется', () async {
    await expectLater(
      controller.createPublic(
        Request(
          'POST',
          Uri.parse('http://localhost/api/public/leads'),
          body: jsonEncode({
            'name': 'Иван',
            'phone': '+79990000000',
            'consent': false,
          }),
        ),
      ),
      throwsA(isA<ValidationException>()),
    );
    expect(repository.items, hasLength(1));
  });

  test('список заявок доступен менеджеру и администратору', () async {
    await expectLater(
      controller.getAll(
        Request(
          'GET',
          Uri.parse('http://localhost/api/admin/leads'),
          context: {'user': _user('client')},
        ),
      ),
      throwsA(isA<ForbiddenException>()),
    );

    final managerResponse = await controller.getAll(
      Request(
        'GET',
        Uri.parse('http://localhost/api/admin/leads'),
        context: {'user': _user('manager')},
      ),
    );
    expect(managerResponse.statusCode, 200);

    final response = await controller.getAll(
      Request(
        'GET',
        Uri.parse('http://localhost/api/admin/leads'),
        context: {'user': _user('admin')},
      ),
    );
    expect(response.statusCode, 200);
    final body = jsonDecode(await response.readAsString()) as List;
    expect(body, hasLength(1));
  });

  test('заявку можно отметить обработанной', () async {
    final response = await controller.setProcessed(
      Request(
        'PUT',
        Uri.parse('http://localhost/api/admin/leads/1/process'),
        body: jsonEncode({'processed': true}),
        context: {'user': _user('admin')},
      ),
      '1',
    );
    expect(response.statusCode, 200);
    expect(repository.items.first.isProcessed, isTrue);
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

class _FakeLeadRepository implements LoginLeadRepository {
  final List<LoginLead> items = [
    LoginLead(
      id: '1',
      name: 'Иван',
      phone: '+79990000000',
      consent: true,
      createdAt: DateTime.utc(2026, 12, 13),
    ),
  ];

  @override
  Future<LoginLead> create(LoginLead lead) async {
    final created = lead.copyWith(
      id: '${items.length + 1}',
      createdAt: DateTime.utc(2026, 12, 13),
    );
    items.add(created);
    return created;
  }

  @override
  Future<List<LoginLead>> getAll() async => List.of(items);

  @override
  Future<LoginLead?> setProcessed(
    String id, {
    required bool processed,
    required String actorId,
  }) async {
    final index = items.indexWhere((item) => item.id == id);
    if (index < 0) return null;
    items[index] = items[index].copyWith(
      status: processed ? 1 : 0,
      processedAt: processed ? DateTime.utc(2026, 12, 13) : null,
    );
    return items[index];
  }
}
