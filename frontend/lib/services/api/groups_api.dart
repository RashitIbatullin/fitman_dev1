import 'package:fitman_common/modules/groups/training_group_replacement_employee.model.dart';
import 'package:fitman_common/modules/groups/training_group_user_remove.model.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:fitman_common/modules/groups/partner_company.model.dart';
import 'package:fitman_common/modules/groups/group_schedule.model.dart';
import 'package:fitman_common/modules/groups/group_schedule_rule.model.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:fitman_common/modules/groups/training_group_type.model.dart';
import 'package:fitman_common/modules/groups/group_movement.model.dart';
import 'package:fitman_common/modules/groups/group_announcement.model.dart';
import 'package:http/http.dart' as http;
import 'base_api.dart';

/// Service class for group-related APIs (Training, Analytic, Schedules, Members).
class GroupsApiService extends BaseApiService {
  GroupsApiService({super.client});

  // --- Training Group Methods ---

  Future<List<TrainingGroup>> getAllTrainingGroups({
    String? searchQuery,
    String? groupTypeId,
    bool? isActive,
    bool? isArchived,
    String? trainerId,
    String? instructorId,
    String? managerId,
  }) async {
    final queryParams = <String, String>{};
    if (searchQuery != null && searchQuery.isNotEmpty) {
      queryParams['q'] = searchQuery;
    }
    if (groupTypeId != null) queryParams['groupTypeId'] = groupTypeId;
    if (isActive != null) queryParams['isActive'] = isActive.toString();
    if (isArchived != null) queryParams['isArchived'] = isArchived.toString();
    if (trainerId != null) queryParams['trainerId'] = trainerId;
    if (instructorId != null) queryParams['instructorId'] = instructorId;
    if (managerId != null) queryParams['managerId'] = managerId;

    final data = await get(
      '/api/training_groups',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    return (data as List).map((json) => TrainingGroup.fromJson(json)).toList();
  }

  Future<TrainingGroup> getTrainingGroupById(String id) async {
    final data = await get('/api/training_groups/$id');
    return TrainingGroup.fromJson(data);
  }

  Future<TrainingGroup> createTrainingGroup(TrainingGroup group) async {
    final data = await post('/api/training_groups', body: group.toJson());
    return TrainingGroup.fromJson(data);
  }

  Future<TrainingGroup> updateTrainingGroup(TrainingGroup group) async {
    final data = await put(
      '/api/training_groups/${group.id}',
      body: group.toJson(),
    );
    return TrainingGroup.fromJson(data);
  }

  Future<void> deleteTrainingGroup(String id) async {
    await delete('/api/training_groups/$id');
  }

  // --- Analytic Group Methods ---

  Future<List<AnalyticGroup>> getAllAnalyticGroups({
    bool? isActive,
    bool? isArchived,
  }) async {
    final queryParams = <String, String>{};
    if (isActive != null) queryParams['isActive'] = isActive.toString();
    if (isArchived != null) queryParams['isArchived'] = isArchived.toString();

    final data = await get(
      '/api/analytic_groups',
      queryParams: queryParams.isNotEmpty ? queryParams : null,
    );
    return (data as List).map((json) => AnalyticGroup.fromJson(json)).toList();
  }

  Future<AnalyticGroup> getAnalyticGroupById(String id) async {
    final data = await get('/api/analytic_groups/$id');
    return AnalyticGroup.fromJson(data);
  }

  Future<AnalyticGroup> createAnalyticGroup(AnalyticGroup group) async {
    final data = await post('/api/analytic_groups', body: group.toJson());
    return AnalyticGroup.fromJson(data);
  }

  Future<AnalyticGroup> updateAnalyticGroup(AnalyticGroup group) async {
    final data = await put(
      '/api/analytic_groups/${group.id}',
      body: group.toJson(),
    );
    return AnalyticGroup.fromJson(data);
  }

  Future<void> deleteAnalyticGroup(String id) async {
    await delete('/api/analytic_groups/$id');
  }

  Future<List<AnalyticGroupMailing>> getAnalyticGroupMailings(
    String groupId,
  ) async {
    final data = await get('/api/analytic_groups/$groupId/mailings');
    return (data as List)
        .map((json) => AnalyticGroupMailing.fromJson(json))
        .toList();
  }

  Future<AnalyticGroupMailing> sendAnalyticGroupMailing(
    String groupId, {
    required String title,
    required String body,
  }) async {
    final data = await post(
      '/api/analytic_groups/$groupId/mailings',
      body: {'title': title, 'body': body},
    );
    return AnalyticGroupMailing.fromJson(data);
  }

  Future<List<PartnerCompany>> getPartnerCompanies({bool? isArchived}) async {
    final data = await get(
      '/api/partner_companies',
      queryParams: isArchived == null
          ? null
          : {'isArchived': isArchived.toString()},
    );
    return (data as List).map((json) => PartnerCompany.fromJson(json)).toList();
  }

  Future<PartnerCompany> createPartnerCompany(PartnerCompany company) async {
    final data = await post('/api/partner_companies', body: company.toJson());
    return PartnerCompany.fromJson(data);
  }

  Future<PartnerCompany> updatePartnerCompany(PartnerCompany company) async {
    final data = await put(
      '/api/partner_companies/${company.id}',
      body: company.toJson(),
    );
    return PartnerCompany.fromJson(data);
  }

  Future<void> archivePartnerCompany(String id) async {
    await delete('/api/partner_companies/$id');
  }

  Future<List<CorporateSlotBooking>> getCorporateBookings(
    String partnerCompanyId,
  ) async {
    final data = await get(
      '/api/corporate_slot_bookings',
      queryParams: {'company_id': partnerCompanyId},
    );
    return (data as List)
        .map((json) => CorporateSlotBooking.fromJson(json))
        .toList();
  }

  Future<CorporateSlotBooking> createCorporateBooking(
    CorporateSlotBooking booking,
  ) async {
    final data = await post(
      '/api/corporate_slot_bookings',
      body: booking.toJson(),
    );
    return CorporateSlotBooking.fromJson(data);
  }

  Future<CorporateSlotBooking> updateCorporateBooking(
    CorporateSlotBooking booking,
  ) async {
    final data = await put(
      '/api/corporate_slot_bookings/${booking.id}',
      body: booking.toJson(),
    );
    return CorporateSlotBooking.fromJson(data);
  }

  Future<CorporateSlotBooking> cancelCorporateBooking(String id) async {
    final data = await post(
      '/api/corporate_slot_bookings/$id/cancel',
      body: const {},
    );
    return CorporateSlotBooking.fromJson(data);
  }

  // --- Group Schedule Methods ---

  Future<List<GroupSchedule>> getGroupSchedules(String groupId) async {
    final data = await get('/api/group_schedules/$groupId');
    return (data as List).map((json) => GroupSchedule.fromJson(json)).toList();
  }

  Future<GroupSchedule> createGroupSchedule(
    String groupId,
    GroupSchedule slot,
  ) async {
    final data = await post(
      '/api/group_schedules/$groupId',
      body: slot.toJson(),
    );
    return GroupSchedule.fromJson(data);
  }

  Future<GroupSchedule> updateGroupSchedule(GroupSchedule slot) async {
    final data = await put(
      '/api/group_schedules/${slot.id}',
      body: slot.toJson(),
    );
    return GroupSchedule.fromJson(data);
  }

  Future<void> deleteGroupSchedule(String id) async {
    await delete('/api/group_schedules/$id');
  }

  Future<Map<String, dynamic>> getGroupScheduleRule(String groupId) async {
    final data = await get('/api/group_schedules/$groupId/rule');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> saveGroupScheduleRule(
    String groupId,
    GroupScheduleRule rule,
  ) async {
    final data = await put(
      '/api/group_schedules/$groupId/rule',
      body: rule.toJson(),
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> generateGroupLessons(
    String groupId, {
    DateTime? from,
    DateTime? to,
    List<DateTime>? dates,
    Map<DateTime, DateTime>? moves,
  }) async {
    final data = await post(
      '/api/group_schedules/$groupId/generate',
      body: {
        if (from != null) 'from': from.toIso8601String(),
        if (to != null) 'to': to.toIso8601String(),
        if (dates != null)
          'dates': [for (final date in dates) date.toIso8601String()],
        if (moves != null && moves.isNotEmpty)
          'moves': [
            for (final entry in moves.entries)
              {
                'from_ms': entry.value.millisecondsSinceEpoch,
                'to_ms': entry.key.millisecondsSinceEpoch,
              },
          ],
      },
    );
    return Map<String, dynamic>.from(data as Map);
  }

  // --- Training Group Member Methods ---

  Future<List<String>> getTrainingGroupMembers(String groupId) async {
    final data = await get('/api/training_groups/$groupId/members');
    return (data as List).cast<String>().toList();
  }

  Future<void> addTrainingGroupMember(String groupId, String userId) async {
    await post(
      '/api/training_groups/$groupId/members',
      body: {'userId': userId},
    );
  }

  Future<void> removeTrainingGroupMember(String groupId, String userId) async {
    await post(
      '/api/training_groups/$groupId/members/$userId/remove',
      body: const {},
    );
  }

  Future<List<TrainingGroupReplacementEmployee>> getReplacementsForGroup(
    String groupId,
  ) async {
    final data = await get('/api/training_groups/$groupId/replacements');
    return (data as List)
        .map((json) => TrainingGroupReplacementEmployee.fromJson(json))
        .toList();
  }

  Future<List<TrainingGroupUserRemove>> getRemovalsForGroup(
    String groupId,
  ) async {
    final data = await get('/api/training_groups/$groupId/removals');
    return (data as List)
        .map((json) => TrainingGroupUserRemove.fromJson(json))
        .toList();
  }

  Future<void> replaceStaff({
    required String groupId,
    required String oldStaffId,
    required String newStaffId,
    required String role,
    required String reason,
  }) async {
    await post(
      '/api/training_groups/replace-staff',
      body: {
        'groupId': groupId,
        'oldStaffId': oldStaffId,
        'newStaffId': newStaffId,
        'role': role,
        'reason': reason,
      },
    );
  }

  Future<void> removeStaff({
    required String groupId,
    required String staffId,
    required String role,
    required String reason,
  }) async {
    await post(
      '/api/training_groups/remove-staff',
      body: {
        'groupId': groupId,
        'staffId': staffId,
        'role': role,
        'reason': reason,
      },
    );
  }

  // --- Training Group Type Methods ---

  Future<List<TrainingGroupType>> getAllTrainingGroupTypes() async {
    final data = await get('/api/training_group_types');
    return (data as List)
        .map((json) => TrainingGroupType.fromJson(json))
        .toList();
  }

  // --- Group Movement Methods ---

  Future<void> moveClient({
    required String clientId,
    String? fromGroupId,
    String? toGroupId,
    required String reason,
  }) async {
    await post(
      '/api/training_groups/move-client',
      body: {
        'clientId': clientId,
        'fromGroupId': fromGroupId,
        'toGroupId': toGroupId,
        'reason': reason,
      },
    );
  }

  Future<List<GroupMovement>> getGroupMovements(String groupId) async {
    final data = await get('/api/training_groups/$groupId/movements');
    return (data as List).map((json) => GroupMovement.fromJson(json)).toList();
  }

  Future<List<GroupMovement>> getUserMovements(String userId) async {
    final data = await get('/api/training_groups/user/$userId/movements');
    return (data as List).map((json) => GroupMovement.fromJson(json)).toList();
  }

  // --- Объявления группы ---

  Future<List<GroupAnnouncement>> getGroupAnnouncements(
    String groupId, {
    bool includeArchived = false,
  }) async {
    final data = await get(
      '/api/training_groups/$groupId/announcements',
      queryParams: includeArchived ? {'includeArchived': 'true'} : null,
    );
    return (data as List)
        .map((json) => GroupAnnouncement.fromJson(json))
        .toList();
  }

  Future<GroupAnnouncement> createGroupAnnouncement(
    String groupId, {
    required String body,
    String? title,
    bool isPinned = false,
  }) async {
    final data = await post(
      '/api/training_groups/$groupId/announcements',
      body: {
        'body': body,
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        'is_pinned': isPinned,
      },
    );
    return GroupAnnouncement.fromJson(data);
  }

  Future<GroupAnnouncement> hideGroupAnnouncement(
    String groupId,
    String announcementId,
  ) async {
    final data = await post(
      '/api/training_groups/$groupId/announcements/$announcementId/hide',
      body: const {},
    );
    return GroupAnnouncement.fromJson(data);
  }

  Future<String> uploadGroupPhoto({
    required String groupId,
    required List<int> photoBytes,
    required String fileName,
  }) async {
    final file = http.MultipartFile.fromBytes(
      'photo',
      photoBytes,
      filename: fileName,
    );
    final response = await multipartPost(
      '/api/training_groups/$groupId/photos',
      fields: {},
      file: file,
    );
    return response['url'] as String;
  }

  Future<void> removeGroupPhoto({
    required String groupId,
    required String photoUrl,
  }) async {
    await post(
      '/api/training_groups/$groupId/photos/remove',
      body: {'photoUrl': photoUrl},
    );
  }

  /// Отмечает уведомления об объявлениях группы прочитанными.
  Future<void> markGroupAnnouncementsRead(String groupId) async {
    await post(
      '/api/training_groups/$groupId/announcements/read',
      body: const {},
    );
  }

  Future<List<TrainingGroup>> getClientGroups({String? clientId}) async {
    final data = await get(
      '/api/client/groups',
      queryParams: {
        if (clientId != null && clientId.isNotEmpty) 'clientId': clientId,
      },
    );
    return (data as List)
        .map(
          (json) =>
              TrainingGroup.fromJson((json as Map).cast<String, dynamic>()),
        )
        .toList();
  }

  Future<List<GroupAnnouncement>> getClientGroupAnnouncements(
    String groupId, {
    String? clientId,
  }) async {
    final data = await get(
      '/api/client/groups/$groupId/announcements',
      queryParams: {
        if (clientId != null && clientId.isNotEmpty) 'clientId': clientId,
      },
    );
    return (data as List)
        .map(
          (json) =>
              GroupAnnouncement.fromJson((json as Map).cast<String, dynamic>()),
        )
        .toList();
  }

  Future<Map<String, dynamic>> getClientGroupSchedule(
    String groupId, {
    String? clientId,
  }) async {
    final data = await get(
      '/api/client/groups/$groupId/schedule',
      queryParams: {
        if (clientId != null && clientId.isNotEmpty) 'clientId': clientId,
      },
    );
    return (data as Map).cast<String, dynamic>();
  }

  Future<void> markClientGroupAnnouncementsRead(String groupId) async {
    await post(
      '/api/client/groups/$groupId/announcements/read',
      body: const {},
    );
  }

  Future<List<Map<String, dynamic>>> getClientTrainerSlots({
    String? trainerId,
  }) async {
    final data = await get(
      '/api/client/trainer-slots',
      queryParams: {
        if (trainerId != null && trainerId.isNotEmpty) 'trainerId': trainerId,
      },
    );
    return [
      for (final item in data as List) (item as Map).cast<String, dynamic>(),
    ];
  }

  Future<List<Map<String, dynamic>>> getClientTrainers() async {
    final data = await get('/api/client/trainers');
    return [
      for (final item in data as List) (item as Map).cast<String, dynamic>(),
    ];
  }

  Future<Map<String, dynamic>> bookClientTrainerSlot(String slotId) async {
    final data = await post(
      '/api/client/trainer-slots/$slotId/book',
      body: const {},
    );
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> cancelClientTrainerSlot(String slotId) async {
    final data = await post(
      '/api/client/trainer-slots/$slotId/cancel',
      body: const {},
    );
    return (data as Map).cast<String, dynamic>();
  }
}
