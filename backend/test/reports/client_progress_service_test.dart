import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_progress_service.dart';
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
  final lastDay = month == '2026-02' ? '28' : '31';
  return ReportSnapshotHeader(
    id: 'snapshot-$month',
    reportCode: clientProgressReportCode,
    month: month,
    periodStart: '$month-01',
    periodEnd: '$month-$lastDay',
    timezone: 'Asia/Yekaterinburg',
    isFinal: true,
    generatedAt: DateTime.utc(2026, 3, 1, 5),
    generatedBy: null,
    rowCount: 2,
  );
}

ClientProgressMonthFact _fact({
  required String month,
  required String clientId,
  required String clientName,
  int planned = 0,
  int attended = 0,
  int missed = 0,
  double? weightStart,
  double? weightEnd,
  int? waistStart,
  int? waistEnd,
  int? chestStart,
  int? chestEnd,
  int? hipsStart,
  int? hipsEnd,
  int? shouldersStart,
  int? shouldersEnd,
  int consumed = 0,
  int burned = 0,
}) {
  return ClientProgressMonthFact(
    month: month,
    clientId: clientId,
    clientName: clientName,
    plannedLessons: planned,
    attendedLessons: attended,
    missedLessons: missed,
    weightStart: weightStart,
    weightEnd: weightEnd,
    shouldersStart: shouldersStart,
    shouldersEnd: shouldersEnd,
    breastStart: chestStart,
    breastEnd: chestEnd,
    waistStart: waistStart,
    waistEnd: waistEnd,
    hipsStart: hipsStart,
    hipsEnd: hipsEnd,
    caloriesConsumed: consumed,
    caloriesBurned: burned,
  );
}

class _FakeRepository implements ReportRepository {
  _FakeRepository({required this.clientFacts, this.trainerFacts = const []});

  final List<ClientProgressMonthFact> clientFacts;
  final List<ClientProgressTrainerFact> trainerFacts;
  final Map<String, ReportSnapshotHeader> headers = {
    '2026-01-01': _header('2026-01'),
    '2026-02-01': _header('2026-02'),
  };

  String? lastManagerId;
  String? lastTrainerId;
  String? lastClientId;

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
    if (reportCode != clientProgressReportCode) return null;
    return headers[monthStart];
  }

  @override
  Future<List<ClientProgressMonthFact>> getClientProgressRows({
    required String startMonth,
    required String endMonth,
    String? clientId,
    String? managerId,
  }) async {
    lastManagerId = managerId;
    lastClientId = clientId;
    return clientFacts
        .where((fact) => clientId == null || fact.clientId == clientId)
        .toList();
  }

  @override
  Future<List<ClientProgressTrainerFact>> getClientProgressTrainerRows({
    required String startMonth,
    required String endMonth,
    String? clientId,
    String? trainerId,
    String? managerId,
  }) async {
    lastManagerId = managerId;
    lastTrainerId = trainerId;
    lastClientId = clientId;
    return trainerFacts
        .where((fact) => trainerId == null || fact.trainerId == trainerId)
        .where((fact) => clientId == null || fact.clientId == clientId)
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
  final trainer = _user(
    id: '33333333-3333-3333-3333-333333333333',
    roles: ['trainer'],
  );

  late _FakeRepository repository;
  late ClientProgressService service;

  setUp(() {
    repository = _FakeRepository(
      clientFacts: [
        _fact(
          month: '2026-01',
          clientId: '11111111-1111-1111-1111-111111111111',
          clientName: 'Иванов Иван',
          planned: 4,
          attended: 3,
          missed: 1,
          weightStart: 80,
          weightEnd: 79,
          waistStart: 90,
          waistEnd: 88,
          chestStart: 100,
          chestEnd: 99,
          hipsStart: 100,
          hipsEnd: 100,
          shouldersStart: 40,
          shouldersEnd: 40,
          consumed: 2000,
          burned: 2200,
        ),
        _fact(
          month: '2026-02',
          clientId: '11111111-1111-1111-1111-111111111111',
          clientName: 'Иванов Иван',
          planned: 4,
          attended: 4,
          weightStart: 79,
          weightEnd: 78,
          waistStart: 88,
          waistEnd: 86,
          chestStart: 99,
          chestEnd: 98,
          hipsStart: 100,
          hipsEnd: 99,
          shouldersStart: 40,
          shouldersEnd: 39,
          consumed: 1900,
          burned: 2100,
        ),
        _fact(
          month: '2026-01',
          clientId: '22222222-2222-2222-2222-222222222222',
          clientName: 'Петров Пётр',
          planned: 2,
          attended: 0,
          missed: 2,
        ),
        _fact(
          month: '2026-02',
          clientId: '22222222-2222-2222-2222-222222222222',
          clientName: 'Петров Пётр',
          planned: 2,
          attended: 2,
        ),
      ],
      trainerFacts: const [
        ClientProgressTrainerFact(
          month: '2026-01',
          clientId: '11111111-1111-1111-1111-111111111111',
          trainerId: '33333333-3333-3333-3333-333333333333',
          plannedLessons: 4,
          attendedLessons: 3,
          missedLessons: 1,
        ),
        ClientProgressTrainerFact(
          month: '2026-02',
          clientId: '11111111-1111-1111-1111-111111111111',
          trainerId: '33333333-3333-3333-3333-333333333333',
          plannedLessons: 4,
          attendedLessons: 4,
          missedLessons: 0,
        ),
      ],
    );
    service = ClientProgressService(repository, _NoopDatabase());
  });

  test('сводка периода считает посещаемость, недели, вес и калории', () async {
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: true,
      startDate: '2026-01-01',
      endDate: '2026-02-28',
    );

    expect(report.metrics.plannedLessons, 12);
    expect(report.metrics.attendedLessons, 9);
    expect(report.metrics.missedLessons, 3);
    expect(report.metrics.attendancePercent, 75);
    expect(report.metrics.activeClients, 2);
    expect(
      report.metrics.avgLessonsPerWeekPerClient,
      closeTo(9 * 7 / 59 / 2, 0.001),
    );
    expect(report.metrics.clientsWithMeasurements, 1);
    expect(report.metrics.avgWeightChange, -2);
    expect(report.metrics.avgWaistChange, -4);
    expect(report.metrics.caloriesConsumed, 3900);
    expect(report.metrics.caloriesBurned, 4300);
    expect(report.metrics.calorieBalance, -400);
    expect(report.isProvisional, isFalse);

    expect(report.chartData.length, 2);
    expect(report.chartData.first.plannedLessons, 6);
    expect(report.chartData.first.attendedLessons, 3);
    expect(report.chartData.first.attendancePercent, 50);
    expect(report.chartData.first.calorieBalance, -200);
    expect(report.chartData.last.attendancePercent, 100);

    expect(report.clients.length, 2);
    final first = report.clients.first;
    expect(first.clientId, '11111111-1111-1111-1111-111111111111');
    expect(first.plannedLessons, 8);
    expect(first.attendedLessons, 7);
    expect(first.attendancePercent, 87.5);
    expect(first.weightStart, 80);
    expect(first.weightEnd, 78);
    expect(first.weightChange, -2);
    expect(first.waistChange, -4);
    expect(first.chestChange, -2);
    expect(first.hipsChange, -1);
    expect(first.shouldersChange, -1);
    expect(first.caloriesConsumed, 3900);
    expect(first.calorieBalance, -400);
    expect(repository.lastManagerId, isNull);
  });

  test('менеджер получает только свою область видимости', () async {
    await service.getReport(
      user: manager,
      audit: AuditContext.system(),
      canRebuild: false,
      startDate: '2026-01-01',
      endDate: '2026-02-28',
    );

    expect(repository.lastManagerId, 'manager-1');
  });

  test(
    'фильтр тренера считает занятия по тренеру и оставляет его клиентов',
    () async {
      final report = await service.getReport(
        user: admin,
        audit: AuditContext.system(),
        canRebuild: false,
        startDate: '2026-01-01',
        endDate: '2026-02-28',
        trainerId: '33333333-3333-3333-3333-333333333333',
      );

      expect(report.metrics.plannedLessons, 8);
      expect(report.metrics.attendedLessons, 7);
      expect(report.metrics.missedLessons, 1);
      expect(report.metrics.activeClients, 1);
      expect(report.clients.length, 1);
      expect(
        report.clients.single.clientId,
        '11111111-1111-1111-1111-111111111111',
      );
      expect(report.clients.single.weightChange, -2);
      expect(repository.lastTrainerId, '33333333-3333-3333-3333-333333333333');
    },
  );

  test('фильтр клиента передаётся в выборку и оставляет выбранного', () async {
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: false,
      startDate: '2026-01-01',
      endDate: '2026-02-28',
      clientId: '22222222-2222-2222-2222-222222222222',
    );

    expect(repository.lastClientId, '22222222-2222-2222-2222-222222222222');
    expect(report.clients.length, 1);
    expect(
      report.clients.single.clientId,
      '22222222-2222-2222-2222-222222222222',
    );
    expect(report.clients.single.weightChange, isNull);
    expect(report.metrics.clientsWithMeasurements, 0);
  });

  test('некорректный фильтр и тренер без прав отклоняются', () async {
    expect(
      () => service.getReport(
        user: admin,
        audit: AuditContext.system(),
        canRebuild: false,
        startDate: '2026-01-01',
        endDate: '2026-02-28',
        trainerId: 'не-uuid',
      ),
      throwsA(isA<ValidationException>()),
    );
    expect(
      () => service.getReport(
        user: trainer,
        audit: AuditContext.system(),
        canRebuild: false,
        startDate: '2026-01-01',
        endDate: '2026-02-28',
      ),
      throwsA(isA<ForbiddenException>()),
    );
  });
}
