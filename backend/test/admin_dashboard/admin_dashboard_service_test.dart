import 'package:fitman_backend/modules/admin_dashboard/repositories/admin_dashboard_repository.dart';
import 'package:fitman_backend/modules/admin_dashboard/services/admin_dashboard_service.dart';
import 'package:fitman_backend/modules/audit/repositories/audit_repository.dart';
import 'package:fitman_backend/modules/audit/services/audit_query_service.dart';
import 'package:fitman_backend/modules/public_info/services/public_info_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:test/test.dart';

void main() {
  group('AdminDashboardService', () {
    test(
      'собирает показатели, занятия, закрытия и последние действия',
      () async {
        final service = AdminDashboardService(
          _FakeDashboardRepository(
            AdminDashboardData(
              center: const AdminDashboardCenterSnapshot(
                timezone: 'Asia/Yekaterinburg',
                isOpen: true,
                hasSchedule: true,
                isDayOff: false,
                localTime: '12:00',
                startTime: '08:00',
                endTime: '22:00',
              ),
              clientsActive: 120,
              clientsNewThisMonth: 8,
              staffActive: 12,
              groupsActive: 3,
              slotsActive: 6,
              lessonsToday: 9,
              leadsNew: 3,
              cardsActive: 45,
              cardsDebt: 2,
              cardsExpiringSoon: 4,
              equipmentActive: 18,
              maintenanceOpen: 5,
              closuresUpcoming: 1,
              upcomingLessons: [
                PublicScheduleLesson(
                  id: 'lesson-1',
                  title: 'Утренняя йога',
                  groupName: 'Утренняя йога',
                  roomName: 'Зал йоги',
                  trainerName: 'Иванова Анна',
                  startAt: DateTime.utc(2026, 12, 17, 7),
                  finishAt: DateTime.utc(2026, 12, 17, 8),
                  capacity: 10,
                  participants: 6,
                ),
              ],
              nearestClosure: AdminDashboardClosureData(
                title: 'Праздничный выходной',
                startsAt: DateTime.utc(2026, 12, 20, 3),
                endsAt: DateTime.utc(2026, 12, 21, 3),
              ),
            ),
          ),
          _FakePublicInfoService(
            CenterLoad(percent: 42, asOf: DateTime.utc(2026, 12, 17, 9)),
          ),
          _FakeAuditQueryService([
            AuditRecord(
              id: 'audit-1',
              tableName: 'client_club_cards',
              rowPk: 'card-1',
              rowLabel: 'CC-000001',
              action: 'UPDATE',
              changedAt: DateTime.utc(2026, 12, 17, 9, 30),
              changedByName: 'Администратор',
              source: 'web',
            ),
          ]),
        );

        final summary = await service.getSummary();

        expect(summary.centerTimezone, 'Asia/Yekaterinburg');
        expect(summary.center.isOpen, isTrue);
        expect(summary.center.statusText, 'Открыт до 22:00');
        expect(summary.center.loadPercent, 42);
        expect(summary.clients.activeCount, 120);
        expect(summary.clients.newThisMonth, 8);
        expect(summary.groups.activeCount, 3);
        expect(summary.clubCards.debtCount, 2);
        expect(summary.equipment.activeCount, 18);
        expect(summary.closures.upcomingCount, 1);
        expect(summary.closures.nearest?.title, 'Праздничный выходной');
        expect(summary.lessons.todayCount, 9);
        expect(summary.lessons.upcoming.single.title, 'Утренняя йога');
        expect(summary.recentAudit.single.tableName, 'client_club_cards');
        expect(summary.recentAudit.single.changedByName, 'Администратор');
      },
    );

    test('подбирает подпись состояния центра', () async {
      Future<String> statusFor(AdminDashboardCenterSnapshot center) async {
        final service = AdminDashboardService(
          _FakeDashboardRepository(
            AdminDashboardData(
              center: center,
              clientsActive: 0,
              clientsNewThisMonth: 0,
              staffActive: 0,
              groupsActive: 0,
              slotsActive: 0,
              lessonsToday: 0,
              leadsNew: 0,
              cardsActive: 0,
              cardsDebt: 0,
              cardsExpiringSoon: 0,
              equipmentActive: 0,
              maintenanceOpen: 0,
              closuresUpcoming: 0,
              upcomingLessons: const [],
            ),
          ),
          _FakePublicInfoService(
            CenterLoad(percent: 0, asOf: DateTime.utc(2026, 12, 17, 9)),
          ),
          _FakeAuditQueryService(const []),
        );
        return (await service.getSummary()).center.statusText;
      }

      expect(
        await statusFor(
          const AdminDashboardCenterSnapshot(
            timezone: 'Asia/Yekaterinburg',
            isOpen: true,
            hasSchedule: true,
            isDayOff: false,
            localTime: '12:00',
            startTime: '08:00',
            endTime: '22:00',
          ),
        ),
        'Открыт до 22:00',
      );
      expect(
        await statusFor(
          const AdminDashboardCenterSnapshot(
            timezone: 'Asia/Yekaterinburg',
            isOpen: false,
            hasSchedule: true,
            isDayOff: true,
            localTime: '12:00',
            startTime: '08:00',
            endTime: '22:00',
          ),
        ),
        'Сегодня выходной',
      );
      expect(
        await statusFor(
          const AdminDashboardCenterSnapshot(
            timezone: 'Asia/Yekaterinburg',
            isOpen: false,
            hasSchedule: true,
            isDayOff: false,
            localTime: '07:15',
            startTime: '08:00',
            endTime: '22:00',
          ),
        ),
        'Откроется в 08:00',
      );
      expect(
        await statusFor(
          const AdminDashboardCenterSnapshot(
            timezone: 'Asia/Yekaterinburg',
            isOpen: false,
            hasSchedule: true,
            isDayOff: false,
            localTime: '23:00',
            startTime: '08:00',
            endTime: '22:00',
          ),
        ),
        'Закрыт',
      );
      expect(
        await statusFor(
          const AdminDashboardCenterSnapshot(
            timezone: 'Asia/Yekaterinburg',
            isOpen: false,
            hasSchedule: false,
            isDayOff: false,
            localTime: '12:00',
          ),
        ),
        'Нет расписания на сегодня',
      );
      expect(
        await statusFor(
          const AdminDashboardCenterSnapshot(
            timezone: 'Asia/Yekaterinburg',
            isOpen: false,
            hasSchedule: true,
            isDayOff: false,
            localTime: '12:00',
            startTime: '08:00',
            endTime: '22:00',
            activeClosureTitle: 'Праздничный выходной',
          ),
        ),
        'Закрыт: Праздничный выходной',
      );
    });

    test('менеджерская сводка не запрашивает журнал аудита', () async {
      final service = AdminDashboardService(
        _FakeDashboardRepository(
          AdminDashboardData(
            center: const AdminDashboardCenterSnapshot(
              timezone: 'Asia/Yekaterinburg',
              isOpen: true,
              hasSchedule: true,
              isDayOff: false,
              localTime: '12:00',
              startTime: '08:00',
              endTime: '22:00',
            ),
            clientsActive: 10,
            clientsNewThisMonth: 2,
            staffActive: 4,
            groupsActive: 3,
            slotsActive: 5,
            lessonsToday: 1,
            leadsNew: 1,
            cardsActive: 5,
            cardsDebt: 0,
            cardsExpiringSoon: 0,
            equipmentActive: 8,
            maintenanceOpen: 0,
            closuresUpcoming: 0,
            upcomingLessons: const [],
          ),
        ),
        _FakePublicInfoService(
          CenterLoad(percent: 10, asOf: DateTime.utc(2026, 12, 17, 9)),
        ),
        _FakeAuditQueryService([
          AuditRecord(
            id: 'audit-1',
            tableName: 'users',
            rowPk: 'user-1',
            action: 'INSERT',
            changedAt: DateTime.utc(2026, 12, 17, 9, 30),
            source: 'web',
          ),
        ]),
      );

      final summary = await service.getSummary(includeAudit: false);

      expect(summary.recentAudit, isEmpty);
    });
  });
}

class _FakeDashboardRepository implements AdminDashboardRepository {
  _FakeDashboardRepository(this.data);

  final AdminDashboardData data;

  @override
  Future<AdminDashboardData> getData({
    String? managerId,
    String? trainerId,
  }) async => data;
}

class _FakePublicInfoService implements PublicInfoService {
  _FakePublicInfoService(this.load);

  final CenterLoad load;

  @override
  Future<CenterLoad> getCenterLoad() async => load;

  @override
  Future<List<PublicDirection>> getDirections() async => const [];

  @override
  Future<PublicSchedule> getSchedule({String? date}) {
    throw UnimplementedError();
  }

  @override
  Future<List<PublicStaffMember>> getStaff() async => const [];

  @override
  Future<List<PublicScheduleLesson>> getUpcomingLessons({int limit = 3}) async {
    return const [];
  }
}

class _FakeAuditQueryService implements AuditQueryService {
  _FakeAuditQueryService(this.items);

  final List<AuditRecord> items;

  @override
  Future<AuditPage> getPage({
    String? tableName,
    String? action,
    DateTime? from,
    DateTime? to,
    required int limit,
    required int offset,
  }) async {
    return AuditPage(
      items: items.take(limit).toList(),
      total: items.length,
      limit: limit,
      offset: offset,
    );
  }
}
