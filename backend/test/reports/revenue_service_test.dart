import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/revenue_service.dart';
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

ReportSnapshotHeader _header(String month) {
  return ReportSnapshotHeader(
    id: 'snapshot-$month',
    reportCode: revenueReportCode,
    month: month,
    periodStart: '$month-01',
    periodEnd: '$month-28',
    timezone: 'Asia/Yekaterinburg',
    isFinal: true,
    generatedAt: DateTime.utc(2026, 3, 1, 5),
    generatedBy: null,
    rowCount: 1,
  );
}

class _FakeRepository implements ReportRepository {
  _FakeRepository(this.facts);

  final List<RevenueMonthFact> facts;
  String? lastStartMonth;
  String? lastEndMonth;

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
    if (reportCode != revenueReportCode) return null;
    if (monthStart == '2026-02-01') return _header('2026-02');
    if (monthStart == '2026-01-01') return _header('2026-01');
    return null;
  }

  @override
  Future<List<RevenueMonthFact>> getRevenueRows({
    required String startMonth,
    required String endMonth,
  }) async {
    lastStartMonth = startMonth;
    lastEndMonth = endMonth;
    return facts
        .where((fact) => fact.month.compareTo(startMonth.substring(0, 7)) >= 0)
        .where((fact) => fact.month.compareTo(endMonth.substring(0, 7)) <= 0)
        .toList();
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
  final admin = _user(id: 'admin-1', roles: ['admin']);
  final manager = _user(id: 'manager-1', roles: ['manager']);
  final trainer = _user(id: 'trainer-1', roles: ['trainer']);

  _FakeRepository repository() => _FakeRepository(const [
    RevenueMonthFact(
      month: '2026-02',
      saleId: 'sale-1',
      kind: 1,
      title: 'Пакет персональных тренировок',
      amount: 1000,
    ),
    RevenueMonthFact(
      month: '2026-02',
      saleId: 'sale-2',
      kind: 1,
      title: 'Пакет персональных тренировок',
      amount: 500,
    ),
    RevenueMonthFact(
      month: '2026-02',
      saleId: 'sale-3',
      kind: 2,
      title: 'Клубные карты',
      amount: 2000,
    ),
    RevenueMonthFact(
      month: '2026-01',
      saleId: 'sale-4',
      kind: 1,
      title: 'Абонемент на групповые занятия',
      amount: 3500,
    ),
  ]);

  test('сводка, структура, месяцы и сравнение с прошлым периодом', () async {
    final repo = repository();
    final service = RevenueService(repo, _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: true,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
    );

    expect(report.metrics.totalRevenue, 3500);
    expect(report.metrics.serviceRevenue, 1500);
    expect(report.metrics.clubCardRevenue, 2000);
    expect(report.metrics.paidSalesCount, 3);
    expect(report.metrics.serviceSalesCount, 2);
    expect(report.metrics.clubCardSalesCount, 1);
    expect(report.metrics.averageCheck, closeTo(3500 / 3, 0.001));
    expect(report.metrics.previousPeriodRevenue, 3500);
    expect(report.metrics.revenueGrowthPercent, 0);
    expect(report.isProvisional, isFalse);

    expect(report.breakdown.length, 2);
    expect(report.breakdown.first.label, 'Клубные карты');
    expect(report.breakdown.first.amount, 2000);
    expect(report.breakdown.first.count, 1);
    expect(
      report.breakdown.first.sharePercent,
      closeTo(2000 * 100 / 3500, 0.001),
    );
    expect(report.breakdown.last.label, 'Пакет персональных тренировок');
    expect(report.breakdown.last.count, 2);
    expect(
      report.breakdown.last.sharePercent,
      closeTo(1500 * 100 / 3500, 0.001),
    );

    expect(report.monthly.length, 1);
    expect(report.monthly.single.month, '2026-02');
    expect(report.monthly.single.totalRevenue, 3500);
    expect(report.monthly.single.paidSalesCount, 3);
    expect(repo.lastStartMonth, '2026-01-01');
    expect(repo.lastEndMonth, '2026-01-01');
  });

  test('менеджер допущен, тренер — нет', () async {
    final service = RevenueService(repository(), _NoopDatabase());
    await service.getReport(
      user: manager,
      audit: AuditContext.system(),
      canRebuild: false,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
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
