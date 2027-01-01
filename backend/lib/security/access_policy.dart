import 'package:fitman_backend/security/permission_catalog.dart';
import 'package:fitman_backend/security/resource_catalog.dart';
import 'package:fitman_common/fitman_common.dart';

/// Глобальные права, не привязанные к сущности.
abstract final class Permissions {
  /// Полный доступ администратора: обходит матрицу.
  static const String systemAdmin = 'system.admin';
}

/// Именованные наборы ролей: одно место вместо литералов по модулям.
abstract final class RoleGroups {
  static const Set<String> admin = {'admin'};
  static const Set<String> manager = {'admin', 'manager'};
  static const Set<String> trainer = {'admin', 'trainer'};
  static const Set<String> instructor = {'admin', 'instructor'};
  static const Set<String> staff = {
    'admin',
    'manager',
    'trainer',
    'instructor',
  };
  static const Set<String> servicesStaff = {
    'admin',
    'manager',
    'trainer',
    'instructor',
    'executor',
  };
  static const Set<String> clientsView = {'admin', 'manager', 'instructor'};
}

/// Политика доступа: стартовые права ролей и фиксированные права
/// исполнителя и клиента.
///
/// Это два разных механизма:
/// - сотрудники (админ, менеджер, тренер, инструктор) настраиваются
///   в матрице прав; значения ниже — стартовое заполнение и fallback,
///   пока матрица пуста или БД недоступна;
/// - исполнитель и клиент в матрицу не входят: их набор зашит здесь
///   и не редактируется администратором.
abstract final class AccessPolicy {
  static const Set<ResourceAction> _v = {ResourceAction.view};
  static const Set<ResourceAction> _vc = {
    ResourceAction.view,
    ResourceAction.create,
  };
  static const Set<ResourceAction> _vce = {
    ResourceAction.view,
    ResourceAction.create,
    ResourceAction.edit,
  };
  static const Set<ResourceAction> _all = {
    ResourceAction.view,
    ResourceAction.create,
    ResourceAction.edit,
    ResourceAction.archive,
  };

  /// Стартовые права сотрудников: сущность → роль → действия.
  static const Map<String, Map<String, Set<ResourceAction>>> _staffDefaults = {
    'permissions': {'admin': _all},
    'audit': {'admin': _all},
    'users': {'admin': _all, 'manager': _vc, 'trainer': _v, 'instructor': _v},
    'roles': {'admin': _all},
    // Интеграция с бухгалтерией: только администратор. Право добавлено
    // в матрицу для единообразия, но контроллер дополнительно проверяет роль.
    'integration_1c': {'admin': _all},
    // Внешние каналы Email/SMS/Push, шаблоны и журнал доставок: только
    // администратор. Пользовательские предпочтения и устройства — личные,
    // отдельной строкой матрицы не управляются.
    'notification_channels': {'admin': _all},
    'data_exchange': {'admin': _all},
    'clients': {
      'admin': _all,
      'manager': _vce,
      'trainer': _v,
      'instructor': _v,
    },
    'anthropometry': {'admin': _all, 'manager': _v, 'instructor': _vce},
    // Учёт калорий ведут сотрудники центра; клиент вносит свои записи
    // по фиксированным правам ниже и не может их менять или удалять.
    'calorie_tracking': {
      'admin': _all,
      'manager': _all,
      'trainer': _all,
      'instructor': _all,
    },
    'staff': {'admin': _all, 'manager': _v, 'trainer': _v, 'instructor': _v},
    'timesheets': {
      'admin': _all,
      'manager': _v,
      'trainer': _v,
      'instructor': _v,
    },
    // Отчёты: просмотр — администратор и менеджер; ручной пересчёт снимка —
    // только администратор. Менеджер видит лишь закреплённых за ним тренеров.
    'reports': {'admin': _all, 'manager': _v},
    'competencies': {'admin': _all},
    'training_groups': {
      'admin': _all,
      'manager': _vce,
      'trainer': _v,
      'instructor': _v,
    },
    // Объявления группы: тренер и инструктор группы могут писать,
    // хотя саму группу не редактируют.
    'group_announcements': {
      'admin': _all,
      'manager': _vce,
      'trainer': _vce,
      'instructor': _vce,
    },
    'group_photos': {
      'admin': _all,
      'manager': _vce,
      'trainer': _vce,
      'instructor': _vce,
    },
    'analytic_groups': {'admin': _all, 'manager': _vce},
    'group_schedules': {
      'admin': _all,
      'manager': _vce,
      'trainer': _vce,
      'instructor': _v,
    },
    'schedule': {
      'admin': _all,
      'manager': _v,
      'trainer': _all,
      'instructor': _v,
    },
    'training_slots': {
      'admin': _all,
      'manager': _vce,
      'trainer': _vce,
      'instructor': _v,
    },
    'appointments': {
      'admin': _all,
      'manager': _vce,
      'trainer': _vce,
      'instructor': _vce,
    },
    'rooms': {'admin': _all, 'manager': _v, 'trainer': _v, 'instructor': _v},
    'inventory_checks': {
      'admin': _all,
      'manager': _vce,
      'trainer': _vce,
      'instructor': _vce,
    },
    'buildings': {'admin': _all, 'manager': _v},
    'equipment': {'admin': _all, 'manager': _v, 'trainer': _v},
    'maintenance': {'admin': _all, 'manager': _v},
    'support_staff': {'admin': _all, 'manager': _v},
    'services': {
      'admin': _all,
      'manager': _all,
      'trainer': _v,
      'instructor': _v,
    },
    'service_purchases': {
      'admin': _all,
      'manager': _all,
      'trainer': _v,
      'instructor': _v,
    },
    // Клубные карты: администратор и менеджер ведут тарифы и карты,
    // тренер и инструктор — только просмотр.
    'catalog.club_cards': {
      'admin': _all,
      'manager': _all,
      'trainer': _v,
      'instructor': _v,
    },
    'client_club_cards': {
      'admin': _all,
      'manager': _all,
      'trainer': _v,
      'instructor': _v,
    },
    'chats': {
      'admin': _all,
      'manager': _vce,
      'trainer': _vce,
      'instructor': _vce,
    },

    // Каталоги. Менеджер ведёт справочники, кроме дежурств и упражнений:
    // дежурства и каталоги упражнений он только смотрит. Расписание работы
    // центра менеджеру разрешено редактировать — это отдельное право.
    'catalog.goals_training': _catalogManagerEditable,
    'catalog.levels_training': _catalogManagerEditable,
    'catalog.exercise_kinds': _catalogAdminEditable,
    'catalog.exercise_types': _catalogTrainerFull,
    'catalog.exercises': _catalogTrainerFull,
    'catalog.exercise_sets': _catalogTrainerEditable,
    'catalog.training_plans': _catalogTrainerEditable,
    'catalog.leads': _catalogManagerEditable,
    'catalog.work_schedule': _catalogManagerEditable,
    'catalog.duty_schedule': {'admin': _all, 'manager': _v},
    'catalog.qualifications': _catalogManagerEditable,
  };

  /// Каталоги, которые ведёт менеджер; тренер и инструктор — просмотр.
  static const Map<String, Set<ResourceAction>> _catalogManagerEditable = {
    'admin': _all,
    'manager': _vce,
    'trainer': _v,
    'instructor': _v,
  };

  /// Каталоги упражнений: тренер создаёт и правит свои шаблоны,
  /// менеджер и инструктор только смотрят.
  static const Map<String, Set<ResourceAction>> _catalogTrainerEditable = {
    'admin': _all,
    'manager': _v,
    'trainer': _vce,
    'instructor': _v,
  };

  /// Виды упражнений ведёт только администратор; остальные смотрят.
  static const Map<String, Set<ResourceAction>> _catalogAdminEditable = {
    'admin': _all,
    'manager': _v,
    'trainer': _v,
    'instructor': _v,
  };

  /// Типы и упражнения: любой тренер создаёт, меняет и архивирует;
  /// менеджер и инструктор только смотрят.
  static const Map<String, Set<ResourceAction>> _catalogTrainerFull = {
    'admin': _all,
    'manager': _v,
    'trainer': _all,
    'instructor': _v,
  };

  /// Фиксированные права не-сотрудников. В матрице их нет.
  static const Map<String, Set<String>> _fixedRolePermissions = {
    // Исполнитель: своя карточка (профиль), карточка клиента и полный
    // цикл по оформленным услугам.
    'executor': {
      'clients.view',
      'services.view',
      'service_purchases.view',
      'service_purchases.create',
      'service_purchases.edit',
      'service_purchases.archive',
      'appointments.view',
      'appointments.edit',
      'schedule.view',
      'chats.view',
      'chats.create',
      // Справочники, нужные в карточке услуги и записи.
      'catalog.work_schedule.view',
      'catalog.goals_training.view',
      'catalog.levels_training.view',
      'catalog.training_plans.view',
      'catalog.exercises.view',
    },
    // Клиент: своя карточка и дневник калорий (свои записи — просмотр и
    // создание), плюс чтение справочников и каталогов, без которых не
    // работают его экраны.
    'client': {
      'calorie_tracking.view',
      'calorie_tracking.create',
      'catalog.goals_training.view',
      'catalog.levels_training.view',
      'catalog.work_schedule.view',
      'catalog.training_plans.view',
      'catalog.exercises.view',
      'services.view',
      'service_purchases.view',
      'schedule.view',
      'chats.view',
      'chats.create',
    },
  };

  /// Права, которые администратор может выдать клиенту персонально.
  ///
  /// Базовые права клиента фиксированы; индивидуально разрешаем только
  /// изменение и удаление собственных записей учёта калорий.
  static const Set<String> clientPersonalPermissions = {
    'calorie_tracking.edit',
    'calorie_tracking.archive',
  };

  static Set<String> rolesOf(User user) {
    return user.roles.map((role) => role.name).toSet();
  }

  /// Полный набор прав ролей по коду политики.
  ///
  /// Нужен как fallback, пока БД-матрица недоступна или ещё не заполнена,
  /// и как источник стартового заполнения миграции.
  static Set<String> permissionsForRoles(Iterable<String> roles) {
    final result = <String>{};
    for (final role in roles.toSet()) {
      if (RoleCatalog.isStaff(role)) {
        for (final entry in _staffDefaults.entries) {
          final actions = entry.value[role];
          if (actions == null) continue;
          result.addAll(actions.map((action) => '${entry.key}.${action.name}'));
        }
      } else {
        result.addAll(_fixedRolePermissions[role] ?? const <String>{});
      }
    }
    return result;
  }

  /// Фиксированные права не-сотрудников (исполнитель, клиент).
  ///
  /// В матрицу эти роли не входят и администратором не редактируются.
  static Set<String> fixedPermissionsForRoles(Iterable<String> roles) {
    final result = <String>{};
    for (final role in roles) {
      if (RoleCatalog.isStaff(role)) continue;
      result.addAll(_fixedRolePermissions[role] ?? const <String>{});
    }
    return result;
  }

  /// Стартовые права конкретной роли сотрудника: `catalog.x.view` и т. п.
  static Map<String, Set<ResourceAction>> defaultsForRole(String role) {
    final result = <String, Set<ResourceAction>>{};
    for (final entry in _staffDefaults.entries) {
      final actions = entry.value[role];
      if (actions != null && actions.isNotEmpty) {
        result[entry.key] = actions;
      }
    }
    return result;
  }

  static bool allows(User user, String permission) {
    return allowsRoles(rolesOf(user), permission);
  }

  static bool allowsRoles(Iterable<String> roles, String permission) {
    final roleSet = roles.toSet();
    if (roleSet.any(RoleGroups.admin.contains)) {
      return true;
    }
    final parsed = ResourceCatalog.parse(permission);
    if (parsed == null) {
      return false;
    }
    for (final role in roleSet) {
      if (!RoleCatalog.isStaff(role)) {
        final fixed = _fixedRolePermissions[role];
        if (fixed != null && fixed.contains(permission)) {
          return true;
        }
        continue;
      }
      final actions = _staffDefaults[parsed.resource.code]?[role];
      if (actions != null && actions.contains(parsed.action)) {
        return true;
      }
    }
    return false;
  }

  /// Проверка по строке ролей из `AuditContext.actorRole`.
  static bool allowsRoleCsv(String? rolesCsv, String permission) {
    if (rolesCsv == null || rolesCsv.isEmpty) {
      return false;
    }
    return allowsRoles(
      rolesCsv.split(',').map((role) => role.trim()),
      permission,
    );
  }

  static bool hasAnyRole(User user, Set<String> roles) {
    return rolesOf(user).any(roles.contains);
  }

  static bool hasAnyRoleCsv(String? rolesCsv, Set<String> roles) {
    if (rolesCsv == null || rolesCsv.isEmpty) {
      return false;
    }
    return rolesCsv.split(',').map((role) => role.trim()).any(roles.contains);
  }

  static bool isAdmin(User user) => hasAnyRole(user, RoleGroups.admin);
  static bool isManagerOrAdmin(User user) =>
      hasAnyRole(user, RoleGroups.manager);
  static bool canCreateUsers(User user) =>
      isAdmin(user) || hasAnyRole(user, const {'manager'});
  static bool canCreateUserWithRoles(User user, Iterable<String> roles) {
    if (isAdmin(user)) return true;
    if (!hasAnyRole(user, const {'manager'})) return false;
    return !roles.contains('admin');
  }

  static bool isStaff(User user) => hasAnyRole(user, RoleGroups.staff);
  static bool isClientsViewer(User user) =>
      hasAnyRole(user, RoleGroups.clientsView);
  static bool isClient(User user) => hasAnyRole(user, const {'client'});
  static bool isExecutor(User user) => hasAnyRole(user, const {'executor'});

  /// Исполнитель без управленческих/тренерских ролей видит только свои записи.
  static bool isExecutorOnly(User user) {
    return isExecutor(user) && !isStaff(user);
  }
}
