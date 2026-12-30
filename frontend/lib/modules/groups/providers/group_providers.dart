import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:fitman_common/modules/groups/training_group_type.model.dart';
import 'package:fitman_common/modules/groups/training_group_replacement_employee.model.dart';
import 'package:fitman_common/modules/groups/group_schedule.model.dart';
import 'package:equatable/equatable.dart';
import 'package:fitman_common/fitman_common.dart';

part 'group_providers.g.dart';

// --- Analytic Groups ---

class AnalyticGroupFilter extends Equatable {
  final String searchQuery;
  final bool? isArchived;

  const AnalyticGroupFilter({this.searchQuery = '', this.isArchived});

  @override
  List<Object?> get props => [searchQuery, isArchived];
}

@Riverpod(keepAlive: true)
class AnalyticGroups extends _$AnalyticGroups {
  @override
  Future<List<AnalyticGroup>> build({
    String searchQuery = '',
    bool? isArchived,
  }) async {
    final allGroups = await ApiService.getAllAnalyticGroups(
      isArchived: isArchived,
    );
    final filteredGroups = allGroups.where((group) {
      final nameMatches = group.name.toLowerCase().contains(
        searchQuery.toLowerCase(),
      );
      return nameMatches;
    }).toList();
    return filteredGroups;
  }

  Future<void> createAnalyticGroup(AnalyticGroup group) async {
    state = const AsyncValue.loading();
    try {
      await ApiService.createAnalyticGroup(group);
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateAnalyticGroup(AnalyticGroup group) async {
    state = const AsyncValue.loading();
    try {
      await ApiService.updateAnalyticGroup(group);
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteAnalyticGroup(String id) async {
    state = const AsyncValue.loading();
    try {
      await ApiService.deleteAnalyticGroup(id);
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// --- Training Groups ---

class TrainingGroupFilter extends Equatable {
  final String searchQuery;
  final String? groupTypeId;
  final bool? isActive;
  final bool? isArchived;
  final String? trainerId;
  final String? instructorId;
  final String? managerId;

  const TrainingGroupFilter({
    this.searchQuery = '',
    this.groupTypeId,
    this.isActive,
    this.isArchived,
    this.trainerId,
    this.instructorId,
    this.managerId,
  });

  @override
  List<Object?> get props => [
    searchQuery,
    groupTypeId,
    isActive,
    isArchived,
    trainerId,
    instructorId,
    managerId,
  ];
}

@Riverpod(keepAlive: true)
class TrainingGroups extends _$TrainingGroups {
  @override
  Future<List<TrainingGroup>> build({
    String searchQuery = '',
    String? groupTypeId,
    bool? isActive,
    bool? isArchived,
    String? trainerId,
    String? instructorId,
    String? managerId,
  }) async {
    final filteredGroups = await ApiService.getAllTrainingGroups(
      searchQuery: searchQuery,
      groupTypeId: groupTypeId,
      isActive: isActive,
      isArchived: isArchived,
      trainerId: trainerId,
      instructorId: instructorId,
      managerId: managerId,
    );
    return filteredGroups;
  }

  Future<TrainingGroup> createTrainingGroup(TrainingGroup group) async {
    state = const AsyncValue.loading();
    try {
      final newGroup = await ApiService.createTrainingGroup(group);
      ref.invalidateSelf();
      return newGroup;
    } catch (e) {
      ref.invalidateSelf();
      rethrow;
    }
  }

  Future<TrainingGroup> updateTrainingGroup(TrainingGroup group) async {
    state = const AsyncValue.loading();
    try {
      final updatedGroup = await ApiService.updateTrainingGroup(group);
      ref.invalidateSelf();
      return updatedGroup;
    } catch (e) {
      ref.invalidateSelf();
      rethrow;
    }
  }

  Future<void> deleteTrainingGroup(String id) async {
    state = const AsyncValue.loading();
    try {
      await ApiService.deleteTrainingGroup(id);
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

@Riverpod(keepAlive: true)
Future<List<TrainingGroupType>> trainingGroupTypes(Ref ref) async {
  final types = await ApiService.getAllTrainingGroupTypes();
  // Индивидуальные и мини-группы ведутся через training_slots,
  // в карточке тренировочной группы остаётся только формат «группа».
  return types.where((type) => type.name == 'group').toList();
}

// --- Group Schedule ---

@Riverpod(keepAlive: true)
class GroupSchedules extends _$GroupSchedules {
  @override
  Future<List<GroupSchedule>> build(String groupId) async {
    return ApiService.getGroupSchedules(groupId);
  }

  Future<void> createGroupSchedule(GroupSchedule slot) async {
    state = const AsyncValue.loading();
    try {
      await ApiService.createGroupSchedule(slot.groupId, slot);
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateGroupSchedule(GroupSchedule slot) async {
    state = const AsyncValue.loading();
    try {
      await ApiService.updateGroupSchedule(slot);
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteGroupSchedule(String id) async {
    state = const AsyncValue.loading();
    try {
      await ApiService.deleteGroupSchedule(id);
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// --- Group Members ---

@Riverpod(keepAlive: true)
class GroupMembers extends _$GroupMembers {
  @override
  Future<List<String>> build(String groupId) async {
    return ApiService.getTrainingGroupMembers(groupId);
  }

  Future<void> addMember(String groupId, String userId) async {
    state = const AsyncValue.loading();
    try {
      await ApiService.addTrainingGroupMember(groupId, userId);
      ref.invalidate(trainingGroupsProvider); // Invalidate the main group list
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> removeMember(String groupId, String userId) async {
    state = const AsyncValue.loading();
    try {
      await ApiService.removeTrainingGroupMember(groupId, userId);
      ref.invalidate(trainingGroupsProvider); // Invalidate the main group list
      ref.invalidateSelf();
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

// --- Group Movements ---

@Riverpod(keepAlive: true)
Future<List<GroupMovement>> groupMovements(
  GroupMovementsRef ref,
  String groupId,
) async {
  return ApiService.getGroupMovements(groupId);
}

@Riverpod(keepAlive: true)
Future<List<TrainingGroupReplacementEmployee>> groupReplacements(
  GroupReplacementsRef ref,
  String groupId,
) async {
  return ApiService.getReplacementsForGroup(groupId);
}

@Riverpod(keepAlive: true)
Future<List<TrainingGroupUserRemove>> groupRemovals(
  GroupRemovalsRef ref,
  String groupId,
) async {
  return ApiService.getRemovalsForGroup(groupId);
}

@Riverpod(keepAlive: true)
Future<List<GroupMovement>> userMovements(
  UserMovementsRef ref,
  String userId,
) async {
  return ApiService.getUserMovements(userId);
}

/// Реальное созданное занятие группы.
class GroupScheduleLessonView {
  const GroupScheduleLessonView({required this.id, required this.startAt});

  final String id;
  final DateTime startAt;

  factory GroupScheduleLessonView.fromJson(Map<String, dynamic> json) {
    return GroupScheduleLessonView(
      id: json['id'].toString(),
      startAt: DateTime.parse(json['start_plan_at'].toString()),
    );
  }
}

/// Правило серии группы и ближайшие даты, посчитанные сервером.
class GroupScheduleRuleView {
  const GroupScheduleRuleView({
    required this.rule,
    required this.slotId,
    required this.roomId,
    required this.roomName,
    required this.trainerName,
    required this.periodStart,
    required this.periodEnd,
    required this.periodOpen,
    required this.dates,
    this.lessons = const [],
  });

  final GroupScheduleRule? rule;
  final String? slotId;
  final String? roomId;
  final String? roomName;
  final String? trainerName;
  final DateTime periodStart;
  final DateTime? periodEnd;
  final bool periodOpen;
  final List<DateTime> dates;

  /// Реальные созданные занятия; пусто — занятия ещё не создавались.
  final List<GroupScheduleLessonView> lessons;

  factory GroupScheduleRuleView.fromJson(Map<String, dynamic> json) {
    final rawRule = json['rule'];
    return GroupScheduleRuleView(
      rule: rawRule is Map
          ? GroupScheduleRule.fromJson(Map<String, dynamic>.from(rawRule))
          : null,
      slotId: json['slot_id']?.toString(),
      roomId: json['room_id']?.toString(),
      roomName: json['room_name']?.toString(),
      trainerName: json['trainer_name']?.toString(),
      periodStart: DateTime.parse(json['period_start'].toString()),
      periodEnd: json['period_end'] == null
          ? null
          : DateTime.parse(json['period_end'].toString()),
      periodOpen: json['period_open'] == true,
      dates: [
        for (final value in (json['dates'] as List? ?? const []))
          DateTime.parse(value.toString()),
      ],
      lessons: [
        for (final value in (json['lessons'] as List? ?? const []))
          GroupScheduleLessonView.fromJson(
            Map<String, dynamic>.from(value as Map),
          ),
      ],
    );
  }
}

final groupScheduleRuleProvider = FutureProvider.autoDispose
    .family<GroupScheduleRuleView, String>((ref, groupId) async {
      final data = await ApiService.getGroupScheduleRule(groupId);
      return GroupScheduleRuleView.fromJson(data);
    });

/// Объявления группы: закреплённые сверху, затем свежие.
final groupAnnouncementsProvider = FutureProvider.autoDispose
    .family<List<GroupAnnouncement>, String>(
      (ref, groupId) => ApiService.getGroupAnnouncements(groupId),
    );

/// Слот тренера, доступный клиенту для записи.
class ClientTrainerSlotView {
  const ClientTrainerSlotView({
    required this.id,
    required this.trainerId,
    required this.trainerName,
    required this.capacity,
    required this.durationMinutes,
    required this.isTrial,
    required this.bookedCount,
    required this.myStatus,
    required this.schedule,
  });

  final String id;
  final String trainerId;
  final String trainerName;
  final int capacity;
  final int durationMinutes;
  final bool isTrial;
  final int bookedCount;
  final String myStatus;
  final List<Map<String, dynamic>> schedule;

  factory ClientTrainerSlotView.fromJson(Map<String, dynamic> json) {
    return ClientTrainerSlotView(
      id: json['id'].toString(),
      trainerId: json['trainer_id']?.toString() ?? '',
      trainerName: json['trainer_name']?.toString() ?? 'Тренер',
      capacity: (json['capacity'] as num?)?.toInt() ?? 1,
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 60,
      isTrial: json['is_trial'] == true,
      bookedCount: (json['booked_count'] as num?)?.toInt() ?? 0,
      myStatus: json['my_status']?.toString() ?? 'none',
      schedule: [
        for (final item in (json['schedule'] as List? ?? const []))
          if (item is Map) Map<String, dynamic>.from(item),
      ],
    );
  }
}

final clientTrainerSlotsProvider =
    FutureProvider.autoDispose<List<ClientTrainerSlotView>>((ref) async {
      final data = await ApiService.getClientTrainerSlots();
      return [for (final item in data) ClientTrainerSlotView.fromJson(item)];
    });

class ClientTrainerOption {
  const ClientTrainerOption({required this.id, required this.name});

  final String id;
  final String name;

  factory ClientTrainerOption.fromJson(Map<String, dynamic> json) {
    return ClientTrainerOption(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? 'Тренер',
    );
  }
}

final clientTrainersProvider =
    FutureProvider.autoDispose<List<ClientTrainerOption>>((ref) async {
      final data = await ApiService.getClientTrainers();
      return [for (final item in data) ClientTrainerOption.fromJson(item)];
    });

/// Группы клиента. `null` — текущий пользователь.
final clientGroupsProvider = FutureProvider.autoDispose
    .family<List<TrainingGroup>, String?>(
      (ref, clientId) => ApiService.getClientGroups(clientId: clientId),
    );

/// Объявления группы для клиента (без прав сотрудника).
final clientGroupAnnouncementsProvider = FutureProvider.autoDispose
    .family<List<GroupAnnouncement>, ({String groupId, String? clientId})>(
      (ref, key) => ApiService.getClientGroupAnnouncements(
        key.groupId,
        clientId: key.clientId,
      ),
    );

/// Расписание группы для клиента.
final clientGroupScheduleProvider = FutureProvider.autoDispose
    .family<GroupScheduleRuleView, ({String groupId, String? clientId})>((
      ref,
      key,
    ) async {
      final data = await ApiService.getClientGroupSchedule(
        key.groupId,
        clientId: key.clientId,
      );
      return GroupScheduleRuleView.fromJson(data);
    });

/// Активные компании-партнёры для условий и управления составом.
final partnerCompaniesProvider = FutureProvider.autoDispose
    .family<List<PartnerCompany>, bool?>(
      (ref, isArchived) =>
          ApiService.getPartnerCompanies(isArchived: isArchived),
    );

/// История рассылок участникам аналитической группы.
final analyticGroupMailingsProvider = FutureProvider.autoDispose
    .family<List<AnalyticGroupMailing>, String>(
      (ref, groupId) => ApiService.getAnalyticGroupMailings(groupId),
    );

/// Корпоративные брони слотов компании-партнёра.
final corporateBookingsProvider = FutureProvider.autoDispose
    .family<List<CorporateSlotBooking>, String>(
      (ref, companyId) => ApiService.getCorporateBookings(companyId),
    );
