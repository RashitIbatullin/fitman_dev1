/// Каталог прав и ролей для матрицы доступа.
///
/// Права не пишутся руками: они собираются из [ResourceCatalog] —
/// четыре действия на каждую сущность. Русские подписи живут здесь,
/// а не в UI: экран получает готовые названия с сервера.
///
/// В матрицу входят только сотрудники. Исполнитель и клиент из прав
/// исключены: их набор фиксирован ролью и живёт в `AccessPolicy`.
library;

import 'package:fitman_backend/security/resource_catalog.dart';

class PermissionInfo {
  const PermissionInfo({
    required this.code,
    required this.title,
    required this.group,
    required this.resource,
    required this.resourceTitle,
    required this.action,
    required this.actionTitle,
    this.isCatalog = false,
    this.description,
  });

  final String code;
  final String title;
  final String group;

  /// Код сущности, например `clients` или `catalog.work_schedule`.
  final String resource;

  /// Русское название сущности — заголовок строки списка.
  final String resourceTitle;

  /// Код действия: `view`, `create`, `edit`, `archive`.
  final String action;

  /// Подпись действия: «просмотр», «создание» и т. д.
  final String actionTitle;

  /// Сущность — справочник; на экране помечается.
  final bool isCatalog;

  final String? description;

  Map<String, Object?> toJson() => {
        'code': code,
        'title': title,
        'group': group,
        'resource': resource,
        'resourceTitle': resourceTitle,
        'action': action,
        'actionTitle': actionTitle,
        'isCatalog': isCatalog,
        if (description != null) 'description': description,
      };
}

/// Роль матрицы прав.
class RoleInfo {
  const RoleInfo({required this.name, required this.title});

  final String name;
  final String title;

  Map<String, Object?> toJson() => {'name': name, 'title': title};
}

/// Справочник прав: сущность × действие.
abstract final class PermissionCatalog {
  static final List<PermissionInfo> all = [
    for (final resource in ResourceCatalog.all)
      for (final action in ResourceAction.values)
        PermissionInfo(
          code: resource.permission(action),
          title: '${resource.title} — ${action.title}',
          group: resource.group,
          resource: resource.code,
          resourceTitle: resource.title,
          action: action.name,
          actionTitle: action.title,
          isCatalog: resource.isCatalog,
        ),
  ];

  static final Set<String> codes = ResourceCatalog.permissionCodes;

  static final Map<String, PermissionInfo> byCode = {
    for (final permission in all) permission.code: permission,
  };

  /// Группы в порядке первого появления.
  static List<String> get groups => ResourceCatalog.groups;
}

/// Роли, которые участвуют в матрице.
///
/// Сотрудники настраиваются администратором; исполнитель и клиент
/// работают по фиксированным правилам и в матрицу не попадают.
abstract final class RoleCatalog {
  static const List<RoleInfo> all = [
    RoleInfo(name: 'admin', title: 'Администратор'),
    RoleInfo(name: 'manager', title: 'Менеджер'),
    RoleInfo(name: 'trainer', title: 'Тренер'),
    RoleInfo(name: 'instructor', title: 'Инструктор'),
    RoleInfo(name: 'executor', title: 'Исполнитель услуг'),
    RoleInfo(name: 'client', title: 'Клиент'),
  ];

  /// Роли матрицы: только сотрудники.
  static const List<RoleInfo> staff = [
    RoleInfo(name: 'admin', title: 'Администратор'),
    RoleInfo(name: 'manager', title: 'Менеджер'),
    RoleInfo(name: 'trainer', title: 'Тренер'),
    RoleInfo(name: 'instructor', title: 'Инструктор'),
  ];

  static final Set<String> names = all.map((role) => role.name).toSet();

  static final Set<String> staffNames =
      staff.map((role) => role.name).toSet();

  static bool isStaff(String roleName) => staffNames.contains(roleName);

  static String titleFor(String name) {
    for (final role in all) {
      if (role.name == name) return role.title;
    }
    return name;
  }
}
