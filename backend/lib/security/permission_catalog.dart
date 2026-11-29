/// Каталог прав и ролей для матрицы доступа.
///
/// Коды прав совпадают с `Permissions`, поэтому БД-матрица, middleware
/// и экраны администратора говорят на одном языке. Русские подписи живут
/// здесь, а не в UI: экран получает готовые названия с сервера.
class PermissionInfo {
  const PermissionInfo({
    required this.code,
    required this.title,
    required this.group,
    this.description,
  });

  final String code;
  final String title;
  final String group;
  final String? description;

  Map<String, Object?> toJson() => {
        'code': code,
        'title': title,
        'group': group,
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

/// Справочник прав. Порядок задаёт порядок групп и строк на экране.
abstract final class PermissionCatalog {
  static const List<PermissionInfo> all = [
    PermissionInfo(
      code: 'system.admin',
      title: 'Полный доступ администратора',
      group: 'Система',
      description: 'Обходит проверки прав и открывает все разделы',
    ),
    PermissionInfo(
      code: 'system.manage',
      title: 'Управление системой',
      group: 'Система',
    ),
    PermissionInfo(
      code: 'users.view',
      title: 'Просмотр пользователей',
      group: 'Пользователи и роли',
    ),
    PermissionInfo(
      code: 'users.manage',
      title: 'Управление пользователями',
      group: 'Пользователи и роли',
    ),
    PermissionInfo(
      code: 'roles.manage',
      title: 'Управление ролями',
      group: 'Пользователи и роли',
    ),
    PermissionInfo(
      code: 'staff.view',
      title: 'Просмотр сотрудников',
      group: 'Пользователи и роли',
    ),
    PermissionInfo(
      code: 'clients.view',
      title: 'Просмотр клиентов',
      group: 'Клиенты',
    ),
    PermissionInfo(
      code: 'clients.manage',
      title: 'Управление клиентами',
      group: 'Клиенты',
    ),
    PermissionInfo(
      code: 'instructor.view',
      title: 'Кабинет инструктора',
      group: 'Клиенты',
    ),
    PermissionInfo(
      code: 'groups.view',
      title: 'Просмотр групп',
      group: 'Группы',
    ),
    PermissionInfo(
      code: 'groups.manage',
      title: 'Управление группами',
      group: 'Группы',
    ),
    PermissionInfo(
      code: 'schedule.manage',
      title: 'Управление расписанием',
      group: 'Расписание и записи',
    ),
    PermissionInfo(
      code: 'appointments.view',
      title: 'Просмотр записей',
      group: 'Расписание и записи',
    ),
    PermissionInfo(
      code: 'appointments.act',
      title: 'Действия по записям',
      group: 'Расписание и записи',
    ),
    PermissionInfo(
      code: 'rooms.manage',
      title: 'Управление помещениями',
      group: 'Инфраструктура',
    ),
    PermissionInfo(
      code: 'equipment.manage',
      title: 'Управление оборудованием',
      group: 'Инфраструктура',
    ),
    PermissionInfo(
      code: 'support_staff.manage',
      title: 'Управление вспомогательным персоналом',
      group: 'Инфраструктура',
    ),
    PermissionInfo(
      code: 'catalogs.manage',
      title: 'Управление справочниками',
      group: 'Инфраструктура',
    ),
    PermissionInfo(
      code: 'services.catalog.view',
      title: 'Просмотр каталога услуг',
      group: 'Услуги',
    ),
    PermissionInfo(
      code: 'services.catalog.manage',
      title: 'Управление каталогом услуг',
      group: 'Услуги',
    ),
    PermissionInfo(
      code: 'services.purchases.view',
      title: 'Просмотр оформленных услуг',
      group: 'Услуги',
    ),
    PermissionInfo(
      code: 'services.purchases.create',
      title: 'Оформление услуг',
      group: 'Услуги',
    ),
    PermissionInfo(
      code: 'services.purchases.manage',
      title: 'Управление оформленными услугами',
      group: 'Услуги',
    ),
    PermissionInfo(
      code: 'services.staff',
      title: 'Кабинет услуг для сотрудника',
      group: 'Услуги',
    ),
    PermissionInfo(
      code: 'audit.view',
      title: 'Просмотр аудита',
      group: 'Аудит и аналитика',
    ),
    PermissionInfo(
      code: 'analytics.manage',
      title: 'Управление аналитикой',
      group: 'Аудит и аналитика',
    ),
  ];

  static final Set<String> codes =
      all.map((permission) => permission.code).toSet();

  static final Map<String, PermissionInfo> byCode = {
    for (final permission in all) permission.code: permission,
  };

  /// Группы в порядке первого появления.
  static List<String> get groups {
    final result = <String>[];
    for (final permission in all) {
      if (!result.contains(permission.group)) {
        result.add(permission.group);
      }
    }
    return result;
  }
}

/// Роли, которые участвуют в матрице.
abstract final class RoleCatalog {
  static const List<RoleInfo> all = [
    RoleInfo(name: 'admin', title: 'Администратор'),
    RoleInfo(name: 'manager', title: 'Менеджер'),
    RoleInfo(name: 'trainer', title: 'Тренер'),
    RoleInfo(name: 'instructor', title: 'Инструктор'),
    RoleInfo(name: 'executor', title: 'Исполнитель услуг'),
    RoleInfo(name: 'client', title: 'Клиент'),
  ];

  static final Set<String> names =
      all.map((role) => role.name).toSet();

  static String titleFor(String name) {
    for (final role in all) {
      if (role.name == name) return role.title;
    }
    return name;
  }
}
