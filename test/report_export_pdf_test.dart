import 'package:fitman_app/modules/reports/reports_export.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'PDF-отчёт находит шрифт в runner-приложении с пакетом fitman_app',
    () async {
      final report = TrainerLoadReport(
        month: '2026-11',
        periodStart: '2026-11-01',
        periodEnd: '2026-11-30',
        timezone: 'Asia/Yekaterinburg',
        generatedAt: DateTime.utc(2026, 12, 1, 3, 30),
        rows: const [
          TrainerLoadRow(
            trainerId: '11111111-1111-1111-1111-111111111111',
            trainerName: 'Иванова Анна',
            completedLessons: 2,
            completedMinutes: 120,
            plannedLessons: 4,
            clientsStart: 1,
            clientsEnd: 1,
            activeClients: 2,
            totalRevenue: 1500,
            avgRevenuePerClient: 1500,
          ),
        ],
        totals: const TrainerLoadTotals(
          trainers: 1,
          completedLessons: 2,
          completedMinutes: 120,
          plannedLessons: 4,
          clientsStart: 1,
          clientsEnd: 1,
          activeClients: 2,
          totalRevenue: 1500,
          avgRevenuePerClient: 1500,
        ),
      );

      final bytes = await buildTrainerLoadPdf(report);

      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(1000));
    },
  );
}
