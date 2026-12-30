import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// API отчётности: месячные снимки и отчёты.
class ReportsApiService extends BaseApiService {
  ReportsApiService({super.client});

  Future<TrainerLoadReport> getTrainerLoad({
    required String month,
    String? trainerId,
  }) async {
    final data = await get(
      '/api/reports/trainer-load',
      queryParams: {
        'month': month,
        if (trainerId != null && trainerId.isNotEmpty) 'trainer_id': trainerId,
      },
    );
    return TrainerLoadReport.fromJson(data as Map<String, dynamic>);
  }

  Future<TrainerLoadReport> rebuildTrainerLoad({required String month}) async {
    final data = await post(
      '/api/reports/trainer-load',
      body: {'month': month},
    );
    return TrainerLoadReport.fromJson(data as Map<String, dynamic>);
  }

  Future<ClientDynamicsReport> getClientDynamics({
    required String startDate,
    required String endDate,
  }) async {
    final data = await get(
      '/api/reports/client-dynamics',
      queryParams: {'start_date': startDate, 'end_date': endDate},
    );
    return ClientDynamicsReport.fromJson(data as Map<String, dynamic>);
  }

  Future<ClientDynamicsReport> rebuildClientDynamics({
    required String startDate,
    required String endDate,
  }) async {
    final data = await post(
      '/api/reports/client-dynamics',
      body: {'start_date': startDate, 'end_date': endDate},
    );
    return ClientDynamicsReport.fromJson(data as Map<String, dynamic>);
  }

  Future<ClientProgressReport> getClientProgress({
    required String startDate,
    required String endDate,
    String? clientId,
    String? trainerId,
  }) async {
    final data = await get(
      '/api/reports/client-progress',
      queryParams: {
        'start_date': startDate,
        'end_date': endDate,
        if (clientId != null && clientId.isNotEmpty) 'client_id': clientId,
        if (trainerId != null && trainerId.isNotEmpty) 'trainer_id': trainerId,
      },
    );
    return ClientProgressReport.fromJson(data as Map<String, dynamic>);
  }

  Future<ClientProgressReport> rebuildClientProgress({
    required String startDate,
    required String endDate,
    String? clientId,
    String? trainerId,
  }) async {
    final data = await post(
      '/api/reports/client-progress',
      body: {
        'start_date': startDate,
        'end_date': endDate,
        if (clientId != null && clientId.isNotEmpty) 'client_id': clientId,
        if (trainerId != null && trainerId.isNotEmpty) 'trainer_id': trainerId,
      },
    );
    return ClientProgressReport.fromJson(data as Map<String, dynamic>);
  }

  Future<LessonStatsReport> getLessonStats({
    required String startDate,
    required String endDate,
    int? format,
    String? roomId,
  }) async {
    final data = await get(
      '/api/reports/lesson-stats',
      queryParams: {
        'start_date': startDate,
        'end_date': endDate,
        if (format != null) 'format': format.toString(),
        if (roomId != null && roomId.isNotEmpty) 'room_id': roomId,
      },
    );
    return LessonStatsReport.fromJson(data as Map<String, dynamic>);
  }

  Future<LessonStatsReport> rebuildLessonStats({
    required String startDate,
    required String endDate,
    int? format,
    String? roomId,
  }) async {
    final body = <String, dynamic>{
      'start_date': startDate,
      'end_date': endDate,
      'format': ?format,
    };
    if (roomId != null && roomId.isNotEmpty) body['room_id'] = roomId;
    final data = await post('/api/reports/lesson-stats', body: body);
    return LessonStatsReport.fromJson(data as Map<String, dynamic>);
  }

  Future<RevenueReport> getRevenue({
    required String startDate,
    required String endDate,
  }) async {
    final data = await get(
      '/api/reports/revenue',
      queryParams: {'start_date': startDate, 'end_date': endDate},
    );
    return RevenueReport.fromJson(data as Map<String, dynamic>);
  }

  Future<RevenueReport> rebuildRevenue({
    required String startDate,
    required String endDate,
  }) async {
    final data = await post(
      '/api/reports/revenue',
      body: {'start_date': startDate, 'end_date': endDate},
    );
    return RevenueReport.fromJson(data as Map<String, dynamic>);
  }

  Future<RoomLoadReport> getRoomLoad({
    required String startDate,
    required String endDate,
    String? roomId,
  }) async {
    final data = await get(
      '/api/reports/room-load',
      queryParams: {
        'start_date': startDate,
        'end_date': endDate,
        if (roomId != null && roomId.isNotEmpty) 'room_id': roomId,
      },
    );
    return RoomLoadReport.fromJson(data as Map<String, dynamic>);
  }

  Future<RoomLoadReport> rebuildRoomLoad({
    required String startDate,
    required String endDate,
    String? roomId,
  }) async {
    final data = await post(
      '/api/reports/room-load',
      body: {
        'start_date': startDate,
        'end_date': endDate,
        if (roomId != null && roomId.isNotEmpty) 'room_id': roomId,
      },
    );
    return RoomLoadReport.fromJson(data as Map<String, dynamic>);
  }

  Future<PayrollReport> getPayroll({
    required String startDate,
    required String endDate,
  }) async {
    final data = await get(
      '/api/reports/payroll',
      queryParams: {'start_date': startDate, 'end_date': endDate},
    );
    return PayrollReport.fromJson(data as Map<String, dynamic>);
  }

  Future<PayrollReport> rebuildPayroll({
    required String startDate,
    required String endDate,
  }) async {
    final data = await post(
      '/api/reports/payroll',
      body: {'start_date': startDate, 'end_date': endDate},
    );
    return PayrollReport.fromJson(data as Map<String, dynamic>);
  }

  Future<EquipmentUsageReport> getEquipmentUsage({
    required String startDate,
    required String endDate,
    String? typeId,
  }) async {
    final data = await get(
      '/api/reports/equipment-usage',
      queryParams: {
        'start_date': startDate,
        'end_date': endDate,
        if (typeId != null && typeId.isNotEmpty) 'type_id': typeId,
      },
    );
    return EquipmentUsageReport.fromJson(data as Map<String, dynamic>);
  }

  Future<EquipmentUsageReport> rebuildEquipmentUsage({
    required String startDate,
    required String endDate,
    String? typeId,
  }) async {
    final data = await post(
      '/api/reports/equipment-usage',
      body: {
        'start_date': startDate,
        'end_date': endDate,
        if (typeId != null && typeId.isNotEmpty) 'type_id': typeId,
      },
    );
    return EquipmentUsageReport.fromJson(data as Map<String, dynamic>);
  }

  Future<MaintenanceReport> getMaintenance({
    required String startDate,
    required String endDate,
  }) async {
    final data = await get(
      '/api/reports/maintenance',
      queryParams: {'start_date': startDate, 'end_date': endDate},
    );
    return MaintenanceReport.fromJson(data as Map<String, dynamic>);
  }

  Future<MaintenanceReport> rebuildMaintenance({
    required String startDate,
    required String endDate,
  }) async {
    final data = await post(
      '/api/reports/maintenance',
      body: {'start_date': startDate, 'end_date': endDate},
    );
    return MaintenanceReport.fromJson(data as Map<String, dynamic>);
  }

  Future<ClubCardSalesReport> getClubCardSales({
    required String startDate,
    required String endDate,
  }) async {
    final data = await get(
      '/api/reports/club-card-sales',
      queryParams: {'start_date': startDate, 'end_date': endDate},
    );
    return ClubCardSalesReport.fromJson(data as Map<String, dynamic>);
  }

  Future<ClubCardSalesReport> rebuildClubCardSales({
    required String startDate,
    required String endDate,
  }) async {
    final data = await post(
      '/api/reports/club-card-sales',
      body: {'start_date': startDate, 'end_date': endDate},
    );
    return ClubCardSalesReport.fromJson(data as Map<String, dynamic>);
  }

  Future<ServiceSalesReport> getServiceSales({
    required String startDate,
    required String endDate,
  }) async {
    final data = await get(
      '/api/reports/service-sales',
      queryParams: {'start_date': startDate, 'end_date': endDate},
    );
    return ServiceSalesReport.fromJson(data as Map<String, dynamic>);
  }

  Future<ServiceSalesReport> rebuildServiceSales({
    required String startDate,
    required String endDate,
  }) async {
    final data = await post(
      '/api/reports/service-sales',
      body: {'start_date': startDate, 'end_date': endDate},
    );
    return ServiceSalesReport.fromJson(data as Map<String, dynamic>);
  }

  Future<GroupActivityReport> getGroupActivity({
    required String startDate,
    required String endDate,
  }) async {
    final data = await get(
      '/api/reports/group-activity',
      queryParams: {'start_date': startDate, 'end_date': endDate},
    );
    return GroupActivityReport.fromJson(data as Map<String, dynamic>);
  }

  Future<GroupActivityReport> rebuildGroupActivity({
    required String startDate,
    required String endDate,
  }) async {
    final data = await post(
      '/api/reports/group-activity',
      body: {'start_date': startDate, 'end_date': endDate},
    );
    return GroupActivityReport.fromJson(data as Map<String, dynamic>);
  }
}
