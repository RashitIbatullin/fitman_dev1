import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/integrations/controllers/integration_1c_controller.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_backend/security/resource_catalog.dart';
import 'package:fitman_backend/security/resource_route_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

User _user(List<String> roles) {
  return User(
    id: 'user-1',
    passwordHash: '',
    firstName: 'Тест',
    lastName: 'Тестов',
    roles: roles
        .map((name) => Role(id: name, name: name, title: name))
        .toList(),
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
  );
}

class _FakeService implements Integration1CService {
  @override
  Future<List<Integration1CSettings>> listSettings() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Права интеграции с 1С', () {
    test('ресурс есть в реестре, по умолчанию только у администратора', () {
      final resource = ResourceCatalog.byCode['integration_1c'];
      expect(resource, isNotNull);
      expect(resource!.group, 'Система');
      expect(resource.permissions, hasLength(4));

      final admin = _user(['admin']);
      final manager = _user(['manager']);
      final trainer = _user(['trainer']);
      final instructor = _user(['instructor']);
      final client = _user(['client']);
      final executor = _user(['executor']);
      for (final action in ResourceAction.values) {
        final permission = 'integration_1c.${action.name}';
        expect(AccessPolicy.allows(admin, permission), isTrue);
        expect(AccessPolicy.allows(manager, permission), isFalse);
        expect(AccessPolicy.allows(trainer, permission), isFalse);
        expect(AccessPolicy.allows(instructor, permission), isFalse);
        expect(AccessPolicy.allows(client, permission), isFalse);
        expect(AccessPolicy.allows(executor, permission), isFalse);
      }
    });

    test('маршруты интеграции разрешаются в resource integration_1c', () {
      final cases = <(String, String, ResourceAction)>[
        ('GET', '/api/integrations/1c/settings', ResourceAction.view),
        ('PUT', '/api/integrations/1c/settings', ResourceAction.edit),
        (
          'POST',
          '/api/integrations/1c/test-connection',
          ResourceAction.edit,
        ),
        ('POST', '/api/integrations/1c/sync', ResourceAction.edit),
        ('GET', '/api/integrations/1c/status', ResourceAction.view),
        ('GET', '/api/integrations/1c/queue', ResourceAction.view),
        (
          'POST',
          '/api/integrations/1c/queue/00000000-0000-0000-0000-000000000001/retry',
          ResourceAction.edit,
        ),
        (
          'POST',
          '/api/integrations/1c/queue/00000000-0000-0000-0000-000000000001/cancel',
          ResourceAction.edit,
        ),
        ('GET', '/api/integrations/1c/logs', ResourceAction.view),
        ('GET', '/api/integrations/1c/logs/export', ResourceAction.view),
        ('PUT', '/api/integrations/1c/mappings', ResourceAction.edit),
      ];
      for (final (method, path, action) in cases) {
        final resolved = resolveRequest(
          Request(method, Uri.parse('http://localhost$path')),
        );
        expect(resolved?.resource, 'integration_1c', reason: '$method $path');
        expect(resolved?.action, action, reason: '$method $path');
      }
    });

    test('контроллер не пускает менеджера даже при прямом вызове', () async {
      final controller = Integration1CController(_FakeService());
      final request = Request(
        'GET',
        Uri.parse('http://localhost/api/integrations/1c/settings'),
      ).change(context: {'user': _user(['manager'])});
      expect(
        () => controller.listSettings(request),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('администратор получает настройки без секретов', () async {
      final controller = Integration1CController(_FakeService());
      final request = Request(
        'GET',
        Uri.parse('http://localhost/api/integrations/1c/settings'),
      ).change(context: {'user': _user(['admin'])});
      final response = await controller.listSettings(request);
      expect(response.statusCode, 200);
      final body = jsonDecode(await response.readAsString()) as Map;
      expect(body['items'], isEmpty);
      expect(body['activeProfileId'], isNull);
    });
  });
}
