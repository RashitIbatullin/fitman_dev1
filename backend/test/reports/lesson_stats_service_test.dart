import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/lesson_stats_service.dart';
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
    reportCode: lessonStatsReportCode,
    month: month,
    periodStart: '$month-01',
    periodEnd: '$month-31',
    timezone: 'Asia/Yekaterinburg',
    isFinal: true,
    generatedAt: DateTime.utc(2026, 3, 1, 5),
    generatedBy: null,
    rowCount: 2,
  );
}

LessonStatsMonthFact _fact({
  required String lessonId,
  int weekday = 1,
  int hour = 10,
  int format = 3,
  String? roomId = '11111111-1111-1111-1111-111111111111',
  String goal = 'Снижение веса и оздоровление',
  bool cancelled = false,
  bool rescheduled = false,
  bool completed = false,
  int participants = 0,
}) {
  return LessonStatsMonthFact(
    month: '2026-02',
    lessonId: lessonId,
    weekday: weekday,
    startHour: hour,
    format: format,
    roomId: roomId,
    goalName: goal,
    isCancelled: cancelled,
    isRescheduled: rescheduled,
    isCompleted: completed,
    groupParticipants: participants,
  );
}

class _FakeRepository implements ReportRepository {
  _FakeRepository(this.facts);

  final List<LessonStatsMonthFact> facts;
  int? lastFormat;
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
    if (reportCode != lessonStatsReportCode) return null;
    if (monthStart == '2026-02-01') return _header('2026-02');
    return null;
  }

  @override
  Future<List<LessonStatsMonthFact>> getLessonStatsRows({
    required String startMonth,
    required String endMonth,
    int? format,
    String? roomId,
  }) async {
    lastFormat = format;
    lastRoomId = roomId;
    return facts
        .where((fact) => format == null || fact.format == format)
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

  _FakeRepository repository(List<LessonStatsMonthFact> facts) =>
      _FakeRepository(facts);

  test('сводка: отмены, переносы, группы и распределения', () async {
    final repo = repository([
      _fact(
        lessonId: 'lesson-1',
        format: 3,
        hour: 10,
        completed: true,
        participants: 8,
        goal: 'Снижение веса и оздоровление',
      ),
      _fact(
        lessonId: 'lesson-2',
        format: 3,
        hour: 19,
        completed: true,
        participants: 12,
        weekday: 5,
        goal: 'Снижение веса и оздоровление',
      ),
      _fact(
        lessonId: 'lesson-3',
        format: 2,
        hour: 18,
        completed: true,
        participants: 4,
        weekday: 2,
        goal: 'Поддержание формы и улучшение рельефа',
      ),
      _fact(
        lessonId: 'lesson-4',
        format: 1,
        hour: 13,
        cancelled: true,
        goal: 'Набор мышечной массы и силы',
      ),
      _fact(
        lessonId: 'lesson-5',
        format: 1,
        hour: 8,
        rescheduled: true,
        goal: 'Набор мышечной массы и силы',
      ),
      _fact(
        lessonId: 'lesson-6',
        format: 2,
        hour: 23,
        completed: true,
        participants: 2,
        goal: 'Без цели',
        roomId: '22222222-2222-2222-2222-222222222222',
      ),
    ]);
    final service = LessonStatsService(repo, _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: true,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
    );

    expect(report.metrics.totalLessons, 6);
    expect(report.metrics.canceledLessons, 1);
    expect(report.metrics.rescheduledLessons, 1);
    expect(report.metrics.canceledOrRescheduledLessons, 2);
    expect(
      report.metrics.canceledOrRescheduledPercent,
      closeTo(100 / 3, 0.001),
    );
    expect(report.metrics.completedGroupLessons, 4);
    expect(report.metrics.groupParticipants, 26);
    expect(report.metrics.averageGroupParticipants, 6.5);
    expect(report.metrics.totalLessons, 6);

    expect(report.formatDistribution.length, 3);
    final group = report.formatDistribution.firstWhere(
      (item) => item.key == 'format:3',
    );
    expect(group.count, 2);
    expect(group.sharePercent, closeTo(100 / 3, 0.001));
    final individual = report.formatDistribution.firstWhere(
      (item) => item.key == 'format:1',
    );
    expect(individual.count, 2);

    final weightLoss = report.goalDistribution.firstWhere(
      (item) => item.label == 'Снижение веса и оздоровление',
    );
    expect(weightLoss.count, 2);
    expect(
      report.goalDistribution
          .firstWhere((item) => item.label == 'Набор мышечной массы и силы')
          .count,
      2,
    );
    expect(
      report.goalDistribution.any((item) => item.label == 'Без цели'),
      isTrue,
    );

    LessonStatsHeatCell cell(int weekday, int slot) => report.heatmap
        .firstWhere((item) => item.weekday == weekday && item.timeSlot == slot);
    expect(report.heatmap.length, 28);
    expect(cell(1, 0).lessons, 2);
    expect(cell(5, 2).lessons, 1);
    expect(cell(2, 2).lessons, 1);
    expect(cell(1, 3).lessons, 1);
    expect(cell(1, 1).lessons, 0);
  });

  test('фильтры формата и зала передаются в выборку', () async {
    final repo = repository([
      _fact(
        lessonId: 'lesson-1',
        format: 1,
        roomId: '11111111-1111-1111-1111-111111111111',
      ),
      _fact(
        lessonId: 'lesson-2',
        format: 2,
        roomId: '22222222-2222-2222-2222-222222222222',
      ),
    ]);
    final service = LessonStatsService(repo, _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: false,
      startDate: '2026-02-01',
      endDate: '2026-02-28',
      format: 2,
      roomId: '22222222-2222-2222-2222-222222222222',
    );

    expect(repo.lastFormat, 2);
    expect(repo.lastRoomId, '22222222-2222-2222-2222-222222222222');
    expect(report.metrics.totalLessons, 1);
    expect(
      report.formatDistribution.firstWhere((x) => x.key == 'format:2').count,
      1,
    );
    expect(
      report.formatDistribution.firstWhere((x) => x.key == 'format:1').count,
      0,
    );
  });

  test(
    'менеджер допущен, тренер запрещён, неверный формат отклоняется',
    () async {
      final repo = repository([]);
      final service = LessonStatsService(repo, _NoopDatabase());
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
          format: 9,
        ),
        throwsA(isA<ValidationException>()),
      );
    },
  );
}
