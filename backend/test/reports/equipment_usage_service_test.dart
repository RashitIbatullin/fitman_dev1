import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/equipment_usage_service.dart';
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

EquipmentUsageMonthFact _fact({
  required String month,
  required String typeId,
  required String typeName,
  int items = 1,
  int bookable = 0,
  int usage = 0,
  double condition = 5,
  int bookings = 0,
  double bookingHours = 0,
  int maintenance = 0,
  double maintenanceHours = 0,
}) {
  return EquipmentUsageMonthFact(
    month: month,
    typeId: typeId,
    typeName: typeName,
    itemsCount: items,
    bookableCount: bookable,
    usageHours: usage,
    averageCondition: condition,
    bookingCount: bookings,
    bookingHours: bookingHours,
    maintenanceCount: maintenance,
    maintenanceHours: maintenanceHours,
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
    if (reportCode != equipmentUsageReportCode) return null;
    if (monthStart != '2026-01-01' && monthStart != '2026-02-01') return null;
    return ReportSnapshotHeader(
      id: 'snapshot-2026-02',
      reportCode: equipmentUsageReportCode,
      month: monthStart.substring(0, 7),
      periodStart: monthStart,
      periodEnd: '$monthStart'.substring(0, 8) + '28',
      timezone: 'Asia/Yekaterinburg',
      isFinal: true,
      generatedAt: DateTime.utc(2026, 3, 1, 5),
      generatedBy: null,
      rowCount: 2,
    );
  }

  @override
  Future<List<EquipmentUsageMonthFact>> getEquipmentUsageRows({
    required String startMonth,
    required String endMonth,
    String? typeId,
  }) async {
    return [
      _fact(
        month: '2026-01',
        typeId: '11111111-1111-1111-1111-111111111111',
        typeName: 'Беговая дорожка',
        items: 2,
        bookable: 2,
        usage: 10,
        condition: 4,
        bookings: 2,
        bookingHours: 3,
        maintenance: 1,
        maintenanceHours: 2,
      ),
      _fact(
        month: '2026-02',
        typeId: '11111111-1111-1111-1111-111111111111',
        typeName: 'Беговая дорожка',
        items: 3,
        bookable: 2,
        usage: 15,
        condition: 5,
        bookings: 1,
        bookingHours: 1.5,
        maintenance: 0,
        maintenanceHours: 0,
      ),
      _fact(
        month: '2026-02',
        typeId: '22222222-2222-2222-2222-222222222222',
        typeName: 'Велотренажёр',
        items: 1,
        bookable: 1,
        usage: 20,
        condition: 3,
        bookings: 2,
        bookingHours: 4,
        maintenance: 2,
        maintenanceHours: 3,
      ),
    ].where((fact) => typeId == null || fact.typeId == typeId).toList();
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

  test('последние остатки и суммы броней/обслуживания за период', () async {
    final service = EquipmentUsageService(_FakeRepository(), _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: true,
      startDate: '2026-01-01',
      endDate: '2026-02-28',
    );

    expect(report.metrics.totalTypes, 2);
    expect(report.metrics.totalItems, 4);
    expect(report.metrics.totalBookable, 3);
    expect(report.metrics.totalUsageHours, 35);
    expect(
      report.metrics.averageCondition,
      closeTo((5 * 3 + 3 * 1) / 4, 0.001),
    );
    expect(report.metrics.totalBookingCount, 5);
    expect(report.metrics.totalBookingHours, 8.5);
    expect(report.metrics.totalMaintenanceCount, 3);
    expect(report.metrics.totalMaintenanceHours, 5);
    expect(report.isProvisional, isFalse);

    expect(report.types.length, 2);
    final treadmill = report.types.firstWhere(
      (item) => item.typeName == 'Беговая дорожка',
    );
    expect(treadmill.itemsCount, 3);
    expect(treadmill.bookingCount, 3);
    expect(treadmill.bookingHours, 4.5);
    expect(treadmill.maintenanceCount, 1);
    expect(report.types.first.typeName, 'Велотренажёр');
  });

  test('менеджер допущен, тренер — нет', () async {
    final service = EquipmentUsageService(_FakeRepository(), _NoopDatabase());
    await service.getReport(
      user: manager,
      audit: AuditContext.system(),
      canRebuild: false,
      startDate: '2026-01-01',
      endDate: '2026-02-28',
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

  test('фильтр по типу оборудования оставляет только выбранный тип', () async {
    final service = EquipmentUsageService(_FakeRepository(), _NoopDatabase());
    final report = await service.getReport(
      user: admin,
      audit: AuditContext.system(),
      canRebuild: false,
      startDate: '2026-01-01',
      endDate: '2026-02-28',
      typeId: '22222222-2222-2222-2222-222222222222',
    );

    expect(report.types.length, 1);
    expect(report.types.single.typeName, 'Велотренажёр');
    expect(report.metrics.totalTypes, 1);
    expect(report.metrics.totalItems, 1);
    expect(report.metrics.totalUsageHours, 20);
  });
}
