import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Отчёт «Загрузка залов».
class RoomLoadService {
  RoomLoadService(
    this._repository,
    this._database, [
    this._auditService = const AuditService(),
  ]);

  final ReportRepository _repository;
  final Database _database;
  final AuditService _auditService;

  static final RegExp _uuidPattern = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<RoomLoadReport> getReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
    String? roomId,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = ClientDynamicsService.parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);
    final normalizedRoomId = _normalizeUuid(roomId);

    ReportSnapshotHeader? lastHeader;
    for (final monthStart in period.months) {
      var header = await _repository.findSnapshot(
        reportCode: roomLoadReportCode,
        monthStart: monthStart,
      );
      final month = monthStart.substring(0, 7);
      final needsFinalize =
          header != null && !header.isFinal && month != currentMonth;
      if (header == null || needsFinalize) {
        header = await _buildSnapshot(
          monthStart: monthStart,
          timezone: timezone,
          currentMonth: currentMonth,
          audit: audit,
        );
      }
      lastHeader = header;
    }

    final facts = await _repository.getRoomLoadRows(
      startMonth: period.startMonth,
      endMonth: period.endMonth,
      roomId: normalizedRoomId,
    );
    return _buildReport(
      period: period,
      timezone: timezone,
      generatedAt: lastHeader?.generatedAt ?? DateTime.now().toUtc(),
      currentMonth: currentMonth,
      canRebuild: canRebuild,
      facts: facts,
      roomIds: normalizedRoomId == null ? null : {normalizedRoomId},
    );
  }

  Future<RoomLoadReport> rebuildReport({
    required User user,
    required AuditContext audit,
    required bool canRebuild,
    required String startDate,
    required String endDate,
    String? roomId,
  }) async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final period = ClientDynamicsService.parsePeriod(
      startDate: startDate,
      endDate: endDate,
      currentMonth: currentMonth,
    );
    _checkAccess(user);
    _normalizeUuid(roomId);
    for (final monthStart in period.months) {
      await _buildSnapshot(
        monthStart: monthStart,
        timezone: timezone,
        currentMonth: currentMonth,
        audit: audit,
      );
    }
    return getReport(
      user: user,
      audit: audit,
      canRebuild: canRebuild,
      startDate: startDate,
      endDate: endDate,
      roomId: roomId,
    );
  }

  Future<bool> ensurePreviousMonthSnapshot() async {
    final timezone = await _repository.getCenterTimezone();
    final currentMonth = await _repository.getCurrentMonth(timezone);
    final previous = _previousMonth(currentMonth);
    final monthStart = '$previous-01';
    final existing = await _repository.findSnapshot(
      reportCode: roomLoadReportCode,
      monthStart: monthStart,
    );
    if (existing != null && existing.isFinal) return false;
    await _buildSnapshot(
      monthStart: monthStart,
      timezone: timezone,
      currentMonth: currentMonth,
      audit: AuditContext.system(),
    );
    return true;
  }

  RoomLoadReport _buildReport({
    required ClientDynamicsPeriod period,
    required String timezone,
    required DateTime generatedAt,
    required String currentMonth,
    required bool canRebuild,
    required List<RoomLoadMonthFact> facts,
    required Set<String>? roomIds,
  }) {
    var totalLessons = 0;
    var totalMinutes = 0.0;
    var totalParticipants = 0;
    final grouped = <String, _RoomAggregate>{};
    final allRooms = <String, String>{};
    for (final fact in facts) {
      totalLessons += fact.lessonCount;
      totalMinutes += fact.lessonMinutes;
      totalParticipants += fact.participants;
      allRooms[fact.roomId] = fact.roomName;
      final old = grouped[fact.roomId];
      if (old == null) {
        grouped[fact.roomId] = _RoomAggregate(
          roomId: fact.roomId,
          roomName: fact.roomName,
          capacity: fact.capacity,
          lessonCount: fact.lessonCount,
          lessonMinutes: fact.lessonMinutes,
          participants: fact.participants,
          weightedCapacity: fact.capacity * fact.lessonCount,
        );
      } else {
        grouped[fact.roomId] = old.copy(
          lessonCount: old.lessonCount + fact.lessonCount,
          lessonMinutes: old.lessonMinutes + fact.lessonMinutes,
          participants: old.participants + fact.participants,
          weightedCapacity:
              old.weightedCapacity + fact.capacity * fact.lessonCount,
          capacity: fact.capacity,
          roomName: fact.roomName,
        );
      }
    }

    var weightedCapacity = 0;
    for (final aggregate in grouped.values) {
      weightedCapacity += aggregate.weightedCapacity;
    }
    final rooms =
        [
          for (final aggregate in grouped.values)
            RoomLoadRoom(
              roomId: aggregate.roomId,
              roomName: aggregate.roomName,
              capacity: aggregate.capacity,
              lessonCount: aggregate.lessonCount,
              lessonMinutes: aggregate.lessonMinutes,
              participants: aggregate.participants,
              occupancyPercent: _occupancy(
                aggregate.participants,
                aggregate.weightedCapacity,
              ),
              sharePercent: totalMinutes > 0
                  ? aggregate.lessonMinutes * 100 / totalMinutes
                  : 0,
            ),
        ]..sort((a, b) {
          final byLessons = b.lessonCount.compareTo(a.lessonCount);
          if (byLessons != 0) return byLessons;
          final byMinutes = b.lessonMinutes.compareTo(a.lessonMinutes);
          if (byMinutes != 0) return byMinutes;
          return a.roomName.compareTo(b.roomName);
        });

    return RoomLoadReport(
      periodStart: period.startDate,
      periodEnd: period.endDate,
      timezone: timezone,
      generatedAt: generatedAt,
      isProvisional: period.months.any(
        (monthStart) => monthStart.substring(0, 7) == currentMonth,
      ),
      canRebuild: canRebuild,
      metrics: RoomLoadMetrics(
        totalLessons: totalLessons,
        totalMinutes: totalMinutes,
        totalParticipants: totalParticipants,
        averageOccupancyPercent: _occupancy(
          totalParticipants,
          weightedCapacity,
        ),
        roomsUsed: grouped.values.where((room) => room.lessonCount > 0).length,
        roomsTotal: roomIds == null ? allRooms.length : roomIds.length,
      ),
      rooms: rooms,
    );
  }

  Future<ReportSnapshotHeader> _buildSnapshot({
    required String monthStart,
    required String timezone,
    required String currentMonth,
    required AuditContext audit,
  }) async {
    final month = monthStart.substring(0, 7);
    final isFinal = month.compareTo(currentMonth) < 0;
    final header = await _database.runTx((session) async {
      final existing = await _repository.findSnapshot(
        reportCode: roomLoadReportCode,
        monthStart: monthStart,
        session: session,
      );
      final saved = await _repository.upsertSnapshotHeader(
        reportCode: roomLoadReportCode,
        monthStart: monthStart,
        timezone: timezone,
        isFinal: isFinal,
        generatedBy: audit.actorId,
        session: session,
      );
      await _repository.deleteRoomLoadFacts(saved.id, session);
      final rows = await _repository.insertRoomLoadRows(
        snapshotId: saved.id,
        monthStart: monthStart,
        timezone: timezone,
        session: session,
      );
      await _repository.updateSnapshotRowCount(
        snapshotId: saved.id,
        rowCount: rows,
        session: session,
      );
      await _auditService.record(
        session: session,
        tableName: 'report_snapshots',
        rowPk: saved.id,
        action: existing == null ? 'INSERT' : 'REBUILD',
        context: audit,
        oldValues: existing == null
            ? null
            : {
                'report_code': existing.reportCode,
                'period_month': existing.month,
                'period_start': existing.periodStart,
                'period_end': existing.periodEnd,
                'timezone': existing.timezone,
                'is_final': existing.isFinal,
                'row_count': existing.rowCount,
                'generated_at': existing.generatedAt.toUtc().toIso8601String(),
              },
        newValues: {
          'report_code': roomLoadReportCode,
          'period_month': month,
          'period_start': saved.periodStart,
          'period_end': saved.periodEnd,
          'timezone': timezone,
          'is_final': isFinal,
          'row_count': rows,
        },
      );
      return ReportSnapshotHeader(
        id: saved.id,
        reportCode: saved.reportCode,
        month: saved.month,
        periodStart: saved.periodStart,
        periodEnd: saved.periodEnd,
        timezone: saved.timezone,
        isFinal: saved.isFinal,
        generatedAt: saved.generatedAt,
        generatedBy: saved.generatedBy,
        rowCount: rows,
      );
    });
    appLog.info(
      'Месячный снимок загрузки залов построен',
      fields: {
        'entity': 'report_snapshots',
        'entity_id': header.id,
        'report_code': roomLoadReportCode,
        'period_month': month,
        'row_count': header.rowCount,
        'action': isFinal ? 'final' : 'provisional',
        'actor_id': audit.actorId,
        'request_id': audit.requestId,
      },
    );
    return header;
  }

  void _checkAccess(User user) {
    if (!AccessPolicy.isManagerOrAdmin(user)) {
      throw const ForbiddenException(
        'Отчёт доступен администратору и менеджеру.',
      );
    }
  }

  String? _normalizeUuid(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    if (!_uuidPattern.hasMatch(value)) {
      throw const ValidationException('Некорректный идентификатор зала.');
    }
    return value;
  }

  static double _occupancy(int participants, int weightedCapacity) {
    if (weightedCapacity <= 0) return 0;
    return participants * 100 / weightedCapacity;
  }

  static String _previousMonth(String month) {
    final year = int.parse(month.substring(0, 4));
    final monthNumber = int.parse(month.substring(5, 7));
    if (monthNumber == 1) {
      return '${(year - 1).toString().padLeft(4, '0')}-12';
    }
    return '$year-${(monthNumber - 1).toString().padLeft(2, '0')}';
  }
}

class _RoomAggregate {
  const _RoomAggregate({
    required this.roomId,
    required this.roomName,
    required this.capacity,
    required this.lessonCount,
    required this.lessonMinutes,
    required this.participants,
    required this.weightedCapacity,
  });

  final String roomId;
  final String roomName;
  final int capacity;
  final int lessonCount;
  final double lessonMinutes;
  final int participants;
  final int weightedCapacity;

  _RoomAggregate copy({
    required int capacity,
    required String roomName,
    required int lessonCount,
    required double lessonMinutes,
    required int participants,
    required int weightedCapacity,
  }) {
    return _RoomAggregate(
      roomId: roomId,
      roomName: roomName,
      capacity: capacity,
      lessonCount: lessonCount,
      lessonMinutes: lessonMinutes,
      participants: participants,
      weightedCapacity: weightedCapacity,
    );
  }
}
