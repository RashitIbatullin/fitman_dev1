import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/payroll_service.dart';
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
    if (reportCode != payrollReportCode) return null;
    if (monthStart != '2026-02-01') return null;
    return ReportSnapshotHeader(
      id: 'snapshot-2026-02',
      reportCode: payrollReportCode,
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
  Future<List<PayrollMonthFact>> getPayrollRows({
    required String startMonth,
    required String endMonth,
  }) async {
    return const [
      PayrollMonthFact(
        month: '2026-02',
        employeeId: 'employee-1',
        employeeName: 'Иванов Иван',
        workedMinutes: 60,
        lessonCount: 1,
        individualLessons: 0,
        groupLessons: 1,
      ),
      PayrollMonthFact(
        month: '2026-02',
        employeeId: 'employee-1',
        employeeName: 'Иванов Иван',
        workedMinutes: 60,
        lessonCount: 1,
        individualLessons: 1,
        groupLessons: 0,
      ),
      PayrollMonthFact(
        month: '2026-02',
        employeeId: 'employee-2',
        employeeName: 'Петров Пётр',
        workedMinutes: 60,
        lessonCount: 1,
        individualLessons: 0,
        groupLessons: 1,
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
  final admin = _user(id: 'admin-1', roles: ['admin']);
  final manager = _user(id: 'manager-1', roles: ['manager']);
  final trainer = _user(id: 'trainer-1', roles: ['trainer']);

  test('складывает месяцы по сотруднику и считает виды занятий', () async {
    final service = PayrollService(_FakeRepository(), _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: true,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
    );

    expect(report.metrics.totalEmployees, 2);
    expect(report.metrics.totalWorkedMinutes, 180);
    expect(report.metrics.totalLessons, 3);
    expect(report.metrics.totalIndividualLessons, 1);
    expect(report.metrics.totalGroupLessons, 2);
    expect(report.isProvisional, isFalse);

    expect(report.employees.length, 2);
    final first = report.employees.first;
    expect(first.employeeName, 'Иванов Иван');
    expect(first.workedMinutes, 120);
    expect(first.lessonCount, 2);
    expect(first.individualLessons, 1);
    expect(first.groupLessons, 1);
    expect(first.sharePercent, closeTo(120 * 100 / 180, 0.001));
    final second = report.employees.last;
    expect(second.employeeName, 'Петров Пётр');
    expect(second.workedMinutes, 60);
    expect(second.sharePercent, closeTo(60 * 100 / 180, 0.001));
  });

  test('менеджер допущен, тренер — нет', () async {
    final service = PayrollService(_FakeRepository(), _NoopDatabase());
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
