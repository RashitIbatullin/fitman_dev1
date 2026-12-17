import 'package:equatable/equatable.dart';
import 'package:fitman_common/custom/custom_date_time_converter.dart';
import 'package:fitman_common/modules/public_info/public_schedule.model.dart';
import 'package:json_annotation/json_annotation.dart';

part 'admin_dashboard.model.g.dart';

/// Сводка для стартового экрана администратора.
@JsonSerializable()
class AdminDashboardSummary extends Equatable {
  @CustomDateTimeConverter()
  final DateTime generatedAt;
  final String centerTimezone;
  final AdminDashboardCenter center;
  final AdminDashboardClients clients;
  final AdminDashboardStaff staff;
  final AdminDashboardGroups groups;
  final AdminDashboardSlots slots;
  final AdminDashboardLessons lessons;
  final AdminDashboardLeads leads;
  final AdminDashboardClubCards clubCards;
  final AdminDashboardEquipment equipment;
  final AdminDashboardMaintenance maintenance;
  final AdminDashboardClosures closures;
  final List<AdminDashboardAuditItem> recentAudit;

  const AdminDashboardSummary({
    required this.generatedAt,
    required this.centerTimezone,
    required this.center,
    required this.clients,
    required this.staff,
    required this.groups,
    required this.slots,
    required this.lessons,
    required this.leads,
    required this.clubCards,
    required this.equipment,
    required this.maintenance,
    required this.closures,
    this.recentAudit = const [],
  });

  factory AdminDashboardSummary.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardSummaryFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardSummaryToJson(this);

  @override
  List<Object?> get props => [
    generatedAt,
    centerTimezone,
    center,
    clients,
    staff,
    groups,
    slots,
    lessons,
    leads,
    clubCards,
    equipment,
    maintenance,
    closures,
    recentAudit,
  ];
}

/// Состояние центра и текущая загрузка.
@JsonSerializable()
class AdminDashboardCenter extends Equatable {
  final bool isOpen;
  final String statusText;
  final int loadPercent;

  const AdminDashboardCenter({
    required this.isOpen,
    required this.statusText,
    required this.loadPercent,
  });

  factory AdminDashboardCenter.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardCenterFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardCenterToJson(this);

  @override
  List<Object?> get props => [isOpen, statusText, loadPercent];
}

/// Клиенты: активные и новые за текущий месяц.
@JsonSerializable()
class AdminDashboardClients extends Equatable {
  final int activeCount;
  final int newThisMonth;

  const AdminDashboardClients({
    required this.activeCount,
    required this.newThisMonth,
  });

  factory AdminDashboardClients.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardClientsFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardClientsToJson(this);

  @override
  List<Object?> get props => [activeCount, newThisMonth];
}

/// Сотрудники.
@JsonSerializable()
class AdminDashboardStaff extends Equatable {
  final int activeCount;

  const AdminDashboardStaff({required this.activeCount});

  factory AdminDashboardStaff.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardStaffFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardStaffToJson(this);

  @override
  List<Object?> get props => [activeCount];
}

/// Группы тренинга.
@JsonSerializable()
class AdminDashboardGroups extends Equatable {
  final int activeCount;

  const AdminDashboardGroups({required this.activeCount});

  factory AdminDashboardGroups.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardGroupsFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardGroupsToJson(this);

  @override
  List<Object?> get props => [activeCount];
}

/// Активные слоты расписания.
@JsonSerializable()
class AdminDashboardSlots extends Equatable {
  final int activeCount;

  const AdminDashboardSlots({required this.activeCount});

  factory AdminDashboardSlots.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardSlotsFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardSlotsToJson(this);

  @override
  List<Object?> get props => [activeCount];
}

/// Занятия на сегодня и ближайшие из них.
@JsonSerializable()
class AdminDashboardLessons extends Equatable {
  final int todayCount;
  final List<PublicScheduleLesson> upcoming;

  const AdminDashboardLessons({
    required this.todayCount,
    this.upcoming = const [],
  });

  factory AdminDashboardLessons.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardLessonsFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardLessonsToJson(this);

  @override
  List<Object?> get props => [todayCount, upcoming];
}

/// Заявки на пробное.
@JsonSerializable()
class AdminDashboardLeads extends Equatable {
  final int newCount;

  const AdminDashboardLeads({required this.newCount});

  factory AdminDashboardLeads.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardLeadsFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardLeadsToJson(this);

  @override
  List<Object?> get props => [newCount];
}

/// Клубные карты: активные, с долгом и истекающие в ближайшие 7 дней.
@JsonSerializable()
class AdminDashboardClubCards extends Equatable {
  final int activeCount;
  final int debtCount;
  final int expiringSoonCount;

  const AdminDashboardClubCards({
    required this.activeCount,
    required this.debtCount,
    required this.expiringSoonCount,
  });

  factory AdminDashboardClubCards.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardClubCardsFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardClubCardsToJson(this);

  @override
  List<Object?> get props => [activeCount, debtCount, expiringSoonCount];
}

/// Оборудование центра.
@JsonSerializable()
class AdminDashboardEquipment extends Equatable {
  final int activeCount;

  const AdminDashboardEquipment({required this.activeCount});

  factory AdminDashboardEquipment.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardEquipmentFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardEquipmentToJson(this);

  @override
  List<Object?> get props => [activeCount];
}

/// Заявки на техническое обслуживание в работе.
@JsonSerializable()
class AdminDashboardMaintenance extends Equatable {
  final int openCount;

  const AdminDashboardMaintenance({required this.openCount});

  factory AdminDashboardMaintenance.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardMaintenanceFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardMaintenanceToJson(this);

  @override
  List<Object?> get props => [openCount];
}

/// Ближайшие закрытия центра.
@JsonSerializable()
class AdminDashboardClosures extends Equatable {
  final int upcomingCount;
  final AdminDashboardClosure? nearest;

  const AdminDashboardClosures({
    required this.upcomingCount,
    this.nearest,
  });

  factory AdminDashboardClosures.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardClosuresFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardClosuresToJson(this);

  @override
  List<Object?> get props => [upcomingCount, nearest];
}

@JsonSerializable()
class AdminDashboardClosure extends Equatable {
  final String title;

  @CustomDateTimeConverter()
  final DateTime startsAt;

  @NullableCustomDateTimeConverter()
  final DateTime? endsAt;

  const AdminDashboardClosure({
    required this.title,
    required this.startsAt,
    this.endsAt,
  });

  factory AdminDashboardClosure.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardClosureFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardClosureToJson(this);

  @override
  List<Object?> get props => [title, startsAt, endsAt];
}

/// Последнее действие из журнала аудита.
@JsonSerializable()
class AdminDashboardAuditItem extends Equatable {
  final String id;
  final String tableName;
  final String action;
  final String? rowLabel;
  final String? changedByName;
  final String? reason;

  @CustomDateTimeConverter()
  final DateTime changedAt;

  const AdminDashboardAuditItem({
    required this.id,
    required this.tableName,
    required this.action,
    required this.changedAt,
    this.rowLabel,
    this.changedByName,
    this.reason,
  });

  factory AdminDashboardAuditItem.fromJson(Map<String, dynamic> json) =>
      _$AdminDashboardAuditItemFromJson(json);

  Map<String, dynamic> toJson() => _$AdminDashboardAuditItemToJson(this);

  @override
  List<Object?> get props => [
    id,
    tableName,
    action,
    rowLabel,
    changedByName,
    reason,
    changedAt,
  ];
}
