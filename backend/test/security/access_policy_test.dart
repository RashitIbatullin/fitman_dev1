import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_backend/security/permission_catalog.dart';
import 'package:fitman_backend/security/resource_catalog.dart';
import 'package:fitman_common/fitman_common.dart';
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

void main() {
  group('AccessPolicy: сотрудники', () {
    test('админ проходит любую проверку', () {
      final admin = _user(['admin']);

      expect(AccessPolicy.isAdmin(admin), isTrue);
      expect(AccessPolicy.allows(admin, 'users.archive'), isTrue);
      expect(
        AccessPolicy.allows(admin, 'catalog.duty_schedule.archive'),
        isTrue,
      );
      expect(AccessPolicy.allows(admin, 'unknown.permission'), isTrue);
    });

    test('менеджер ведёт клиентов и каталоги и создаёт пользователей', () {
      final manager = _user(['manager']);

      expect(AccessPolicy.allows(manager, 'clients.create'), isTrue);
      expect(AccessPolicy.allows(manager, 'clients.edit'), isTrue);
      expect(AccessPolicy.allows(manager, 'clients.archive'), isFalse);
      expect(AccessPolicy.allows(manager, 'users.create'), isTrue);
      expect(AccessPolicy.allows(manager, 'users.edit'), isFalse);
      expect(AccessPolicy.allows(manager, 'audit.view'), isFalse);
      expect(AccessPolicy.isManagerOrAdmin(manager), isTrue);
    });

    test(
      'создание пользователей: админ — все роли, менеджер — кроме админа',
      () {
        final admin = _user(['admin']);
        final manager = _user(['manager']);
        final trainer = _user(['trainer']);

        expect(AccessPolicy.canCreateUsers(admin), isTrue);
        expect(AccessPolicy.canCreateUsers(manager), isTrue);
        expect(AccessPolicy.canCreateUsers(trainer), isFalse);

        expect(
          AccessPolicy.canCreateUserWithRoles(admin, const ['admin']),
          isTrue,
        );
        expect(
          AccessPolicy.canCreateUserWithRoles(manager, const ['client']),
          isTrue,
        );
        expect(
          AccessPolicy.canCreateUserWithRoles(manager, const ['manager']),
          isTrue,
        );
        expect(
          AccessPolicy.canCreateUserWithRoles(manager, const ['admin']),
          isFalse,
        );
        expect(
          AccessPolicy.canCreateUserWithRoles(manager, const [
            'admin',
            'client',
          ]),
          isFalse,
        );
        expect(
          AccessPolicy.canCreateUserWithRoles(trainer, const ['client']),
          isFalse,
        );
      },
    );

    test('расписание работы центра выдаётся отдельно от других каталогов', () {
      final manager = _user(['manager']);

      // Менеджеру разрешено править расписание центра.
      expect(
        AccessPolicy.allows(manager, 'catalog.work_schedule.edit'),
        isTrue,
      );
      // И это не открывает остальные системные справочники.
      expect(
        AccessPolicy.allows(manager, 'catalog.duty_schedule.edit'),
        isFalse,
      );
      expect(
        AccessPolicy.allows(manager, 'catalog.qualifications.edit'),
        isTrue,
      );
    });

    test('тренер управляет занятиями и не трогает справочники', () {
      final trainer = _user(['trainer']);

      expect(AccessPolicy.allows(trainer, 'schedule.create'), isTrue);
      expect(AccessPolicy.allows(trainer, 'schedule.edit'), isTrue);
      expect(AccessPolicy.allows(trainer, 'schedule.archive'), isTrue);
      expect(
        AccessPolicy.allows(trainer, 'catalog.goals_training.edit'),
        isFalse,
      );
      expect(
        AccessPolicy.allows(trainer, 'catalog.training_plans.edit'),
        isTrue,
      );
      expect(AccessPolicy.allows(trainer, 'users.create'), isFalse);
    });

    test('виды упражнений ведёт только администратор', () {
      final admin = _user(['admin']);
      final manager = _user(['manager']);
      final trainer = _user(['trainer']);
      final instructor = _user(['instructor']);
      const catalog = 'catalog.exercise_kinds';

      for (final action in const ['view', 'create', 'edit', 'archive']) {
        expect(AccessPolicy.allows(admin, '$catalog.$action'), isTrue);
        expect(
          AccessPolicy.allows(manager, '$catalog.$action'),
          action == 'view',
        );
        expect(
          AccessPolicy.allows(trainer, '$catalog.$action'),
          action == 'view',
        );
        expect(
          AccessPolicy.allows(instructor, '$catalog.$action'),
          action == 'view',
        );
      }
    });

    test('типы и упражнения ведёт любой тренер, остальные смотрят', () {
      final admin = _user(['admin']);
      final manager = _user(['manager']);
      final trainer = _user(['trainer']);
      final instructor = _user(['instructor']);
      const catalogs = ['catalog.exercise_types', 'catalog.exercises'];

      for (final catalog in catalogs) {
        for (final action in const ['view', 'create', 'edit', 'archive']) {
          expect(AccessPolicy.allows(admin, '$catalog.$action'), isTrue);
          expect(AccessPolicy.allows(trainer, '$catalog.$action'), isTrue);
          expect(
            AccessPolicy.allows(manager, '$catalog.$action'),
            action == 'view',
          );
          expect(
            AccessPolicy.allows(instructor, '$catalog.$action'),
            action == 'view',
          );
        }
      }
    });

    test('наборы и планы тренер создаёт и меняет, но не архивирует', () {
      final manager = _user(['manager']);
      final trainer = _user(['trainer']);
      final instructor = _user(['instructor']);
      const catalogs = ['catalog.exercise_sets', 'catalog.training_plans'];

      for (final catalog in catalogs) {
        expect(AccessPolicy.allows(trainer, '$catalog.view'), isTrue);
        expect(AccessPolicy.allows(trainer, '$catalog.create'), isTrue);
        expect(AccessPolicy.allows(trainer, '$catalog.edit'), isTrue);
        expect(AccessPolicy.allows(trainer, '$catalog.archive'), isFalse);

        expect(AccessPolicy.allows(manager, '$catalog.view'), isTrue);
        expect(AccessPolicy.allows(manager, '$catalog.create'), isFalse);
        expect(AccessPolicy.allows(manager, '$catalog.edit'), isFalse);
        expect(AccessPolicy.allows(manager, '$catalog.archive'), isFalse);

        expect(AccessPolicy.allows(instructor, '$catalog.view'), isTrue);
        expect(AccessPolicy.allows(instructor, '$catalog.create'), isFalse);
        expect(AccessPolicy.allows(instructor, '$catalog.edit'), isFalse);
        expect(AccessPolicy.allows(instructor, '$catalog.archive'), isFalse);
      }
    });

    test('инструктор смотрит клиентов и ведёт антропометрию', () {
      final instructor = _user(['instructor']);

      expect(AccessPolicy.allows(instructor, 'clients.view'), isTrue);
      expect(AccessPolicy.allows(instructor, 'clients.create'), isFalse);
      expect(AccessPolicy.allows(instructor, 'anthropometry.edit'), isTrue);
      expect(AccessPolicy.allows(instructor, 'schedule.edit'), isFalse);
    });
  });

  group('AccessPolicy: исполнитель и клиент вне матрицы', () {
    test('исполнитель ведёт оформленные услуги и видит карточку клиента', () {
      final executor = _user(['executor']);

      expect(AccessPolicy.allows(executor, 'service_purchases.view'), isTrue);
      expect(AccessPolicy.allows(executor, 'service_purchases.create'), isTrue);
      expect(AccessPolicy.allows(executor, 'service_purchases.edit'), isTrue);
      expect(
        AccessPolicy.allows(executor, 'service_purchases.archive'),
        isTrue,
      );
      expect(AccessPolicy.allows(executor, 'clients.view'), isTrue);
      expect(AccessPolicy.allows(executor, 'clients.edit'), isFalse);
      expect(AccessPolicy.allows(executor, 'users.view'), isFalse);
      expect(AccessPolicy.isExecutorOnly(executor), isTrue);
    });

    test('клиент получает только чтение справочников', () {
      final client = _user(['client']);

      expect(AccessPolicy.allows(client, 'clients.view'), isFalse);
      expect(AccessPolicy.allows(client, 'clients.edit'), isFalse);
      expect(AccessPolicy.allows(client, 'appointments.view'), isFalse);
      expect(AccessPolicy.allows(client, 'catalog.work_schedule.view'), isTrue);
      expect(
        AccessPolicy.allows(client, 'catalog.goals_training.view'),
        isTrue,
      );
      expect(AccessPolicy.allows(client, 'services.view'), isTrue);
      expect(AccessPolicy.allows(client, 'services.create'), isFalse);
      expect(AccessPolicy.isClient(client), isTrue);
      expect(AccessPolicy.fixedPermissionsForRoles(['client']), isNotEmpty);
    });

    test('фиксированные права не попадают в матрицу', () {
      for (final role in RoleCatalog.staff) {
        final permissions = AccessPolicy.permissionsForRoles({role.name});
        expect(
          permissions.difference(PermissionCatalog.codes),
          isEmpty,
          reason: 'роль ${role.name} получила право вне каталога',
        );
      }
    });
  });

  group('AccessPolicy: прочее', () {
    test('неизвестное право запрещено', () {
      expect(
        AccessPolicy.allows(_user(['manager']), 'unknown.permission'),
        isFalse,
      );
      expect(
        AccessPolicy.allows(_user(['executor']), 'unknown.permission'),
        isFalse,
      );
    });

    test('проверка по строке ролей из AuditContext', () {
      expect(
        AccessPolicy.allowsRoleCsv('manager,executor', 'appointments.edit'),
        isTrue,
      );
      expect(
        AccessPolicy.allowsRoleCsv('executor', 'services.create'),
        isFalse,
      );
      expect(AccessPolicy.allowsRoleCsv(null, 'appointments.view'), isFalse);
    });

    test('матрица содержит только сотрудников', () {
      expect(RoleCatalog.staffNames, {
        'admin',
        'manager',
        'trainer',
        'instructor',
      });
      expect(RoleCatalog.names, contains('executor'));
      expect(RoleCatalog.names, contains('client'));
    });

    test('у каждой сущности четыре права, у админа — все', () {
      for (final resource in ResourceCatalog.all) {
        for (final action in ResourceAction.values) {
          final permission = resource.permission(action);
          expect(
            AccessPolicy.allows(_user(['admin']), permission),
            isTrue,
            reason: permission,
          );
        }
      }
    });

    test('каталоги живут в разделах и помечены', () {
      final workSchedule = ResourceCatalog.byCode['catalog.work_schedule']!;
      expect(workSchedule.group, 'Система');
      expect(workSchedule.isCatalog, isTrue);
      expect(ResourceCatalog.byCode['clients']!.isCatalog, isFalse);
      expect(ResourceCatalog.groups, isNot(contains('Каталоги')));
    });

    test('все двенадцать каталогов разложены по разделам', () {
      const expected = {
        'catalog.work_schedule': 'Система',
        'catalog.duty_schedule': 'Система',
        'catalog.goals_training': 'Клиенты',
        'catalog.levels_training': 'Клиенты',
        'catalog.leads': 'Клиенты',
        'catalog.qualifications': 'Сотрудники',
        'catalog.exercise_kinds': 'Упражнения',
        'catalog.exercise_types': 'Упражнения',
        'catalog.exercises': 'Упражнения',
        'catalog.exercise_sets': 'Упражнения',
        'catalog.training_plans': 'Упражнения',
        'catalog.club_cards': 'Услуги',
      };

      final catalogs = {
        for (final resource in ResourceCatalog.all)
          if (resource.isCatalog) resource.code: resource.group,
      };

      expect(catalogs, expected);
      expect(catalogs.length, 12);
    });

    test('клубные карты: менеджер ведёт, тренер и инструктор смотрят', () {
      final admin = _user(['admin']);
      final manager = _user(['manager']);
      final trainer = _user(['trainer']);
      final instructor = _user(['instructor']);
      final client = _user(['client']);

      const all = [
        'catalog.club_cards.view',
        'catalog.club_cards.create',
        'catalog.club_cards.edit',
        'catalog.club_cards.archive',
        'client_club_cards.view',
        'client_club_cards.create',
        'client_club_cards.edit',
        'client_club_cards.archive',
      ];
      for (final permission in all) {
        expect(AccessPolicy.allows(admin, permission), isTrue);
        expect(AccessPolicy.allows(manager, permission), isTrue);
        expect(AccessPolicy.allows(client, permission), isFalse);
      }
      for (final permission in const [
        'catalog.club_cards.view',
        'client_club_cards.view',
      ]) {
        expect(AccessPolicy.allows(trainer, permission), isTrue);
        expect(AccessPolicy.allows(instructor, permission), isTrue);
      }
      for (final permission in const [
        'catalog.club_cards.create',
        'catalog.club_cards.edit',
        'catalog.club_cards.archive',
        'client_club_cards.create',
        'client_club_cards.edit',
        'client_club_cards.archive',
      ]) {
        expect(AccessPolicy.allows(trainer, permission), isFalse);
        expect(AccessPolicy.allows(instructor, permission), isFalse);
      }
    });

    test('JSON права содержит сущность и действие', () {
      final permission =
          PermissionCatalog.byCode['catalog.work_schedule.edit']!;
      final json = permission.toJson();

      expect(json['resource'], 'catalog.work_schedule');
      expect(json['resourceTitle'], 'Расписание работы центра');
      expect(json['action'], 'edit');
      expect(json['actionTitle'], 'изменение');
      expect(json['isCatalog'], isTrue);
      expect(json['group'], 'Система');
    });

    test('учёт калорий: сотрудники ведут записи, клиент — только свои', () {
      final admin = _user(['admin']);
      final manager = _user(['manager']);
      final trainer = _user(['trainer']);
      final instructor = _user(['instructor']);
      final client = _user(['client']);

      for (final role in [admin, manager, trainer, instructor]) {
        for (final action in const ['view', 'create', 'edit', 'archive']) {
          expect(AccessPolicy.allows(role, 'calorie_tracking.$action'), isTrue);
        }
      }
      expect(AccessPolicy.allows(client, 'calorie_tracking.view'), isTrue);
      expect(AccessPolicy.allows(client, 'calorie_tracking.create'), isTrue);
      expect(AccessPolicy.allows(client, 'calorie_tracking.edit'), isFalse);
      expect(AccessPolicy.allows(client, 'calorie_tracking.archive'), isFalse);
      expect(ResourceCatalog.byCode['calorie_tracking']?.group, 'Клиенты');
      expect(AccessPolicy.clientPersonalPermissions, {
        'calorie_tracking.edit',
        'calorie_tracking.archive',
      });
    });

    test('табели: просмотр сотрудникам, изменение только у администратора', () {
      final admin = _user(['admin']);
      final manager = _user(['manager']);
      final trainer = _user(['trainer']);
      final instructor = _user(['instructor']);
      final client = _user(['client']);

      for (final role in [manager, trainer, instructor]) {
        expect(AccessPolicy.allows(role, 'timesheets.view'), isTrue);
        expect(AccessPolicy.allows(role, 'timesheets.edit'), isFalse);
        expect(AccessPolicy.allows(role, 'timesheets.archive'), isFalse);
      }
      expect(AccessPolicy.allows(admin, 'timesheets.view'), isTrue);
      expect(AccessPolicy.allows(admin, 'timesheets.edit'), isTrue);
      expect(AccessPolicy.allows(client, 'timesheets.view'), isFalse);
    });
  });
}
