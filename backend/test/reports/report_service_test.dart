import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/report_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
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

const _trainerOne = TrainerLoadRow(
  trainerId: '11111111-1111-1111-1111-111111111111',
  trainerName: 'Иванова Анна',
  completedLessons: 2,
  completedMinutes: 120,
  plannedLessons: 4,
  cancelledLessons: 1,
  individualLessons: 1,
  groupLessons: 1,
  clientsStart: 2,
  clientsEnd: 3,
  activeClients: 4,
  serviceRevenue: 1000,
  clubCardRevenue: 500,
  totalRevenue: 1500,
  avgRevenuePerClient: 500,
);

const _trainerTwo = TrainerLoadRow(
  trainerId: '22222222-2222-2222-2222-222222222222',
  trainerName: 'Петров Пётр',
  completedLessons: 5,
  completedMinutes: 300,
  plannedLessons: 5,
  individualLessons: 2,
  groupLessons: 3,
  clientsEnd: 1,
  activeClients: 5,
  serviceRevenue: 2000,
  totalRevenue: 2000,
  avgRevenuePerClient: 2000,
);

ReportSnapshotHeader _header({required bool isFinal}) {
  return ReportSnapshotHeader(
    id: 'snapshot-1',
    reportCode: trainerLoadReportCode,
    month: '2026-11',
    periodStart: '2026-11-01',
    periodEnd: '2026-11-30',
    timezone: 'Asia/Yekaterinburg',
    isFinal: isFinal,
    generatedAt: DateTime.utc(2026, 12, 1, 3),
    generatedBy: null,
    rowCount: 2,
  );
}

class _FakeRepository implements ReportRepository {
  _FakeRepository({ReportSnapshotHeader? header})
    : header = header ?? _header(isFinal: true);

  ReportSnapshotHeader? header;
  final List<TrainerLoadRow> rows = const [_trainerOne, _trainerTwo];
  final Set<String> managedTrainerIds = {_trainerOne.trainerId};

  @override
  Future<String> getCenterTimezone() async => 'Asia/Yekaterinburg';

  @override
  Future<String> getCurrentMonth(String timezone) async => '2026-12';

  @override
  Future<ReportSnapshotHeader?> findSnapshot({
    required String reportCode,
    required String monthStart,
    Object? session,
  }) async {
    if (reportCode != trainerLoadReportCode) return null;
    if (monthStart != '2026-11-01') return null;
    return header;
  }

  @override
  Future<List<TrainerLoadRow>> getTrainerLoadRows(
    String snapshotId, {
    Object? session,
  }) async {
    return rows;
  }

  @override
  Future<Set<String>> getManagedTrainerIds(String managerId) async =>
      managedTrainerIds;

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
  final service = ReportService(_FakeRepository(), _NoopDatabase());

  group('ReportService: месяц', () {
    test('разбирает YYYY-MM и подставляет месяц по умолчанию', () {
      expect(
        ReportService.parseMonth('2026-12', fallbackMonth: '2026-11'),
        '2026-12',
      );
      expect(
        ReportService.parseMonth(null, fallbackMonth: '2026-11'),
        '2026-11',
      );
      expect(
        ReportService.parseMonth('  ', fallbackMonth: '2026-11'),
        '2026-11',
      );
    });

    test('отклоняет неверный формат и несуществующий месяц', () {
      expect(
        () => ReportService.parseMonth('2026-13', fallbackMonth: '2026-11'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ReportService.parseMonth('2026-1', fallbackMonth: '2026-11'),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => ReportService.parseMonth('декабрь', fallbackMonth: '2026-11'),
        throwsA(isA<ValidationException>()),
      );
    });

    test('предыдущий месяц переходит через границу года', () {
      expect(ReportService.previousMonth('2026-12'), '2026-11');
      expect(ReportService.previousMonth('2027-01'), '2026-12');
    });
  });

  group('ReportService: область видимости', () {
    test('администратор видит всех тренеров и общие итоги', () async {
      final report = await service.getTrainerLoad(
        user: _user(id: 'admin-1', roles: ['admin']),
        audit: AuditContext.system(),
        canRebuild: true,
        month: '2026-11',
      );

      expect(report.month, '2026-11');
      expect(report.isProvisional, isFalse);
      expect(report.canRebuild, isTrue);
      expect(report.rows.map((row) => row.trainerName), [
        'Петров Пётр',
        'Иванова Анна',
      ]);
      expect(report.totals.trainers, 2);
      expect(report.totals.completedLessons, 7);
      expect(report.totals.completedMinutes, 420);
      expect(report.totals.serviceRevenue, 3000);
      expect(report.totals.clubCardRevenue, 500);
      expect(report.totals.totalRevenue, 3500);
      expect(report.totals.clientsEnd, 4);
      expect(report.totals.avgRevenuePerClient, 875);
    });

    test('менеджер видит только закреплённых тренеров', () async {
      final report = await service.getTrainerLoad(
        user: _user(id: 'manager-1', roles: ['manager']),
        audit: AuditContext.system(),
        canRebuild: false,
        month: '2026-11',
      );

      expect(report.rows.single.trainerName, 'Иванова Анна');
      expect(report.totals.trainers, 1);
      expect(report.totals.completedLessons, 2);
      expect(report.totals.totalRevenue, 1500);
      expect(report.totals.avgRevenuePerClient, 500);
      expect(report.canRebuild, isFalse);
    });

    test('менеджер не может запросить чужого тренера', () async {
      expect(
        () => service.getTrainerLoad(
          user: _user(id: 'manager-1', roles: ['manager']),
          audit: AuditContext.system(),
          canRebuild: false,
          month: '2026-11',
          trainerId: _trainerTwo.trainerId,
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('тренер с выданным правом видит только себя', () async {
      final report = await service.getTrainerLoad(
        user: _user(id: _trainerOne.trainerId, roles: ['trainer']),
        audit: AuditContext.system(),
        canRebuild: false,
        month: '2026-11',
      );

      expect(report.rows.single.trainerId, _trainerOne.trainerId);
    });

    test('будущий месяц и некорректный trainer_id отклоняются', () async {
      expect(
        () => service.getTrainerLoad(
          user: _user(id: 'admin-1', roles: ['admin']),
          audit: AuditContext.system(),
          canRebuild: false,
          month: '2027-01',
        ),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => service.getTrainerLoad(
          user: _user(id: 'admin-1', roles: ['admin']),
          audit: AuditContext.system(),
          canRebuild: false,
          month: '2026-11',
          trainerId: 'не-uuid',
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('права reports: администратор — все, менеджер — просмотр', () {
      final admin = _user(id: 'admin-1', roles: ['admin']);
      final manager = _user(id: 'manager-1', roles: ['manager']);
      final trainer = _user(id: 'trainer-1', roles: ['trainer']);

      expect(AccessPolicy.allows(admin, 'reports.create'), isTrue);
      expect(AccessPolicy.allows(admin, 'reports.view'), isTrue);
      expect(AccessPolicy.allows(manager, 'reports.view'), isTrue);
      expect(AccessPolicy.allows(manager, 'reports.create'), isFalse);
      expect(AccessPolicy.allows(trainer, 'reports.view'), isFalse);
    });
  });

  group('ReportService: итоги', () {
    test('идеально пустой список даёт нули без деления на ноль', () {
      final totals = ReportService.totalsForRows(const []);

      expect(totals.trainers, 0);
      expect(totals.totalRevenue, 0);
      expect(totals.avgRevenuePerClient, 0);
    });

    test('средний доход считается по числу прикреплённых на конец', () {
      final totals = ReportService.totalsForRows(const [_trainerOne]);

      expect(totals.clientsStart, 2);
      expect(totals.clientsEnd, 3);
      expect(totals.avgRevenuePerClient, 500);
    });
  });
}
