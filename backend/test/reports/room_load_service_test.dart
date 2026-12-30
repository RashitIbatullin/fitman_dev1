import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/room_load_service.dart';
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
  _FakeRepository(this.facts);

  final List<RoomLoadMonthFact> facts;
  String? lastRoomId;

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
    if (reportCode != roomLoadReportCode) return null;
    if (monthStart != '2026-02-01') return null;
    return ReportSnapshotHeader(
      id: 'snapshot-2026-02',
      reportCode: roomLoadReportCode,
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
  Future<List<RoomLoadMonthFact>> getRoomLoadRows({
    required String startMonth,
    required String endMonth,
    String? roomId,
  }) async {
    lastRoomId = roomId;
    return facts
        .where((fact) => roomId == null || fact.roomId == roomId)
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

  final facts = const [
    RoomLoadMonthFact(
      month: '2026-02',
      roomId: '11111111-1111-1111-1111-111111111111',
      roomName: 'Зал групповых программ',
      capacity: 40,
      lessonCount: 2,
      lessonMinutes: 120,
      participants: 10,
    ),
    RoomLoadMonthFact(
      month: '2026-02',
      roomId: '22222222-2222-2222-2222-222222222222',
      roomName: 'Студия йоги',
      capacity: 15,
      lessonCount: 2,
      lessonMinutes: 120,
      participants: 24,
    ),
    RoomLoadMonthFact(
      month: '2026-02',
      roomId: '33333333-3333-3333-3333-333333333333',
      roomName: 'Бассейн 25м',
      capacity: 20,
      lessonCount: 0,
      lessonMinutes: 0,
      participants: 0,
    ),
  ];

  test('считает часы, участников, заполняемость и долю залов', () async {
    final repo = _FakeRepository(facts);
    final service = RoomLoadService(repo, _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: true,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
    );

    expect(report.metrics.totalLessons, 4);
    expect(report.metrics.totalMinutes, 240);
    expect(report.metrics.totalParticipants, 34);
    expect(report.metrics.roomsUsed, 2);
    expect(report.metrics.roomsTotal, 3);
    expect(
      report.metrics.averageOccupancyPercent,
      closeTo(34 * 100 / (2 * 40 + 2 * 15), 0.001),
    );
    expect(report.rooms.length, 3);
    expect(report.rooms.first.roomName, 'Зал групповых программ');
    expect(report.rooms.first.occupancyPercent, 12.5);
    expect(report.rooms.first.sharePercent, 50);
    expect(report.rooms.last.roomName, 'Бассейн 25м');
    expect(report.rooms.last.lessonCount, 0);
    expect(report.rooms.last.occupancyPercent, 0);
    expect(repo.lastRoomId, isNull);
  });

  test('фильтр зала передаётся в выборку', () async {
    final repo = _FakeRepository(facts);
    final service = RoomLoadService(repo, _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: false,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
      roomId: '22222222-2222-2222-2222-222222222222',
    );

    expect(repo.lastRoomId, '22222222-2222-2222-2222-222222222222');
    expect(report.rooms.length, 1);
    expect(report.rooms.single.roomName, 'Студия йоги');
    expect(report.metrics.totalParticipants, 24);
    expect(report.metrics.averageOccupancyPercent, 80);
  });

  test('менеджер допущен, тренер — нет, неверный зал отклоняется', () async {
    final service = RoomLoadService(_FakeRepository(facts), _NoopDatabase());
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
    expect(
      () => service.getReport(
        user: admin,
        audit: AuditContext.system(),
        canRebuild: false,
        startDate: '2026-02-01',
        endDate: '2026-02-28',
        roomId: 'bad',
      ),
      throwsA(isA<ValidationException>()),
    );
  });
}
