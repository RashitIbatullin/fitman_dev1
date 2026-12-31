import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/data_exchange/controllers/data_exchange_controller.dart';
import 'package:fitman_backend/modules/data_exchange/services/data_exchange_service.dart';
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

class _FakeService implements DataExchangeService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Права импорта и экспорта данных', () {
    test('ресурс есть в реестре, по умолчанию только у администратора', () {
      final resource = ResourceCatalog.byCode['data_exchange'];
      expect(resource, isNotNull);
      expect(resource!.group, 'Система');
      expect(resource.permissions, hasLength(4));
      final admin = _user(['admin']);
      for (final role in ['manager', 'trainer', 'instructor', 'client', 'executor']) {
        final user = _user([role]);
        for (final action in ResourceAction.values) {
          final permission = 'data_exchange.${action.name}';
          expect(AccessPolicy.allows(admin, permission), isTrue);
          expect(AccessPolicy.allows(user, permission), isFalse, reason: role);
        }
      }
    });

    test('маршруты data-exchange разрешаются в отдельный ресурс', () {
      final cases = <(String, String, ResourceAction)>[
        ('GET', '/api/data-exchange/entities', ResourceAction.view),
        ('GET', '/api/data-exchange/export', ResourceAction.view),
        ('POST', '/api/data-exchange/import', ResourceAction.edit),
      ];
      for (final (method, path, action) in cases) {
        final resolved = resolveRequest(
          Request(method, Uri.parse('http://localhost$path')),
        );
        expect(resolved?.resource, 'data_exchange', reason: '$method $path');
        expect(resolved?.action, action, reason: '$method $path');
      }
    });

    test('контроллер не пускает менеджера даже при прямом вызове', () async {
      final controller = DataExchangeController(_FakeService());
      final request = Request(
        'GET',
        Uri.parse('http://localhost/api/data-exchange/entities'),
      ).change(context: {'user': _user(['manager'])});
      expect(
        () => controller.entities(request),
        throwsA(isA<ForbiddenException>()),
      );
    });
  });
}
