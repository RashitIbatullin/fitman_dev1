import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/maintenance_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:test/test.dart';

User _user({required String id, required List<String> roles}) {
  return User(
    id: id,
    passwordHash: '',
    firstName: 'Тест',
    lastName: 'Тестов',
    roles: roles
        .map((name) => Role(id: name, name: name, title: name))
        .toList(),
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
  );
}

class _FakeRepository implements ReportRepository {
  @override
  Future<String> getCenterTimezone() async => 'Asia/Yekaterinburg';

  @override
  Future<String> getCurrentMonth(String timezone) async => '2026-03';

  @override
  Future<ReportSnapshotHeader?> findSnapshot({
    required String reportCode,
    required String monthStart,
    Object? session,
  }) async {
    if (reportCode != maintenanceReportCode) return null;
    if (monthStart != '2026-02-01') return null;
    return ReportSnapshotHeader(
      id: 'snapshot',
      reportCode: maintenanceReportCode,
      month: '2026-02',
      periodStart: '2026-02-01',
      periodEnd: '2026-02-28',
      timezone: 'Asia/Yekaterinburg',
      isFinal: true,
      generatedAt: DateTime.utc(2026, 3, 1, 5),
      generatedBy: null,
      rowCount: 2,
    );
  }

  @override
  Future<List<MaintenanceMonthFact>> getMaintenanceRows({
    required String startMonth,
    required String endMonth,
  }) async {
    return const [
      MaintenanceMonthFact(
        month: '2026-02',
        typeId: 'type-1',
        typeName: 'Беговая дорожка',
        maintenanceCount: 2,
        completedCount: 1,
        actualHours: 3,
        standardHours: 2,
        downtimeHours: 5,
      ),
      MaintenanceMonthFact(
        month: '2026-02',
        typeId: 'type-1',
        typeName: 'Беговая дорожка',
        maintenanceCount: 1,
        completedCount: 1,
        actualHours: 1.5,
        standardHours: 1,
        downtimeHours: 2,
      ),
      MaintenanceMonthFact(
        month: '2026-02',
        typeId: 'type-2',
        typeName: 'Велотренажёр',
        maintenanceCount: 1,
        completedCount: 0,
        actualHours: 0.5,
        standardHours: 1,
        downtimeHours: 0,
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('ReportRepository.${invocation.memberName}');
  }
}

class _NoopDatabase implements Database {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw StateError('Тест не должен открывать транзакцию БД');
  }
}

void main() {
  final admin = _user(id: 'admin', roles: ['admin']);
  final trainer = _user(id: 'trainer', roles: ['trainer']);

  test('суммирует обслуживание по типам и считает итоги', () async {
    final service = MaintenanceReportService(
      _FakeRepository(),
      _NoopDatabase(),
    );
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: true,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
    );

    expect(report.metrics.totalCount, 4);
    expect(report.metrics.completedCount, 2);
    expect(report.metrics.actualHours, 5);
    expect(report.metrics.standardHours, 4);
    expect(report.metrics.downtimeHours, 7);
    expect(report.types.length, 2);
    expect(report.types.first.typeName, 'Беговая дорожка');
    expect(report.types.first.maintenanceCount, 3);
    expect(report.types.first.actualHours, 4.5);
    expect(report.types.last.typeName, 'Велотренажёр');
  });

  test('тренер не имеет доступа', () {
    final service = MaintenanceReportService(
      _FakeRepository(),
      _NoopDatabase(),
    );
    expect(
      () => service.getReport(
        user: trainer,
        audit: AuditContext.system(),
        canRebuild: false,
        startDate: '2026-02-01',
        endDate: '2026-02-28',
      ),
      throwsA(isA<ForbiddenException>()),
    );
  });
}
