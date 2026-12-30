import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

/// Параметры отчёта «Загрузка тренеров»; равенство нужно для кэша family.
class TrainerLoadQuery {
  const TrainerLoadQuery({required this.month, this.trainerId});

  /// Месяц в формате `YYYY-MM`.
  final String month;
  final String? trainerId;

  @override
  bool operator ==(Object other) {
    return other is TrainerLoadQuery &&
        other.month == month &&
        other.trainerId == trainerId;
  }

  @override
  int get hashCode => Object.hash(month, trainerId);
}

final trainerLoadReportProvider = FutureProvider.autoDispose
    .family<TrainerLoadReport, TrainerLoadQuery>((ref, query) {
      return ApiService.getTrainerLoadReport(
        month: query.month,
        trainerId: query.trainerId,
      );
    });

/// Параметры отчёта «Динамика клиентской базы».
class ClientDynamicsQuery {
  const ClientDynamicsQuery({required this.startDate, required this.endDate});

  final String startDate;
  final String endDate;

  @override
  bool operator ==(Object other) {
    return other is ClientDynamicsQuery &&
        other.startDate == startDate &&
        other.endDate == endDate;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate);
}

final clientDynamicsReportProvider = FutureProvider.autoDispose
    .family<ClientDynamicsReport, ClientDynamicsQuery>((ref, query) {
      return ApiService.getClientDynamicsReport(
        startDate: query.startDate,
        endDate: query.endDate,
      );
    });

/// Параметры отчёта «Посещаемость и прогресс клиентов».
class ClientProgressQuery {
  const ClientProgressQuery({
    required this.startDate,
    required this.endDate,
    this.clientId,
    this.trainerId,
  });

  final String startDate;
  final String endDate;
  final String? clientId;
  final String? trainerId;

  @override
  bool operator ==(Object other) {
    return other is ClientProgressQuery &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.clientId == clientId &&
        other.trainerId == trainerId;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate, clientId, trainerId);
}

final clientProgressReportProvider = FutureProvider.autoDispose
    .family<ClientProgressReport, ClientProgressQuery>((ref, query) {
      return ApiService.getClientProgressReport(
        startDate: query.startDate,
        endDate: query.endDate,
        clientId: query.clientId,
        trainerId: query.trainerId,
      );
    });

/// Параметры отчёта «Статистика занятий».
class LessonStatsQuery {
  const LessonStatsQuery({
    required this.startDate,
    required this.endDate,
    this.format,
    this.roomId,
  });

  final String startDate;
  final String endDate;
  final int? format;
  final String? roomId;

  @override
  bool operator ==(Object other) {
    return other is LessonStatsQuery &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.format == format &&
        other.roomId == roomId;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate, format, roomId);
}

final lessonStatsReportProvider = FutureProvider.autoDispose
    .family<LessonStatsReport, LessonStatsQuery>((ref, query) {
      return ApiService.getLessonStatsReport(
        startDate: query.startDate,
        endDate: query.endDate,
        format: query.format,
        roomId: query.roomId,
      );
    });

/// Параметры отчёта «Выручка и платежи».
class RevenueQuery {
  const RevenueQuery({required this.startDate, required this.endDate});

  final String startDate;
  final String endDate;

  @override
  bool operator ==(Object other) {
    return other is RevenueQuery &&
        other.startDate == startDate &&
        other.endDate == endDate;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate);
}

final revenueReportProvider = FutureProvider.autoDispose
    .family<RevenueReport, RevenueQuery>((ref, query) {
      return ApiService.getRevenueReport(
        startDate: query.startDate,
        endDate: query.endDate,
      );
    });

/// Параметры отчёта «Загрузка залов».
class RoomLoadQuery {
  const RoomLoadQuery({
    required this.startDate,
    required this.endDate,
    this.roomId,
  });

  final String startDate;
  final String endDate;
  final String? roomId;

  @override
  bool operator ==(Object other) {
    return other is RoomLoadQuery &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.roomId == roomId;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate, roomId);
}

final roomLoadReportProvider = FutureProvider.autoDispose
    .family<RoomLoadReport, RoomLoadQuery>((ref, query) {
      return ApiService.getRoomLoadReport(
        startDate: query.startDate,
        endDate: query.endDate,
        roomId: query.roomId,
      );
    });

/// Параметры отчёта «Табель для расчёта зарплаты».
class PayrollQuery {
  const PayrollQuery({required this.startDate, required this.endDate});

  final String startDate;
  final String endDate;

  @override
  bool operator ==(Object other) {
    return other is PayrollQuery &&
        other.startDate == startDate &&
        other.endDate == endDate;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate);
}

final payrollReportProvider = FutureProvider.autoDispose
    .family<PayrollReport, PayrollQuery>((ref, query) {
      return ApiService.getPayrollReport(
        startDate: query.startDate,
        endDate: query.endDate,
      );
    });

/// Параметры отчёта «Анализ использования оборудования».
class EquipmentUsageQuery {
  const EquipmentUsageQuery({
    required this.startDate,
    required this.endDate,
    this.typeId,
  });

  final String startDate;
  final String endDate;
  final String? typeId;

  @override
  bool operator ==(Object other) {
    return other is EquipmentUsageQuery &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.typeId == typeId;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate, typeId);
}

final equipmentUsageReportProvider = FutureProvider.autoDispose
    .family<EquipmentUsageReport, EquipmentUsageQuery>((ref, query) {
      return ApiService.getEquipmentUsageReport(
        startDate: query.startDate,
        endDate: query.endDate,
        typeId: query.typeId,
      );
    });

/// Параметры отчёта «Обслуживание оборудования».
class MaintenanceQuery {
  const MaintenanceQuery({required this.startDate, required this.endDate});

  final String startDate;
  final String endDate;

  @override
  bool operator ==(Object other) {
    return other is MaintenanceQuery &&
        other.startDate == startDate &&
        other.endDate == endDate;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate);
}

final maintenanceReportProvider = FutureProvider.autoDispose
    .family<MaintenanceReport, MaintenanceQuery>((ref, query) {
      return ApiService.getMaintenanceReport(
        startDate: query.startDate,
        endDate: query.endDate,
      );
    });

/// Параметры отчёта «Продажи клубных карт».
class ClubCardSalesQuery {
  const ClubCardSalesQuery({required this.startDate, required this.endDate});

  final String startDate;
  final String endDate;

  @override
  bool operator ==(Object other) {
    return other is ClubCardSalesQuery &&
        other.startDate == startDate &&
        other.endDate == endDate;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate);
}

final clubCardSalesReportProvider = FutureProvider.autoDispose
    .family<ClubCardSalesReport, ClubCardSalesQuery>((ref, query) {
      return ApiService.getClubCardSalesReport(
        startDate: query.startDate,
        endDate: query.endDate,
      );
    });

/// Параметры отчёта «Услуги и пакеты».
class ServiceSalesQuery {
  const ServiceSalesQuery({required this.startDate, required this.endDate});

  final String startDate;
  final String endDate;

  @override
  bool operator ==(Object other) {
    return other is ServiceSalesQuery &&
        other.startDate == startDate &&
        other.endDate == endDate;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate);
}

final serviceSalesReportProvider = FutureProvider.autoDispose
    .family<ServiceSalesReport, ServiceSalesQuery>((ref, query) {
      return ApiService.getServiceSalesReport(
        startDate: query.startDate,
        endDate: query.endDate,
      );
    });

/// Параметры отчёта «Группы: состав и посещаемость».
class GroupActivityQuery {
  const GroupActivityQuery({required this.startDate, required this.endDate});

  final String startDate;
  final String endDate;

  @override
  bool operator ==(Object other) {
    return other is GroupActivityQuery &&
        other.startDate == startDate &&
        other.endDate == endDate;
  }

  @override
  int get hashCode => Object.hash(startDate, endDate);
}

final groupActivityReportProvider = FutureProvider.autoDispose
    .family<GroupActivityReport, GroupActivityQuery>((ref, query) {
      return ApiService.getGroupActivityReport(
        startDate: query.startDate,
        endDate: query.endDate,
      );
    });
