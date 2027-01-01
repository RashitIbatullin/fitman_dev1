/// Сущности, на которые выдаются права, и действия над ними.
///
/// Один ресурс — одна строка матрицы, развёрнутая в четыре права:
/// просмотр, создание, изменение, архивирование. Код права собирается
/// как `<код ресурса>.<действие>`, поэтому маршрут, middleware и экран
/// администратора говорят на одном языке и не расходятся.
///
/// Каталоги идут отдельной группой «Каталоги»: право на расписание
/// работы центра больше не тянет за собой остальные справочники.
enum ResourceAction {
  view('просмотр'),
  create('создание'),
  edit('изменение'),
  archive('архивирование');

  const ResourceAction(this.title);

  /// Подпись для матрицы: «Клиенты — просмотр».
  final String title;
}

/// Описание сущности для матрицы прав.
class ResourceInfo {
  const ResourceInfo({
    required this.code,
    required this.title,
    required this.group,
  });

  /// Префикс кодов прав, например `clients` или `catalog.work_schedule`.
  final String code;

  /// Русское название сущности для экрана.
  final String title;

  /// Группа матрицы: «Система», «Клиенты», «Расписание» и т. д.
  final String group;

  /// Каталог — справочник, а не операционная сущность.
  ///
  /// На экране такие строки помечаются, но живут в своём разделе:
  /// «Расписание работы центра» — в «Системе», упражнения — в «Расписании».
  bool get isCatalog => code.startsWith('catalog.');

  String permission(ResourceAction action) => '$code.${action.name}';

  /// Все четыре права сущности в порядке действий.
  List<String> get permissions => [
    for (final action in ResourceAction.values) permission(action),
  ];
}

/// Справочник сущностей. Порядок задаёт порядок строк на экране.
abstract final class ResourceCatalog {
  static const List<ResourceInfo> all = [
    // Система и доступ.
    ResourceInfo(code: 'permissions', title: 'Права доступа', group: 'Система'),
    ResourceInfo(code: 'audit', title: 'Аудит', group: 'Система'),
    ResourceInfo(code: 'users', title: 'Пользователи', group: 'Система'),
    ResourceInfo(code: 'roles', title: 'Роли', group: 'Система'),
    ResourceInfo(
      code: 'integration_1c',
      title: 'Интеграция с 1С',
      group: 'Система',
    ),
    ResourceInfo(
      code: 'notification_channels',
      title: 'Каналы уведомлений',
      group: 'Система',
    ),
    ResourceInfo(
      code: 'data_exchange',
      title: 'Импорт и экспорт данных',
      group: 'Система',
    ),
    ResourceInfo(
      code: 'catalog.work_schedule',
      title: 'Расписание работы центра',
      group: 'Система',
    ),
    ResourceInfo(
      code: 'catalog.duty_schedule',
      title: 'Дежурства сотрудников',
      group: 'Система',
    ),

    // Клиенты.
    ResourceInfo(code: 'clients', title: 'Клиенты', group: 'Клиенты'),
    ResourceInfo(
      code: 'anthropometry',
      title: 'Антропометрия клиентов',
      group: 'Клиенты',
    ),
    ResourceInfo(
      code: 'calorie_tracking',
      title: 'Учёт калорий',
      group: 'Клиенты',
    ),
    ResourceInfo(
      code: 'catalog.goals_training',
      title: 'Цели тренировок',
      group: 'Клиенты',
    ),
    ResourceInfo(
      code: 'catalog.levels_training',
      title: 'Уровни фитнес-подготовки',
      group: 'Клиенты',
    ),
    ResourceInfo(
      code: 'catalog.leads',
      title: 'Заявки (лид-менеджмент)',
      group: 'Клиенты',
    ),

    // Сотрудники.
    ResourceInfo(code: 'staff', title: 'Сотрудники', group: 'Сотрудники'),
    ResourceInfo(code: 'timesheets', title: 'Табели', group: 'Сотрудники'),
    ResourceInfo(code: 'reports', title: 'Отчёты', group: 'Аналитика'),
    ResourceInfo(
      code: 'competencies',
      title: 'Компетенции сотрудников',
      group: 'Сотрудники',
    ),
    ResourceInfo(
      code: 'catalog.qualifications',
      title: 'Квалификации',
      group: 'Сотрудники',
    ),

    // Группы.
    ResourceInfo(
      code: 'training_groups',
      title: 'Группы тренинга',
      group: 'Группы',
    ),
    ResourceInfo(
      code: 'group_announcements',
      title: 'Объявления групп',
      group: 'Группы',
    ),
    ResourceInfo(
      code: 'group_photos',
      title: 'Фотографии групп',
      group: 'Группы',
    ),
    ResourceInfo(
      code: 'analytic_groups',
      title: 'Группы анализа',
      group: 'Группы',
    ),
    ResourceInfo(
      code: 'group_schedules',
      title: 'Расписание групп',
      group: 'Группы',
    ),

    // Расписание занятий.
    ResourceInfo(code: 'schedule', title: 'Занятия', group: 'Расписание'),
    ResourceInfo(
      code: 'training_slots',
      title: 'Слоты расписания',
      group: 'Расписание',
    ),
    ResourceInfo(
      code: 'appointments',
      title: 'Записи на занятия',
      group: 'Расписание',
    ),
    ResourceInfo(
      code: 'catalog.exercise_kinds',
      title: 'Виды упражнений',
      group: 'Упражнения',
    ),
    ResourceInfo(
      code: 'catalog.exercise_types',
      title: 'Типы упражнений',
      group: 'Упражнения',
    ),
    ResourceInfo(
      code: 'catalog.exercises',
      title: 'Упражнения',
      group: 'Упражнения',
    ),
    ResourceInfo(
      code: 'catalog.exercise_sets',
      title: 'Наборы упражнений',
      group: 'Упражнения',
    ),
    ResourceInfo(
      code: 'catalog.training_plans',
      title: 'Планы тренировок',
      group: 'Упражнения',
    ),

    // Инфраструктура.
    ResourceInfo(code: 'rooms', title: 'Помещения', group: 'Инфраструктура'),
    ResourceInfo(
      code: 'inventory_checks',
      title: 'Проверки инвентаря',
      group: 'Инфраструктура',
    ),
    ResourceInfo(code: 'buildings', title: 'Здания', group: 'Инфраструктура'),
    ResourceInfo(
      code: 'equipment',
      title: 'Оборудование',
      group: 'Инфраструктура',
    ),
    ResourceInfo(
      code: 'maintenance',
      title: 'ТО оборудования',
      group: 'Инфраструктура',
    ),
    ResourceInfo(
      code: 'support_staff',
      title: 'Вспомогательный персонал',
      group: 'Инфраструктура',
    ),

    // Услуги.
    ResourceInfo(code: 'services', title: 'Каталог услуг', group: 'Услуги'),
    ResourceInfo(
      code: 'service_purchases',
      title: 'Оформленные услуги',
      group: 'Услуги',
    ),
    ResourceInfo(
      code: 'catalog.club_cards',
      title: 'Виды клубных карт',
      group: 'Услуги',
    ),
    ResourceInfo(
      code: 'client_club_cards',
      title: 'Клубные карты клиентов',
      group: 'Услуги',
    ),

    // Коммуникации.
    ResourceInfo(code: 'chats', title: 'Чаты', group: 'Коммуникации'),
  ];

  static final Map<String, ResourceInfo> byCode = {
    for (final resource in all) resource.code: resource,
  };

  /// Все коды прав: 4 действия на каждую сущность.
  static final Set<String> permissionCodes = {
    for (final resource in all) ...resource.permissions,
  };

  /// Группы в порядке первого появления — как на экране.
  static List<String> get groups {
    final result = <String>[];
    for (final resource in all) {
      if (!result.contains(resource.group)) {
        result.add(resource.group);
      }
    }
    return result;
  }

  /// Разбирает код права на сущность и действие.
  static ({ResourceInfo resource, ResourceAction action})? parse(
    String permission,
  ) {
    final dot = permission.lastIndexOf('.');
    if (dot <= 0) return null;
    final resource = byCode[permission.substring(0, dot)];
    if (resource == null) return null;
    final actionName = permission.substring(dot + 1);
    for (final action in ResourceAction.values) {
      if (action.name == actionName) {
        return (resource: resource, action: action);
      }
    }
    return null;
  }
}
