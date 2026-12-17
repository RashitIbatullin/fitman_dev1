import 'package:fitman_backend/modules/admin_dashboard/repositories/admin_dashboard_repository.dart';
import 'package:fitman_backend/modules/audit/services/audit_query_service.dart';
import 'package:fitman_backend/modules/public_info/services/public_info_service.dart';
import 'package:fitman_common/fitman_common.dart';

/// Собирает сводку для стартового экрана администратора.
class AdminDashboardService {
  AdminDashboardService(
    this._repository,
    this._publicInfoService,
    this._auditQueryService,
  );

  final AdminDashboardRepository _repository;
  final PublicInfoService _publicInfoService;
  final AuditQueryService _auditQueryService;

  Future<AdminDashboardSummary> getSummary({
    bool includeAudit = true,
    String? managerId,
    String? trainerId,
  }) async {
    final dataFuture = _repository.getData(
      managerId: managerId,
      trainerId: trainerId,
    );
    final loadFuture = _publicInfoService.getCenterLoad();
    final auditFuture = includeAudit
        ? _auditQueryService.getPage(limit: 5, offset: 0)
        : null;

    final data = await dataFuture;
    final load = await loadFuture;
    final audit = auditFuture == null ? null : await auditFuture;

    return AdminDashboardSummary(
      generatedAt: DateTime.now().toUtc(),
      centerTimezone: data.center.timezone,
      center: AdminDashboardCenter(
        isOpen: data.center.isOpen,
        statusText: _centerStatusText(data.center),
        loadPercent: load.percent,
      ),
      clients: AdminDashboardClients(
        activeCount: data.clientsActive,
        newThisMonth: data.clientsNewThisMonth,
      ),
      staff: AdminDashboardStaff(activeCount: data.staffActive),
      groups: AdminDashboardGroups(activeCount: data.groupsActive),
      slots: AdminDashboardSlots(activeCount: data.slotsActive),
      lessons: AdminDashboardLessons(
        todayCount: data.lessonsToday,
        upcoming: data.upcomingLessons,
      ),
      leads: AdminDashboardLeads(newCount: data.leadsNew),
      clubCards: AdminDashboardClubCards(
        activeCount: data.cardsActive,
        debtCount: data.cardsDebt,
        expiringSoonCount: data.cardsExpiringSoon,
      ),
      equipment: AdminDashboardEquipment(activeCount: data.equipmentActive),
      maintenance: AdminDashboardMaintenance(openCount: data.maintenanceOpen),
      closures: AdminDashboardClosures(
        upcomingCount: data.closuresUpcoming,
        nearest: data.nearestClosure == null
            ? null
            : AdminDashboardClosure(
                title: data.nearestClosure!.title,
                startsAt: data.nearestClosure!.startsAt,
                endsAt: data.nearestClosure!.endsAt,
              ),
      ),
      recentAudit: [
        if (audit != null)
          for (final record in audit.items)
            AdminDashboardAuditItem(
              id: record.id,
              tableName: record.tableName,
              action: record.action,
              rowLabel: record.rowLabel,
              changedByName: record.changedByName,
              reason: record.reason,
              changedAt: record.changedAt,
            ),
      ],
    );
  }

  String _centerStatusText(AdminDashboardCenterSnapshot center) {
    if (center.activeClosureTitle != null &&
        center.activeClosureTitle!.isNotEmpty) {
      return 'Закрыт: ${center.activeClosureTitle}';
    }
    if (center.isOpen) {
      return center.endTime == null ? 'Открыт' : 'Открыт до ${center.endTime}';
    }
    if (!center.hasSchedule) {
      return 'Нет расписания на сегодня';
    }
    if (center.isDayOff) {
      return 'Сегодня выходной';
    }
    final startTime = center.startTime;
    if (startTime != null && center.localTime.compareTo(startTime) < 0) {
      return 'Откроется в $startTime';
    }
    return 'Закрыт';
  }
}
