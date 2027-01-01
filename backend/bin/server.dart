import 'dart:async';
import 'dart:io';

import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/logging/app_logger.dart';
import 'package:fitman_backend/middleware/access_log_middleware.dart';
import 'package:fitman_backend/middleware/cors_middleware.dart';
import 'package:fitman_backend/middleware/error_handler_middleware.dart';
import 'package:fitman_backend/middleware/request_id_middleware.dart';
import 'package:fitman_backend/modules/notifications/services/lesson_reminder_service.dart';
import 'package:fitman_backend/modules/notifications/services/notification_campaign_service.dart';
import 'package:fitman_backend/modules/notifications/services/notification_delivery_worker.dart';
import 'package:fitman_backend/modules/reports/repositories/report_repository.dart';
import 'package:fitman_backend/modules/reports/services/client_dynamics_service.dart';
import 'package:fitman_backend/modules/reports/services/client_progress_service.dart';
import 'package:fitman_backend/modules/reports/services/lesson_stats_service.dart';
import 'package:fitman_backend/modules/reports/services/revenue_service.dart';
import 'package:fitman_backend/modules/reports/services/room_load_service.dart';
import 'package:fitman_backend/modules/reports/services/payroll_service.dart';
import 'package:fitman_backend/modules/reports/services/equipment_usage_service.dart';
import 'package:fitman_backend/modules/reports/services/maintenance_service.dart';
import 'package:fitman_backend/modules/reports/services/club_card_sales_service.dart';
import 'package:fitman_backend/modules/reports/services/service_sales_service.dart';
import 'package:fitman_backend/modules/reports/services/group_activity_service.dart';
import 'package:fitman_backend/modules/reports/services/report_service.dart';
import 'package:fitman_backend/modules/services/repositories/service_purchase_repository.dart';
import 'package:fitman_backend/modules/services/services/service_purchase_maintenance.dart';
import 'package:fitman_backend/routes/router.dart';
import 'package:fitman_backend/services/group_sync_service.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_helmet/shelf_helmet.dart';
import 'package:shelf_static/shelf_static.dart';
import 'package:path/path.dart' as path;
import 'package:shelf_router/shelf_router.dart';

Future<void> main(List<String> args) async {
  // Конфигурация загружается лениво при первом обращении; она же
  // настраивает AppLogger.
  final config = AppConfig.instance;

  // Формируем абсолютный путь к директории uploads
  final scriptPath = Platform.script.toFilePath(windows: Platform.isWindows);
  final projectRoot = path.normalize(
    path.join(path.dirname(scriptPath), '..', '..'),
  );
  final uploadPath = path.join(projectRoot, 'uploads');

  // Создаем директорию для загрузок, если она не существует
  final uploadDir = Directory(uploadPath);
  if (!await uploadDir.exists()) {
    await uploadDir.create(recursive: true);
  }

  // Создаем router для статических файлов
  final staticRouter = Router();
  staticRouter.mount(
    '/uploads/',
    createStaticHandler(uploadPath, listDirectories: false).call,
  );

  // Создаем каскад для объединения роутеров
  final cascade = Cascade()
      .add(staticRouter.call) // Сначала проверяем статику
      .add(router.call); // Потом API

  final handler = const Pipeline()
      .addMiddleware(requestIdMiddleware())
      .addMiddleware(accessLogMiddleware())
      // CORS должен быть снаружи errorHandler, иначе ответы 4xx/5xx уходят
      // браузеру без Access-Control-* и выглядят как «Failed to fetch».
      .addMiddleware(corsMiddleware())
      .addMiddleware(helmet())
      .addMiddleware(errorHandlerMiddleware())
      .addHandler(cascade.handler);

  // Запускаем сервер
  final server = await io.serve(handler, config.serverHost, config.serverPort);

  appLog.info(
    'ФитСинтез backend запущен',
    fields: {
      'host': server.address.host,
      'port': server.port,
      'env': Platform.environment['DART_ENV'] ?? 'dev',
    },
  );

  // Встроенный планировщик обмена с 1С: запускает воркер и раз в сутки
  // архивирует устаревшие задачи/журнал по настройкам профиля.
  integration1CWorker.start();

  // Внешние каналы уведомлений: воркер забирает задачи из PostgreSQL.
  // Каналы выключены по умолчанию; без настроек он ничего не отправляет.
  final notificationWorker = NotificationDeliveryWorker();
  notificationWorker.start();

  // Запланированные массовые рассылки: раз в минуту проверяем наступившее
  // время и пересчитываем автоматические аналитические группы.
  final campaignService = NotificationCampaignService();
  var campaignRunning = false;
  Future<void> runCampaigns() async {
    if (campaignRunning) return;
    campaignRunning = true;
    try {
      await campaignService.processDueCampaigns();
    } catch (error, stackTrace) {
      appLog.error(
        'Ошибка запуска запланированных рассылок',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      campaignRunning = false;
    }
  }

  unawaited(runCampaigns());
  final campaignTimer = Timer.periodic(
    const Duration(minutes: 1),
    (_) => runCampaigns(),
  );

  // Автоматическое закрытие покупок: сразу при старте и далее по таймеру.
  final maintenance = ServicePurchaseMaintenance(
    ServicePurchaseRepositoryImpl(Database()),
    Database(),
  );
  Future<void> runMaintenance() async {
    try {
      await maintenance.expireOverdue();
    } catch (error, stackTrace) {
      appLog.error(
        'Ошибка автоматического закрытия покупок',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  unawaited(runMaintenance());
  final maintenanceTimer = Timer.periodic(
    const Duration(minutes: 15),
    (_) => runMaintenance(),
  );

  // Напоминания о занятиях: клиентам — за 24 часа, 2 часа и 15 минут,
  // сотрудникам — за 15 минут. Проверяем раз в минуту.
  final reminderService = LessonReminderService(Database());
  var reminderRunning = false;
  Future<void> runReminders() async {
    if (reminderRunning) return;
    reminderRunning = true;
    try {
      await reminderService.sendDueReminders();
    } catch (error, stackTrace) {
      appLog.error(
        'Ошибка отправки напоминаний о занятиях',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      reminderRunning = false;
    }
  }

  unawaited(runReminders());
  final reminderTimer = Timer.periodic(
    const Duration(minutes: 1),
    (_) => runReminders(),
  );

  // Автоматические аналитические группы: пересчёт состава раз в сутки.
  final groupSyncService = GroupSyncService(Database());
  var groupSyncRunning = false;
  Future<void> runGroupSync() async {
    if (groupSyncRunning) return;
    groupSyncRunning = true;
    try {
      await groupSyncService.syncAnalyticGroups();
    } catch (error, stackTrace) {
      appLog.error(
        'Ошибка синхронизации аналитических групп',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      groupSyncRunning = false;
    }
  }

  unawaited(runGroupSync());
  final groupSyncTimer = Timer.periodic(
    const Duration(hours: 24),
    (_) => runGroupSync(),
  );

  // Месячные снимки отчётности: при старте и раз в сутки закрываем
  // предыдущий месяц. Текущий месяц строится предварительно по запросу.
  final reportRepository = ReportRepositoryImpl(Database());
  final reportService = ReportService(reportRepository, Database());
  final clientDynamicsService = ClientDynamicsService(
    reportRepository,
    Database(),
  );
  final clientProgressService = ClientProgressService(
    reportRepository,
    Database(),
  );
  final lessonStatsService = LessonStatsService(reportRepository, Database());
  final revenueService = RevenueService(reportRepository, Database());
  final roomLoadService = RoomLoadService(reportRepository, Database());
  final payrollService = PayrollService(reportRepository, Database());
  final equipmentUsageService = EquipmentUsageService(
    reportRepository,
    Database(),
  );
  final maintenanceService = MaintenanceReportService(
    reportRepository,
    Database(),
  );
  final clubCardSalesService = ClubCardSalesService(
    reportRepository,
    Database(),
  );
  final serviceSalesService = ServiceSalesService(reportRepository, Database());
  final groupActivityService = GroupActivityService(
    reportRepository,
    Database(),
  );
  var reportSnapshotRunning = false;
  Future<void> runReportSnapshots() async {
    if (reportSnapshotRunning) return;
    reportSnapshotRunning = true;
    try {
      await reportService.ensurePreviousMonthSnapshot();
      await clientDynamicsService.ensurePreviousMonthSnapshot();
      await clientProgressService.ensurePreviousMonthSnapshot();
      await lessonStatsService.ensurePreviousMonthSnapshot();
      await revenueService.ensurePreviousMonthSnapshot();
      await roomLoadService.ensurePreviousMonthSnapshot();
      await payrollService.ensurePreviousMonthSnapshot();
      await equipmentUsageService.ensurePreviousMonthSnapshot();
      await maintenanceService.ensurePreviousMonthSnapshot();
      await clubCardSalesService.ensurePreviousMonthSnapshot();
      await serviceSalesService.ensurePreviousMonthSnapshot();
      await groupActivityService.ensurePreviousMonthSnapshot();
    } catch (error, stackTrace) {
      appLog.error(
        'Ошибка построения месячного снимка отчёта',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      reportSnapshotRunning = false;
    }
  }

  unawaited(runReportSnapshots());
  final reportSnapshotTimer = Timer.periodic(
    const Duration(hours: 24),
    (_) => runReportSnapshots(),
  );

  // Обработка graceful shutdown
  ProcessSignal.sigint.watch().listen((_) async {
    await integration1CWorker.stop();
    await notificationWorker.stop();
    campaignTimer.cancel();
    maintenanceTimer.cancel();
    reminderTimer.cancel();
    groupSyncTimer.cancel();
    reportSnapshotTimer.cancel();
    appLog.info('Остановка сервера');
    await server.close();
    await Database().disconnect();
    await AppLogger.instance.close();
    exit(0);
  });
}
