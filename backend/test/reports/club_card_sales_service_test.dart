import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/club_card_sales_service.dart';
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
    if (reportCode != clubCardSalesReportCode) return null;
    if (monthStart != '2026-02-01') return null;
    return ReportSnapshotHeader(
      id: 'snapshot',
      reportCode: clubCardSalesReportCode,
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
  Future<List<ClubCardSalesMonthFact>> getClubCardSalesRows({
    required String startMonth,
    required String endMonth,
  }) async {
    return const [
      ClubCardSalesMonthFact(
        month: '2026-02',
        tariffId: 'tariff-1',
        tariffName: 'Полный доступ',
        soldCount: 2,
        paidCount: 1,
        revenue: 36000,
      ),
      ClubCardSalesMonthFact(
        month: '2026-02',
        tariffId: 'tariff-2',
        tariffName: 'Старт',
        soldCount: 1,
        paidCount: 1,
        revenue: 4000,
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

  test('считает продажи, оплату, выручку и доли тарифов', () async {
    final service = ClubCardSalesService(_FakeRepository(), _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: true,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
    );

    expect(report.metrics.totalSold, 3);
    expect(report.metrics.totalPaid, 2);
    expect(report.metrics.totalRevenue, 40000);
    expect(report.metrics.averagePrice, 20000);
    expect(report.tariffs.first.tariffName, 'Полный доступ');
    expect(report.tariffs.first.revenue, 36000);
    expect(report.tariffs.first.sharePercent, 90);
    expect(report.monthly.single.paidCount, 2);
  });

  test('тренер не имеет доступа', () {
    final service = ClubCardSalesService(_FakeRepository(), _NoopDatabase());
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
