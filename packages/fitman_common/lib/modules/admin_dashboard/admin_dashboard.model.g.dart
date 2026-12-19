// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'admin_dashboard.model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AdminDashboardSummary _$AdminDashboardSummaryFromJson(
  Map<String, dynamic> json,
) => AdminDashboardSummary(
  generatedAt: const CustomDateTimeConverter().fromJson(
    json['generated_at'] as Object,
  ),
  centerTimezone: json['center_timezone'] as String,
  center: AdminDashboardCenter.fromJson(json['center'] as Map<String, dynamic>),
  clients: AdminDashboardClients.fromJson(
    json['clients'] as Map<String, dynamic>,
  ),
  staff: AdminDashboardStaff.fromJson(json['staff'] as Map<String, dynamic>),
  groups: AdminDashboardGroups.fromJson(json['groups'] as Map<String, dynamic>),
  slots: AdminDashboardSlots.fromJson(json['slots'] as Map<String, dynamic>),
  lessons: AdminDashboardLessons.fromJson(
    json['lessons'] as Map<String, dynamic>,
  ),
  leads: AdminDashboardLeads.fromJson(json['leads'] as Map<String, dynamic>),
  clubCards: AdminDashboardClubCards.fromJson(
    json['club_cards'] as Map<String, dynamic>,
  ),
  equipment: AdminDashboardEquipment.fromJson(
    json['equipment'] as Map<String, dynamic>,
  ),
  maintenance: AdminDashboardMaintenance.fromJson(
    json['maintenance'] as Map<String, dynamic>,
  ),
  closures: AdminDashboardClosures.fromJson(
    json['closures'] as Map<String, dynamic>,
  ),
  recentAudit:
      (json['recent_audit'] as List<dynamic>?)
          ?.map(
            (e) => AdminDashboardAuditItem.fromJson(e as Map<String, dynamic>),
          )
          .toList() ??
      const [],
);

Map<String, dynamic> _$AdminDashboardSummaryToJson(
  AdminDashboardSummary instance,
) => <String, dynamic>{
  'generated_at': const CustomDateTimeConverter().toJson(instance.generatedAt),
  'center_timezone': instance.centerTimezone,
  'center': instance.center,
  'clients': instance.clients,
  'staff': instance.staff,
  'groups': instance.groups,
  'slots': instance.slots,
  'lessons': instance.lessons,
  'leads': instance.leads,
  'club_cards': instance.clubCards,
  'equipment': instance.equipment,
  'maintenance': instance.maintenance,
  'closures': instance.closures,
  'recent_audit': instance.recentAudit,
};

AdminDashboardCenter _$AdminDashboardCenterFromJson(
  Map<String, dynamic> json,
) => AdminDashboardCenter(
  isOpen: json['is_open'] as bool,
  statusText: json['status_text'] as String,
  loadPercent: (json['load_percent'] as num).toInt(),
);

Map<String, dynamic> _$AdminDashboardCenterToJson(
  AdminDashboardCenter instance,
) => <String, dynamic>{
  'is_open': instance.isOpen,
  'status_text': instance.statusText,
  'load_percent': instance.loadPercent,
};

AdminDashboardClients _$AdminDashboardClientsFromJson(
  Map<String, dynamic> json,
) => AdminDashboardClients(
  activeCount: (json['active_count'] as num).toInt(),
  newThisMonth: (json['new_this_month'] as num).toInt(),
);

Map<String, dynamic> _$AdminDashboardClientsToJson(
  AdminDashboardClients instance,
) => <String, dynamic>{
  'active_count': instance.activeCount,
  'new_this_month': instance.newThisMonth,
};

AdminDashboardStaff _$AdminDashboardStaffFromJson(Map<String, dynamic> json) =>
    AdminDashboardStaff(activeCount: (json['active_count'] as num).toInt());

Map<String, dynamic> _$AdminDashboardStaffToJson(
  AdminDashboardStaff instance,
) => <String, dynamic>{'active_count': instance.activeCount};

AdminDashboardGroups _$AdminDashboardGroupsFromJson(
  Map<String, dynamic> json,
) => AdminDashboardGroups(activeCount: (json['active_count'] as num).toInt());

Map<String, dynamic> _$AdminDashboardGroupsToJson(
  AdminDashboardGroups instance,
) => <String, dynamic>{'active_count': instance.activeCount};

AdminDashboardSlots _$AdminDashboardSlotsFromJson(Map<String, dynamic> json) =>
    AdminDashboardSlots(activeCount: (json['active_count'] as num).toInt());

Map<String, dynamic> _$AdminDashboardSlotsToJson(
  AdminDashboardSlots instance,
) => <String, dynamic>{'active_count': instance.activeCount};

AdminDashboardLessons _$AdminDashboardLessonsFromJson(
  Map<String, dynamic> json,
) => AdminDashboardLessons(
  todayCount: (json['today_count'] as num).toInt(),
  upcoming:
      (json['upcoming'] as List<dynamic>?)
          ?.map((e) => PublicScheduleLesson.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const [],
);

Map<String, dynamic> _$AdminDashboardLessonsToJson(
  AdminDashboardLessons instance,
) => <String, dynamic>{
  'today_count': instance.todayCount,
  'upcoming': instance.upcoming,
};

AdminDashboardLeads _$AdminDashboardLeadsFromJson(Map<String, dynamic> json) =>
    AdminDashboardLeads(newCount: (json['new_count'] as num).toInt());

Map<String, dynamic> _$AdminDashboardLeadsToJson(
  AdminDashboardLeads instance,
) => <String, dynamic>{'new_count': instance.newCount};

AdminDashboardClubCards _$AdminDashboardClubCardsFromJson(
  Map<String, dynamic> json,
) => AdminDashboardClubCards(
  activeCount: (json['active_count'] as num).toInt(),
  debtCount: (json['debt_count'] as num).toInt(),
  expiringSoonCount: (json['expiring_soon_count'] as num).toInt(),
);

Map<String, dynamic> _$AdminDashboardClubCardsToJson(
  AdminDashboardClubCards instance,
) => <String, dynamic>{
  'active_count': instance.activeCount,
  'debt_count': instance.debtCount,
  'expiring_soon_count': instance.expiringSoonCount,
};

AdminDashboardEquipment _$AdminDashboardEquipmentFromJson(
  Map<String, dynamic> json,
) =>
    AdminDashboardEquipment(activeCount: (json['active_count'] as num).toInt());

Map<String, dynamic> _$AdminDashboardEquipmentToJson(
  AdminDashboardEquipment instance,
) => <String, dynamic>{'active_count': instance.activeCount};

AdminDashboardMaintenance _$AdminDashboardMaintenanceFromJson(
  Map<String, dynamic> json,
) => AdminDashboardMaintenance(openCount: (json['open_count'] as num).toInt());

Map<String, dynamic> _$AdminDashboardMaintenanceToJson(
  AdminDashboardMaintenance instance,
) => <String, dynamic>{'open_count': instance.openCount};

AdminDashboardClosures _$AdminDashboardClosuresFromJson(
  Map<String, dynamic> json,
) => AdminDashboardClosures(
  upcomingCount: (json['upcoming_count'] as num).toInt(),
  nearest: json['nearest'] == null
      ? null
      : AdminDashboardClosure.fromJson(json['nearest'] as Map<String, dynamic>),
);

Map<String, dynamic> _$AdminDashboardClosuresToJson(
  AdminDashboardClosures instance,
) => <String, dynamic>{
  'upcoming_count': instance.upcomingCount,
  'nearest': instance.nearest,
};

AdminDashboardClosure _$AdminDashboardClosureFromJson(
  Map<String, dynamic> json,
) => AdminDashboardClosure(
  title: json['title'] as String,
  startsAt: const CustomDateTimeConverter().fromJson(
    json['starts_at'] as Object,
  ),
  endsAt: const NullableCustomDateTimeConverter().fromJson(json['ends_at']),
);

Map<String, dynamic> _$AdminDashboardClosureToJson(
  AdminDashboardClosure instance,
) => <String, dynamic>{
  'title': instance.title,
  'starts_at': const CustomDateTimeConverter().toJson(instance.startsAt),
  'ends_at': const NullableCustomDateTimeConverter().toJson(instance.endsAt),
};

AdminDashboardAuditItem _$AdminDashboardAuditItemFromJson(
  Map<String, dynamic> json,
) => AdminDashboardAuditItem(
  id: json['id'] as String,
  tableName: json['table_name'] as String,
  action: json['action'] as String,
  changedAt: const CustomDateTimeConverter().fromJson(
    json['changed_at'] as Object,
  ),
  rowLabel: json['row_label'] as String?,
  changedByName: json['changed_by_name'] as String?,
  reason: json['reason'] as String?,
);

Map<String, dynamic> _$AdminDashboardAuditItemToJson(
  AdminDashboardAuditItem instance,
) => <String, dynamic>{
  'id': instance.id,
  'table_name': instance.tableName,
  'action': instance.action,
  'row_label': instance.rowLabel,
  'changed_by_name': instance.changedByName,
  'reason': instance.reason,
  'changed_at': const CustomDateTimeConverter().toJson(instance.changedAt),
};
