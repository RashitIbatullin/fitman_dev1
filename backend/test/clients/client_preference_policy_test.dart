import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_backend/security/resource_catalog.dart';
import 'package:fitman_backend/security/resource_route_policy.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

({String resource, ResourceAction action})? _resolve(
  String method,
  String path,
) {
  return resolveRequest(Request(method, Uri.parse('http://localhost$path')));
}

void main() {
  group('Предпочтения клиента по времени: маршруты и права', () {
    test('просмотр и изменение идут через сущность «Клиенты»', () {
      expect(
        _resolve('GET', '/api/clients/42/preferences')?.resource,
        'clients',
      );
      expect(
        _resolve('GET', '/api/clients/42/preferences')?.action,
        ResourceAction.view,
      );
      expect(
        _resolve('PUT', '/api/clients/42/preferences')?.resource,
        'clients',
      );
      expect(
        _resolve('PUT', '/api/clients/42/preferences')?.action,
        ResourceAction.edit,
      );
    });

    test('чужие предпочтения не перехватываются маршрутом услуг', () {
      expect(
        _resolve('GET', '/api/clients/42/services')?.resource,
        'service_purchases',
      );
    });

    test('изменять предпочтения могут только администратор и менеджер', () {
      expect(AccessPolicy.allowsRoles(['admin'], 'clients.edit'), isTrue);
      expect(AccessPolicy.allowsRoles(['manager'], 'clients.edit'), isTrue);
      expect(AccessPolicy.allowsRoles(['trainer'], 'clients.edit'), isFalse);
      expect(AccessPolicy.allowsRoles(['instructor'], 'clients.edit'), isFalse);
      expect(AccessPolicy.allowsRoles(['client'], 'clients.edit'), isFalse);
    });

    test('просматривать предпочтения клиента тренеру и инструктору можно', () {
      expect(AccessPolicy.allowsRoles(['admin'], 'clients.view'), isTrue);
      expect(AccessPolicy.allowsRoles(['manager'], 'clients.view'), isTrue);
      expect(AccessPolicy.allowsRoles(['trainer'], 'clients.view'), isTrue);
      expect(AccessPolicy.allowsRoles(['instructor'], 'clients.view'), isTrue);
      // Клиент не получает доступ к карточке другого клиента; свои
      // предпочтения он читает отдельным self-service маршрутом.
      expect(AccessPolicy.allowsRoles(['client'], 'clients.view'), isFalse);
    });
  });
}
