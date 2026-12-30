import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/service_sales_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:test/test.dart';

User _user({required String id, required List<String> roles}) {
  return User(
    id: id,
    passwordHash: '',
    firstName: 'Тест',
    lastName: 'Тестов',
    roles: roles.map((name) => Role(id: name, name: name, title: name)).toList(),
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
    if (reportCode != serviceSalesReportCode) return null;
    if (monthStart != '2026-02-01') return null;
    return ReportSnapshotHeader(
      id: 'snapshot',
      reportCode: serviceSalesReportCode,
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
  Future<List<ServiceSalesMonthFact>> getServiceSalesRows({
    required String startMonth,
    required String endMonth,
  }) async {
    return const [
      ServiceSalesMonthFact(
        month: '2026-02',
        serviceId: 'service-1',
        serviceName: 'Пакет тренировок 10',
        serviceType: 'Пакет персональных тренировок',
        soldCount: 2,
        paidCount: 1,
        revenue: 20000,
        totalUses: 20,
        usedUses: 5,
      ),
      ServiceSalesMonthFact(
        month: '2026-02',
        serviceId: 'service-2',
        serviceName: 'Массаж 60 минут',
        serviceType: 'Студийная услуга с исполнителем',
        soldCount: 1,
        paidCount: 1,
        revenue: 2500,
        totalUses: 1,
        usedUses: 1,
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

  test('считает продажи, остаток и использование посещений', () async {
    final service = ServiceSalesService(_FakeRepository(), _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: true,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
    );

    expect(report.metrics.totalSold, 3);
    expect(report.metrics.totalPaid, 2);
    expect(report.metrics.totalRevenue, 22500);
    expect(report.metrics.averagePrice, 11250);
    expect(report.metrics.totalUses, 21);
    expect(report.metrics.usedUses, 6);
    expect(report.metrics.remainingUses, 15);
    expect(report.metrics.utilizationPercent, closeTo(6 * 100 / 21, 0.001));
    expect(report.services.first.serviceName, 'Пакет тренировок 10');
    expect(report.services.first.remainingUses, 15);
    expect(report.services.last.remainingUses, 0);
  });

  test('тренер не имеет доступа', () {
    final service = ServiceSalesService(_FakeRepository(), _NoopDatabase());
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
