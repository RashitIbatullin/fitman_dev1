import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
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

ReportSnapshotHeader _header(String month, {bool isFinal = true, int day = 1}) {
  final start = '$month-01';
  final lastDay = switch (month) {
    '2026-02' => '28',
    '2026-04' => '30',
    _ => '31',
  };
  return ReportSnapshotHeader(
    id: 'snapshot-$month',
    reportCode: clientDynamicsReportCode,
    month: month,
    periodStart: start,
    periodEnd: '$month-$lastDay',
    timezone: 'Asia/Yekaterinburg',
    isFinal: isFinal,
    generatedAt: DateTime.utc(2026, 4, 1, 5, day),
    generatedBy: null,
    rowCount: 10,
  );
}

class _FakeRepository implements ReportRepository {
  _FakeRepository({
    required this.headers,
    required this.rows,
    this.activeCount = 0,
  });

  final Map<String, ReportSnapshotHeader> headers;
  final List<ClientDynamicsMonth> rows;
  final int activeCount;

  String? lastManagerId;

  @override
  Future<String> getCenterTimezone() async => 'Asia/Yekaterinburg';

  @override
  Future<String> getCurrentMonth(String timezone) async => '2026-04';

  @override
  Future<ReportSnapshotHeader?> findSnapshot({
    required String reportCode,
    required String monthStart,
    Object? session,
  }) async {
    if (reportCode != clientDynamicsReportCode) return null;
    return headers[monthStart.substring(0, 7)];
  }

  @override
  Future<List<ClientDynamicsMonth>> getClientDynamicsMonths({
    required String startMonth,
    required String endMonth,
    String? managerId,
  }) async {
    lastManagerId = managerId;
    return rows;
  }

  @override
  Future<int> getClientDynamicsActiveClientsCount({
    required String startMonth,
    required String endMonth,
    String? managerId,
  }) async {
    lastManagerId = managerId;
    return activeCount;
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

  group('ClientDynamicsService: период', () {
    test('полный квартал разворачивается в три месяца', () {
      final period = ClientDynamicsService.parsePeriod(
        startDate: '2026-01-01',
        endDate: '2026-03-31',
        currentMonth: '2026-04',
      );

      expect(period.months, ['2026-01-01', '2026-02-01', '2026-03-01']);
      expect(period.startMonth, '2026-01-01');
      expect(period.endMonth, '2026-03-01');
    });

    test('отклоняет неполные месяцы, обратные даты и будущее', () {
      expect(
        () => ClientDynamicsService.parsePeriod(
          startDate: '2026-01-02',
          endDate: '2026-03-31',
          currentMonth: '2026-04',
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ClientDynamicsService.parsePeriod(
          startDate: '2026-01-01',
          endDate: '2026-03-30',
          currentMonth: '2026-04',
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ClientDynamicsService.parsePeriod(
          startDate: '2026-03-01',
          endDate: '2026-02-28',
          currentMonth: '2026-04',
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ClientDynamicsService.parsePeriod(
          startDate: '2026-05-01',
          endDate: '2026-05-31',
          currentMonth: '2026-04',
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ClientDynamicsService.parsePeriod(
          startDate: '2026-1-1',
          endDate: '2026-01-31',
          currentMonth: '2026-04',
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('ClientDynamicsService: показатели', () {
    late _FakeRepository repository;
    late ClientDynamicsService service;

    setUp(() {
      repository = _FakeRepository(
        headers: {
          '2026-01': _header('2026-01'),
          '2026-02': _header('2026-02'),
          '2026-03': _header('2026-03'),
        },
        rows: const [
          ClientDynamicsMonth(
            month: '2026-01',
            newClients: 2,
            activeClients: 5,
            churnedClients: 1,
            totalClientsEnd: 100,
          ),
          ClientDynamicsMonth(
            month: '2026-02',
            newClients: 3,
            activeClients: 6,
            churnedClients: 2,
            totalClientsEnd: 101,
          ),
          ClientDynamicsMonth(
            month: '2026-03',
            newClients: 1,
            activeClients: 4,
            churnedClients: 3,
            totalClientsEnd: 102,
          ),
        ],
        activeCount: 9,
      );
      service = ClientDynamicsService(repository, _NoopDatabase());
    });

    test(
      'активные за период — уникальные, ушедшие и итог — последний месяц',
      () async {
        final report = await service.getReport(
          user: admin,
          audit: AuditContext.system(),
          canRebuild: true,
          startDate: '2026-01-01',
          endDate: '2026-03-31',
        );

        expect(report.metrics.newClients, 6);
        expect(report.metrics.activeClients, 9);
        expect(report.metrics.churnedClients, 3);
        expect(report.metrics.totalClientsEnd, 102);
        expect(report.chartData.map((month) => month.month), [
          '2026-01',
          '2026-02',
          '2026-03',
        ]);
        expect(report.chartData.first.activeClients, 5);
        expect(report.churnDays, 30);
        expect(report.isProvisional, isFalse);
        expect(report.canRebuild, isTrue);
        expect(report.generatedAt, DateTime.utc(2026, 4, 1, 5, 1));
        expect(repository.lastManagerId, isNull);
      },
    );

    test('менеджер получает выборку только по своему manager_id', () async {
      final report = await service.getReport(
        user: manager,
        audit: AuditContext.system(),
        canRebuild: false,
        startDate: '2026-01-01',
        endDate: '2026-03-31',
      );

      expect(report.metrics.newClients, 6);
      expect(repository.lastManagerId, 'manager-1');
      expect(report.canRebuild, isFalse);
    });

    test('тренеру без права менеджера отчёт запрещён', () async {
      expect(
        () => service.getReport(
          user: trainer,
          audit: AuditContext.system(),
          canRebuild: false,
          startDate: '2026-01-01',
          endDate: '2026-03-31',
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('период с текущим месяцем помечается предварительным', () async {
      final currentRepo = _FakeRepository(
        headers: {
          '2026-03': _header('2026-03'),
          '2026-04': _header('2026-04', isFinal: false),
        },
        rows: const [
          ClientDynamicsMonth(month: '2026-03', totalClientsEnd: 102),
          ClientDynamicsMonth(month: '2026-04', totalClientsEnd: 103),
        ],
      );
      final currentService = ClientDynamicsService(
        currentRepo,
        _NoopDatabase(),
      );

      final report = await currentService.getReport(
        user: admin,
        audit: AuditContext.system(),
        canRebuild: false,
        startDate: '2026-03-01',
        endDate: '2026-04-30',
      );

      expect(report.isProvisional, isTrue);
      expect(report.metrics.totalClientsEnd, 103);
    });

    test('пустой месяц в выборке даёт нулевую точку графика', () async {
      final emptyRepo = _FakeRepository(
        headers: {'2026-01': _header('2026-01'), '2026-02': _header('2026-02')},
        rows: const [
          ClientDynamicsMonth(
            month: '2026-01',
            newClients: 2,
            activeClients: 5,
            churnedClients: 1,
            totalClientsEnd: 100,
          ),
        ],
        activeCount: 5,
      );
      final emptyService = ClientDynamicsService(emptyRepo, _NoopDatabase());

      final report = await emptyService.getReport(
        user: admin,
        audit: AuditContext.system(),
        canRebuild: false,
        startDate: '2026-01-01',
        endDate: '2026-02-28',
      );

      expect(report.chartData.length, 2);
      expect(report.chartData.last.month, '2026-02');
      expect(report.chartData.last.totalClientsEnd, 0);
      expect(report.metrics.churnedClients, 0);
      expect(report.metrics.totalClientsEnd, 0);
    });
  });
}
