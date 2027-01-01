/// Карта «маршрут → сущность» для проверки прав.
///
/// Роутер не дублирует право в каждой строке: слой middleware определяет
/// сущность по пути и действие по методу. Если маршрут не описан, доступ
/// остаётся только администратору — безопасное поведение по умолчанию.
///
/// Порядок правил не важен: выбирается самое длинное совпадение, поэтому
/// `/api/users/<id>/permissions` уходит в «Права доступа», а не в
/// «Пользователи».
library;

import 'package:fitman_backend/security/resource_catalog.dart';
import 'package:shelf/shelf.dart';

class ResourceRouteRule {
  const ResourceRouteRule(this.pattern, this.resource);

  /// Сегменты пути; `*` совпадает с одним любым сегментом.
  final List<String> pattern;
  final String resource;

  bool matches(List<String> segments) {
    if (segments.length < pattern.length) return false;
    for (var i = 0; i < pattern.length; i++) {
      if (pattern[i] != '*' && pattern[i] != segments[i]) return false;
    }
    return true;
  }
}

/// Правила упорядочены от частного к общему при поиске.
abstract final class ResourceRoutePolicy {
  static const List<ResourceRouteRule> rules = [
    // Более частные маршруты пользователей.
    ResourceRouteRule(['api', 'users', '*', 'permissions'], 'permissions'),
    ResourceRouteRule(['api', 'users', '*', 'roles'], 'roles'),

    // Система.
    ResourceRouteRule(['api', 'permissions'], 'permissions'),
    ResourceRouteRule(['api', 'users'], 'users'),
    ResourceRouteRule(['api', 'roles'], 'roles'),
    ResourceRouteRule(['api', 'audit'], 'audit'),
    // Импорт/экспорт основных таблиц — только администратор.
    ResourceRouteRule(['api', 'data-exchange'], 'data_exchange'),
    // Интеграция с 1С: все административные методы, кроме отдельно
    // авторизуемого /inbound, требуют право integration_1c.
    ResourceRouteRule(['api', 'integrations', '1c'], 'integration_1c'),
    // Внешние каналы уведомлений: настройки, шаблоны, журнал и кампании.
    // Личные /preferences и /devices сюда не попадают и проверяются как
    // данные текущего пользователя.
    ResourceRouteRule([
      'api',
      'notifications',
      'channels',
    ], 'notification_channels'),
    ResourceRouteRule([
      'api',
      'notifications',
      'templates',
    ], 'notification_channels'),
    ResourceRouteRule([
      'api',
      'notifications',
      'deliveries',
    ], 'notification_channels'),
    ResourceRouteRule([
      'api',
      'notifications',
      'campaigns',
    ], 'notification_channels'),
    ResourceRouteRule([
      'api',
      'notifications',
      'role-defaults',
    ], 'notification_channels'),
    ResourceRouteRule(['api', 'employees'], 'competencies'),
    ResourceRouteRule(['api', 'admin', 'leads'], 'catalog.leads'),

    // Каталоги.
    ResourceRouteRule([
      'api',
      'catalogs',
      'goals-training',
    ], 'catalog.goals_training'),
    ResourceRouteRule([
      'api',
      'catalogs',
      'levels-training',
    ], 'catalog.levels_training'),
    ResourceRouteRule(['api', 'training', 'plans'], 'catalog.training_plans'),
    ResourceRouteRule(['api', 'training', 'exercises'], 'catalog.exercises'),
    ResourceRouteRule(['api', 'work-schedules'], 'catalog.work_schedule'),
    ResourceRouteRule([
      'api',
      'catalog',
      'goals-training',
    ], 'catalog.goals_training'),
    ResourceRouteRule([
      'api',
      'catalog',
      'levels-training',
    ], 'catalog.levels_training'),
    ResourceRouteRule([
      'api',
      'catalog',
      'exercise-kinds',
    ], 'catalog.exercise_kinds'),
    ResourceRouteRule([
      'api',
      'catalog',
      'exercise-types',
    ], 'catalog.exercise_types'),
    ResourceRouteRule(['api', 'catalog', 'exercises'], 'catalog.exercises'),
    ResourceRouteRule([
      'api',
      'catalog',
      'exercise-sets',
    ], 'catalog.exercise_sets'),
    ResourceRouteRule([
      'api',
      'catalog',
      'training-plans',
    ], 'catalog.training_plans'),
    ResourceRouteRule([
      'api',
      'catalog',
      'duty-schedule',
    ], 'catalog.duty_schedule'),
    ResourceRouteRule([
      'api',
      'catalog',
      'qualifications',
    ], 'catalog.qualifications'),
    ResourceRouteRule(['api', 'catalog', 'club-cards'], 'catalog.club_cards'),

    // Группы и расписание.
    ResourceRouteRule(['api', 'training_group_types'], 'training_groups'),
    // Объявления — отдельная сущность прав: тренер/инструктор группы могут
    // публиковать их, хотя саму группу редактировать не могут.
    ResourceRouteRule([
      'api',
      'training_groups',
      '*',
      'announcements',
      '*',
      'hide',
    ], 'group_announcements'),
    ResourceRouteRule([
      'api',
      'training_groups',
      '*',
      'announcements',
    ], 'group_announcements'),
    ResourceRouteRule([
      'api',
      'training_groups',
      '*',
      'photos',
      'remove',
    ], 'group_photos'),
    ResourceRouteRule([
      'api',
      'training_groups',
      '*',
      'photos',
    ], 'group_photos'),
    ResourceRouteRule(['api', 'training_groups'], 'training_groups'),
    ResourceRouteRule(['api', 'analytic_groups'], 'analytic_groups'),
    ResourceRouteRule(['api', 'partner_companies'], 'analytic_groups'),
    ResourceRouteRule(['api', 'corporate_slot_bookings'], 'analytic_groups'),
    ResourceRouteRule(['api', 'group_schedules'], 'group_schedules'),
    ResourceRouteRule(['api', 'schedule'], 'schedule'),
    ResourceRouteRule(['api', 'auto-schedule'], 'training_slots'),
    ResourceRouteRule(['api', 'timesheets'], 'timesheets'),
    // Коллекция отчёта: GET — просмотр, POST — создание (пересчёт снимка).
    ResourceRouteRule(['api', 'reports', 'trainer-load'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'client-dynamics'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'client_dynamics'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'client-progress'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'client_progress'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'lesson-stats'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'lesson_stats'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'revenue'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'room-load'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'room_load'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'payroll'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'equipment-usage'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'equipment_usage'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'maintenance'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'club-card-sales'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'service-sales'], 'reports'),
    ResourceRouteRule(['api', 'reports', 'group-activity'], 'reports'),
    ResourceRouteRule(['api', 'reports'], 'reports'),
    ResourceRouteRule(['api', 'training-slots'], 'training_slots'),
    ResourceRouteRule(['api', 'lessons'], 'training_slots'),
    ResourceRouteRule(['api', 'center-closures'], 'catalog.work_schedule'),
    ResourceRouteRule(['api', 'room-closures'], 'catalog.work_schedule'),
    ResourceRouteRule(['api', 'appointments'], 'appointments'),

    // Коммуникации.
    ResourceRouteRule(['api', 'chats'], 'chats'),
    ResourceRouteRule(['api', 'chat'], 'chats'),

    // Инфраструктура.
    ResourceRouteRule([
      'api',
      'rooms',
      '*',
      'inventory',
      'checks',
    ], 'inventory_checks'),
    ResourceRouteRule([
      'api',
      'rooms',
      '*',
      'zones',
      '*',
      'inventory',
      'checks',
    ], 'inventory_checks'),
    ResourceRouteRule(['api', 'rooms'], 'rooms'),
    ResourceRouteRule(['api', 'buildings'], 'buildings'),
    ResourceRouteRule(['api', 'equipment'], 'equipment'),
    ResourceRouteRule(['api', 'bookings', 'equipment'], 'equipment'),
    ResourceRouteRule(['api', 'maintenance'], 'maintenance'),
    ResourceRouteRule(['api', 'support-staff'], 'support_staff'),

    // Услуги.
    ResourceRouteRule(['api', 'services'], 'services'),
    ResourceRouteRule(['api', 'service-purchases'], 'service_purchases'),
    // Клубные карты: общий список, действия, QR и проверка токена.
    ResourceRouteRule(['api', 'club-cards'], 'client_club_cards'),

    // Клиенты и связи сотрудников.
    ResourceRouteRule(['api', 'admin', 'clients'], 'anthropometry'),
    ResourceRouteRule([
      'api',
      'client',
      'calorie-tracking',
    ], 'calorie_tracking'),
    ResourceRouteRule(['api', 'clients', '*', 'preferences'], 'clients'),
    ResourceRouteRule(['api', 'clients', '*', 'services'], 'service_purchases'),
    ResourceRouteRule(['api', 'manager', 'clients'], 'clients'),
    ResourceRouteRule(['api', 'manager', 'instructors'], 'staff'),
    ResourceRouteRule(['api', 'manager', 'trainers'], 'staff'),
    ResourceRouteRule(['api', 'managers', '*', 'clients'], 'clients'),
    ResourceRouteRule(['api', 'managers', '*', 'instructors'], 'staff'),
    ResourceRouteRule(['api', 'managers', '*', 'trainers'], 'staff'),
    ResourceRouteRule(['api', 'instructor', 'clients'], 'clients'),
    ResourceRouteRule(['api', 'instructor', 'trainers'], 'staff'),
    ResourceRouteRule(['api', 'instructor', 'manager'], 'staff'),
    ResourceRouteRule(['api', 'instructors', '*', 'clients'], 'clients'),
    ResourceRouteRule(['api', 'instructors', '*', 'trainers'], 'staff'),
    ResourceRouteRule(['api', 'instructors', '*', 'manager'], 'staff'),
  ];

  /// Сущность маршрута и остаток пути после её префикса.
  static ({String resource, int remaining})? match(List<String> segments) {
    ResourceRouteRule? best;
    for (final rule in rules) {
      if (!rule.matches(segments)) continue;
      if (best == null || rule.pattern.length > best.pattern.length) {
        best = rule;
      }
    }
    if (best == null) return null;
    return (
      resource: best.resource,
      remaining: segments.length - best.pattern.length,
    );
  }
}

/// Действие по методу и остатку пути.
///
/// `POST` в коллекцию — создание, `POST` к элементу — изменение,
/// `DELETE` и `/archive`, `/unarchive`, `/restore` — архивирование.
ResourceAction actionFor(String method, String lastSegment, int remaining) {
  final verb = method.toUpperCase();
  if (verb == 'GET' || verb == 'HEAD' || verb == 'OPTIONS') {
    return ResourceAction.view;
  }
  if (verb == 'DELETE') return ResourceAction.archive;

  final segment = lastSegment.toLowerCase();
  if (const {'archive', 'unarchive', 'restore', 'delete'}.contains(segment)) {
    return ResourceAction.archive;
  }
  // Скрытие и удаление вложения — изменение записи, а не создание.
  if (segment == 'hide' || segment == 'remove') {
    return ResourceAction.edit;
  }
  // Проверка QR — чтение состояния карты, а не изменение.
  if (segment == 'validate') {
    return ResourceAction.view;
  }
  // Клонирование создаёт новую запись, поэтому требует права создания.
  if (segment == 'clone') {
    return ResourceAction.create;
  }
  if (verb == 'POST') {
    const collectionActions = {'private', 'group'};
    if (remaining == 0 || collectionActions.contains(segment)) {
      return ResourceAction.create;
    }
    return ResourceAction.edit;
  }
  return ResourceAction.edit;
}

/// Действие для запроса; `null`, если маршрут не описан.
///
/// Путь берётся из `requestedUri`, а не из `request.url`: у вложенных
/// маршрутов после `Router.mount` в `url` остаётся только хвост пути
/// (`/`, `/<id>`), и проверка прав ошибочно считала маршрут неизвестным.
/// Из-за этого, например, тренер получал `403` на `/api/training_groups`.
({String resource, ResourceAction action})? resolveRequest(Request request) {
  final segments = request.requestedUri.pathSegments;
  final matched = ResourceRoutePolicy.match(segments);
  if (matched == null) return null;
  final last = segments.isEmpty ? '' : segments.last;
  return (
    resource: matched.resource,
    action: actionFor(request.method, last, matched.remaining),
  );
}
