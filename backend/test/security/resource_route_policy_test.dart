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
  group('ResourceRoutePolicy: сущность и действие', () {
    test('расписание работы центра — отдельный каталог', () {
      expect(
        _resolve('GET', '/api/work-schedules')?.resource,
        'catalog.work_schedule',
      );
      expect(
        _resolve('PUT', '/api/work-schedules')?.action,
        ResourceAction.edit,
      );
      expect(
        _resolve('DELETE', '/api/work-schedules')?.action,
        ResourceAction.archive,
      );
      expect(
        _resolve('GET', '/api/work-schedules/42/conflicts')?.resource,
        'catalog.work_schedule',
      );
      expect(
        _resolve('GET', '/api/work-schedules/42/conflicts')?.action,
        ResourceAction.view,
      );
    });

    test('архивация распознаётся по пути и методу', () {
      expect(
        _resolve('POST', '/api/services/42/archive')?.action,
        ResourceAction.archive,
      );
      expect(
        _resolve('POST', '/api/support-staff/42/unarchive')?.action,
        ResourceAction.archive,
      );
      expect(
        _resolve('DELETE', '/api/users/42')?.action,
        ResourceAction.archive,
      );
    });

    test('вложенный mount сохраняет полный путь для проверки прав', () {
      final mounted = Request(
        'GET',
        Uri.parse('http://localhost/api/training_groups'),
      ).change(path: 'api/training_groups');
      expect(resolveRequest(mounted)?.resource, 'training_groups');
      expect(resolveRequest(mounted)?.action, ResourceAction.view);

      final nested = Request(
        'POST',
        Uri.parse('http://localhost/api/training_groups/42/announcements'),
      ).change(path: 'api/training_groups');
      expect(resolveRequest(nested)?.resource, 'group_announcements');
      expect(resolveRequest(nested)?.action, ResourceAction.create);
    });

    test('объявления группы — отдельная сущность прав', () {
      expect(
        _resolve('GET', '/api/training_groups/42/announcements')?.resource,
        'group_announcements',
      );
      expect(
        _resolve('GET', '/api/training_groups/42/announcements')?.action,
        ResourceAction.view,
      );
      expect(
        _resolve('POST', '/api/training_groups/42/announcements')?.action,
        ResourceAction.create,
      );
      expect(
        _resolve(
          'POST',
          '/api/training_groups/42/announcements/7/hide',
        )?.action,
        ResourceAction.edit,
      );
    });

    test('фото группы — отдельная сущность прав', () {
      expect(
        _resolve('POST', '/api/training_groups/42/photos')?.resource,
        'group_photos',
      );
      expect(
        _resolve('POST', '/api/training_groups/42/photos')?.action,
        ResourceAction.create,
      );
      expect(
        _resolve('POST', '/api/training_groups/42/photos/remove')?.action,
        ResourceAction.edit,
      );
    });

    test('создание и изменение различаются по остатку пути', () {
      expect(_resolve('POST', '/api/services')?.action, ResourceAction.create);
      expect(_resolve('POST', '/api/services/42')?.action, ResourceAction.edit);
      expect(
        _resolve('POST', '/api/appointments/42/complete')?.action,
        ResourceAction.edit,
      );
      expect(
        _resolve('POST', '/api/service-purchases/42/activate')?.action,
        ResourceAction.edit,
      );
      expect(_resolve('POST', '/api/chat')?.action, ResourceAction.create);
      expect(
        _resolve('POST', '/api/catalog/exercise-sets/42/clone')?.action,
        ResourceAction.create,
      );
      expect(
        _resolve('POST', '/api/chats/private')?.action,
        ResourceAction.create,
      );
    });

    test('отчёты: чтение — просмотр, пересчёт снимка — создание', () {
      expect(_resolve('GET', '/api/reports/trainer-load')?.resource, 'reports');
      expect(
        _resolve('GET', '/api/reports/trainer-load')?.action,
        ResourceAction.view,
      );
      expect(
        _resolve('POST', '/api/reports/trainer-load')?.resource,
        'reports',
      );
      expect(
        _resolve('POST', '/api/reports/trainer-load')?.action,
        ResourceAction.create,
      );
      for (final path in [
        '/api/reports/client-dynamics',
        '/api/reports/client_dynamics',
        '/api/reports/client-progress',
        '/api/reports/client_progress',
        '/api/reports/lesson-stats',
        '/api/reports/lesson_stats',
        '/api/reports/revenue',
        '/api/reports/room-load',
        '/api/reports/room_load',
        '/api/reports/payroll',
        '/api/reports/equipment-usage',
        '/api/reports/equipment_usage',
        '/api/reports/maintenance',
        '/api/reports/club-card-sales',
        '/api/reports/service-sales',
        '/api/reports/group-activity',
      ]) {
        expect(_resolve('GET', path)?.resource, 'reports');
        expect(_resolve('GET', path)?.action, ResourceAction.view);
        expect(_resolve('POST', path)?.resource, 'reports');
        expect(_resolve('POST', path)?.action, ResourceAction.create);
      }
    });

    test('компании-партнёры относятся к аналитическим группам', () {
      final resolved = _resolve('GET', '/api/partner_companies');
      expect(resolved?.resource, 'analytic_groups');
      expect(resolved?.action, ResourceAction.view);
    });

    test('корпоративные брони относятся к аналитическим группам', () {
      final resolved = _resolve('GET', '/api/corporate_slot_bookings');
      expect(resolved?.resource, 'analytic_groups');
      expect(resolved?.action, ResourceAction.view);
    });

    test('брони оборудования относятся к сущности equipment', () {
      final resolved = _resolve('GET', '/api/bookings/equipment');
      expect(resolved?.resource, 'equipment');
      expect(resolved?.action, ResourceAction.view);
      expect(
        _resolve('POST', '/api/bookings/equipment')?.action,
        ResourceAction.create,
      );
    });

    test('авторасписание относится к сущности training_slots', () {
      final resolved = _resolve('POST', '/api/auto-schedule');
      expect(resolved?.resource, 'training_slots');
      expect(resolved?.action, ResourceAction.create);
    });

    test('частные маршруты важнее общих', () {
      expect(
        _resolve('GET', '/api/users/42/permissions')?.resource,
        'permissions',
      );
      expect(_resolve('PUT', '/api/users/42/roles')?.resource, 'roles');
      expect(
        _resolve('GET', '/api/users/42/permissions')?.action,
        ResourceAction.view,
      );
    });

    test('связи менеджера и инструктора', () {
      expect(_resolve('GET', '/api/manager/clients')?.resource, 'clients');
      expect(_resolve('GET', '/api/manager/trainers')?.resource, 'staff');
      expect(_resolve('GET', '/api/managers/42/clients')?.resource, 'clients');
      expect(
        _resolve('GET', '/api/instructors/42/trainers')?.resource,
        'staff',
      );
      expect(
        _resolve('GET', '/api/employees/42/competencies')?.resource,
        'competencies',
      );
      expect(
        _resolve('GET', '/api/admin/clients/42/anthropometry')?.resource,
        'anthropometry',
      );
    });

    test('каталоги по путям', () {
      expect(
        _resolve('GET', '/api/catalogs/goals-training')?.resource,
        'catalog.goals_training',
      );
      expect(
        _resolve('GET', '/api/catalogs/levels-training')?.resource,
        'catalog.levels_training',
      );
      expect(
        _resolve('GET', '/api/training/plans')?.resource,
        'catalog.training_plans',
      );
      expect(
        _resolve('GET', '/api/training/exercises')?.resource,
        'catalog.exercises',
      );
      expect(
        _resolve('GET', '/api/training_group_types')?.resource,
        'training_groups',
      );
      expect(
        _resolve('GET', '/api/catalog/club-cards')?.resource,
        'catalog.club_cards',
      );
    });

    test('маршруты /api/catalog/* привязаны к своим сущностям', () {
      const paths = {
        'goals-training': 'catalog.goals_training',
        'levels-training': 'catalog.levels_training',
        'exercise-kinds': 'catalog.exercise_kinds',
        'exercise-types': 'catalog.exercise_types',
        'exercises': 'catalog.exercises',
        'exercise-sets': 'catalog.exercise_sets',
        'training-plans': 'catalog.training_plans',
        'duty-schedule': 'catalog.duty_schedule',
        'qualifications': 'catalog.qualifications',
      };
      for (final entry in paths.entries) {
        final base = '/api/catalog/${entry.key}';
        expect(_resolve('GET', base)?.resource, entry.value);
        expect(_resolve('GET', base)?.action, ResourceAction.view);
        expect(_resolve('POST', base)?.action, ResourceAction.create);
        expect(_resolve('PUT', '$base/42')?.action, ResourceAction.edit);
        expect(
          _resolve('POST', '$base/42/archive')?.action,
          ResourceAction.archive,
        );
        expect(
          _resolve('POST', '$base/42/unarchive')?.action,
          ResourceAction.archive,
        );
      }
    });

    test('неизвестный маршрут не получает права', () {
      expect(_resolve('GET', '/api/unknown'), isNull);
      expect(_resolve('GET', '/api/profile'), isNull);
      // Сводка администратора намеренно не входит в матрицу: доступ только
      // администратору по безопасному умолчанию.
      expect(_resolve('GET', '/api/admin/dashboard'), isNull);
    });

    test('клубные карты: права на тарифы, карты, действия и QR', () {
      expect(
        _resolve('GET', '/api/catalog/club-cards')?.resource,
        'catalog.club_cards',
      );
      expect(
        _resolve('POST', '/api/catalog/club-cards')?.action,
        ResourceAction.create,
      );
      expect(
        _resolve('PUT', '/api/catalog/club-cards/42')?.action,
        ResourceAction.edit,
      );
      expect(
        _resolve('POST', '/api/catalog/club-cards/42/archive')?.action,
        ResourceAction.archive,
      );
      expect(_resolve('GET', '/api/club-cards')?.resource, 'client_club_cards');
      expect(
        _resolve('POST', '/api/club-cards')?.action,
        ResourceAction.create,
      );
      expect(
        _resolve('POST', '/api/club-cards/42/freeze')?.action,
        ResourceAction.edit,
      );
      expect(
        _resolve('POST', '/api/club-cards/42/consume')?.action,
        ResourceAction.edit,
      );
      expect(
        _resolve('POST', '/api/club-cards/42/archive')?.action,
        ResourceAction.archive,
      );
      expect(
        _resolve('GET', '/api/club-cards/42/qr')?.action,
        ResourceAction.view,
      );
      expect(
        _resolve('POST', '/api/club-cards/qr/validate')?.action,
        ResourceAction.view,
      );
      // Self-service маршруты не привязаны к общей сущности.
      expect(_resolve('GET', '/api/client/club-cards'), isNull);
      expect(_resolve('GET', '/api/client/club-cards/42/qr'), isNull);
    });

    test('учёт калорий: список, создание, изменение и удаление', () {
      expect(
        _resolve('GET', '/api/client/calorie-tracking')?.resource,
        'calorie_tracking',
      );
      expect(
        _resolve('GET', '/api/client/calorie-tracking')?.action,
        ResourceAction.view,
      );
      expect(
        _resolve('POST', '/api/client/calorie-tracking')?.action,
        ResourceAction.create,
      );
      expect(
        _resolve('PUT', '/api/client/calorie-tracking/42')?.action,
        ResourceAction.edit,
      );
      expect(
        _resolve('DELETE', '/api/client/calorie-tracking/42')?.action,
        ResourceAction.archive,
      );
    });

    test('табели: маршрут привязан к сущности timesheets', () {
      expect(_resolve('GET', '/api/timesheets')?.resource, 'timesheets');
      expect(_resolve('GET', '/api/timesheets')?.action, ResourceAction.view);
    });

    test('каждая сущность таблицы существует в каталоге', () {
      for (final rule in ResourceRoutePolicy.rules) {
        expect(
          ResourceCatalog.byCode.containsKey(rule.resource),
          isTrue,
          reason: '${rule.pattern.join('/')} → ${rule.resource}',
        );
      }
    });
  });
}
