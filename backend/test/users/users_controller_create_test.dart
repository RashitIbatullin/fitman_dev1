import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/users/controllers/users_controller.dart';
import 'package:fitman_backend/modules/users/services/user_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

User _user(List<String> roles) {
  return User(
    id: 'actor-1',
    passwordHash: '',
    firstName: 'Актор',
    lastName: 'Тестов',
    roles: roles
        .map((name) => Role(id: name, name: name, title: name))
        .toList(),
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
  );
}

Request _createRequest(User actor, List<String> roles) {
  return Request(
    'POST',
    Uri.parse('http://localhost/api/users'),
    headers: {'content-type': 'application/json'},
    body: jsonEncode({
      'password': 'Password123!',
      'firstName': 'Новый',
      'lastName': 'Пользователь',
      'roles': roles,
      'phone': '+79000009999',
    }),
    context: {'user': actor},
  );
}

void main() {
  group('UsersController.createUser: роли', () {
    test('менеджер не может создать администратора', () async {
      final controller = UsersController(userService: _FakeUserService());

      await expectLater(
        controller.createUser(_createRequest(_user(['manager']), ['admin'])),
        throwsA(
          isA<ForbiddenException>().having(
            (error) => error.message,
            'message',
            contains('администратора'),
          ),
        ),
      );
    });

    test('тренер не может создавать пользователей', () async {
      final controller = UsersController(userService: _FakeUserService());

      await expectLater(
        controller.createUser(_createRequest(_user(['trainer']), ['client'])),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('менеджер может создать клиента и тренера', () async {
      final controller = UsersController(userService: _FakeUserService());

      for (final role in ['client', 'trainer', 'manager', 'executor']) {
        final response = await controller.createUser(
          _createRequest(_user(['manager']), [role]),
        );
        expect(response.statusCode, 201);
      }
    });

    test('администратор может создать администратора', () async {
      final controller = UsersController(userService: _FakeUserService());

      final response = await controller.createUser(
        _createRequest(_user(['admin']), ['admin']),
      );
      expect(response.statusCode, 201);
    });
  });
}

class _FakeUserService implements UserService {
  @override
  Future<User> createUser(
    CreateUserInput input, {
    required AuditContext audit,
  }) async {
    final now = DateTime.utc(2026);
    return User(
      id: 'created-1',
      email: input.email,
      passwordHash: '',
      firstName: input.firstName,
      lastName: input.lastName,
      roles: input.roles
          .map((name) => Role(id: name, name: name, title: name))
          .toList(),
      phone: input.phone,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
