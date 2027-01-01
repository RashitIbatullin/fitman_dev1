import 'package:shelf_router/shelf_router.dart';
import 'package:shelf/shelf.dart';
import '../controllers/auth_controller.dart';
import '../controllers/center_settings_controller.dart';
import '../modules/users/controllers/users_controller.dart';
import '../controllers/training_controller.dart';
import '../controllers/schedule_controller.dart';
import '../modules/schedule/controllers/training_slot_controller.dart';
import '../modules/schedule/controllers/client_slot_booking_controller.dart';
import '../modules/schedule/controllers/center_closure_controller.dart';
import '../modules/schedule/controllers/room_closure_controller.dart';
import '../modules/schedule/controllers/auto_schedule_controller.dart';
import '../modules/schedule/repositories/training_slot_repository.dart';
import '../modules/schedule/repositories/center_closure_repository.dart';
import '../modules/schedule/repositories/room_closure_repository.dart';
import '../modules/schedule/services/training_slot_service.dart';
import '../modules/schedule/services/center_closure_service.dart';
import '../modules/schedule/services/room_closure_service.dart';
import '../modules/schedule/services/auto_schedule_service.dart';
import '../modules/notifications/controllers/notification_controller.dart';
import '../modules/notifications/controllers/notification_admin_controller.dart';
import '../modules/notifications/repositories/notification_repository.dart';
import '../modules/notifications/services/notification_admin_service.dart';
import '../modules/notifications/services/notification_campaign_service.dart';
import '../modules/notifications/services/notification_service.dart';
import '../modules/offline/controllers/offline_sync_controller.dart';
import '../modules/offline/services/offline_sync_service.dart';
import '../middleware/auth_middleware.dart';
import '../middleware/permission_middleware.dart';
import '../security/access_policy.dart';
import '../modules/clients/controllers/dashboard_controller.dart';
import '../modules/clients/controllers/anthropometry_controller.dart';
import '../modules/clients/controllers/calorie_tracking_controller.dart';
import '../modules/timesheets/controllers/timesheet_controller.dart';
import '../modules/timesheets/repositories/timesheet_repository.dart';
import '../modules/timesheets/services/timesheet_service.dart';
import '../modules/reports/controllers/report_controller.dart';
import '../modules/reports/controllers/client_dynamics_controller.dart';
import '../modules/reports/controllers/client_progress_controller.dart';
import '../modules/reports/controllers/lesson_stats_controller.dart';
import '../modules/reports/controllers/revenue_controller.dart';
import '../modules/reports/controllers/room_load_controller.dart';
import '../modules/reports/controllers/payroll_controller.dart';
import '../modules/reports/controllers/equipment_usage_controller.dart';
import '../modules/reports/controllers/maintenance_controller.dart';
import '../modules/reports/controllers/club_card_sales_controller.dart';
import '../modules/reports/controllers/service_sales_controller.dart';
import '../modules/reports/controllers/group_activity_controller.dart';
import '../modules/reports/repositories/report_repository.dart';
import '../modules/reports/services/client_dynamics_service.dart';
import '../modules/reports/services/client_progress_service.dart';
import '../modules/reports/services/lesson_stats_service.dart';
import '../modules/reports/services/revenue_service.dart';
import '../modules/reports/services/room_load_service.dart';
import '../modules/reports/services/payroll_service.dart';
import '../modules/reports/services/equipment_usage_service.dart';
import '../modules/reports/services/maintenance_service.dart';
import '../modules/reports/services/club_card_sales_service.dart';
import '../modules/reports/services/service_sales_service.dart';
import '../modules/reports/services/group_activity_service.dart';
import '../modules/reports/services/report_service.dart';
import '../modules/clients/controllers/progress_controller.dart';
import '../controllers/catalogs/work_schedule_controller.dart';
import '../modules/clients/controllers/client_preference_controller.dart';
import '../controllers/catalogs_controller.dart';
import '../modules/catalogs/catalog_kind.dart';
import '../modules/catalogs/controllers/catalog_admin_controller.dart';
import '../modules/catalogs/repositories/catalog_admin_repository.dart';
import '../modules/catalogs/services/catalog_admin_service.dart';
import '../controllers/recommendations_controller.dart';
import '../modules/chat/controllers/chat_http_controller.dart';
import '../modules/chat/controllers/chat_ws_controller.dart';
import '../modules/groups/controllers/training_group_controller.dart';
import '../modules/groups/services/group_service.dart';
import '../modules/groups/services/group_announcement_service.dart';
import '../modules/groups/controllers/analytic_group_controller.dart';
import '../modules/groups/controllers/partner_company_controller.dart';
import '../modules/groups/controllers/corporate_booking_controller.dart';
import '../modules/groups/services/corporate_booking_service.dart';
import '../modules/groups/controllers/group_schedule_controller.dart';
import '../modules/groups/services/group_schedule_rule_service.dart';
import '../modules/groups/controllers/training_group_types_controller.dart';
import '../modules/rooms/controllers/room_controller.dart';
import '../modules/equipment/controllers/equipment_item.controller.dart';
import '../modules/equipment/controllers/equipment_type.controller.dart';
import '../modules/equipment/controllers/maintenance_controller.dart';
import '../modules/equipment/controllers/booking.controller.dart';
import '../modules/rooms/controllers/building_controller.dart';
import '../modules/rooms/room_providers.dart';
import '../modules/rooms/controllers/room_schedule_controller.dart';
import '../config/database.dart';
import '../modules/equipment/services/equipment.service.dart';
import '../modules/equipment/repositories/equipment_type.repository.dart';
import '../modules/equipment/repositories/equipment_item.repository.dart';
import '../modules/equipment/repositories/maintenance_repository.dart';
import '../modules/equipment/repositories/equipment_booking.repository.dart';
import '../modules/equipment/services/maintenance_service.dart';
import '../modules/equipment/services/booking.service.dart';
import '../modules/roles/controllers/manager_controller.dart';
import '../modules/roles/controllers/instructor_controller.dart';
import '../modules/support_staff/controllers/support_staff.controller.dart';
import '../modules/appointments/repositories/appointment_repository.dart';
import '../modules/appointments/services/appointment_service.dart';
import '../modules/appointments/controllers/appointment_controller.dart';
import '../modules/services/repositories/service_repository.dart';
import '../modules/services/repositories/service_purchase_repository.dart';
import '../modules/services/services/service_catalog_service.dart';
import '../modules/services/services/service_purchase_service.dart';
import '../modules/services/controllers/service_catalog_controller.dart';
import '../modules/services/controllers/service_purchase_controller.dart';
import '../modules/club_cards/controllers/club_card_tariff_controller.dart';
import '../modules/club_cards/controllers/client_club_card_controller.dart';
import '../modules/club_cards/repositories/club_card_repository.dart';
import '../modules/club_cards/services/club_card_access_service.dart';
import '../modules/club_cards/services/club_card_qr_service.dart';
import '../modules/club_cards/services/club_card_tariff_service.dart';
import '../modules/club_cards/services/client_club_card_service.dart';
import '../modules/audit/repositories/audit_repository.dart';
import '../modules/audit/services/audit_query_service.dart';
import '../modules/audit/controllers/audit_controller.dart';
import '../modules/permissions/repositories/permission_repository.dart';
import '../modules/permissions/services/permission_service.dart';
import '../modules/permissions/controllers/permission_controller.dart';
import '../modules/support_staff/services/support_staff.service.dart';
import '../modules/support_staff/repositories/support_staff.repository.dart';
import '../modules/competencies/repositories/competency_repository.dart';
import '../modules/employees/services/employee_competency_service.dart';
import '../modules/equipment/controllers/repair_time_standard_controller.dart';
import '../modules/equipment/repositories/repair_time_standard_repository.dart';
import '../modules/equipment/services/repair_time_standard_service.dart';
import '../modules/employees/controllers/employee_competency_controller.dart';
import '../controllers/measurements_controller.dart';
import '../modules/login_page/controllers/login_page_controller.dart';
import '../modules/login_page/repositories/login_page_repository.dart';
import '../modules/login_page/services/login_page_service.dart';
import '../modules/public_info/controllers/public_info_controller.dart';
import '../modules/public_info/repositories/public_info_repository.dart';
import '../modules/public_info/services/public_info_service.dart';
import '../modules/center_photos/controllers/center_photo_controller.dart';
import '../modules/center_photos/repositories/center_photo_repository.dart';
import '../modules/center_photos/services/center_photo_service.dart';
import '../modules/news/controllers/news_controller.dart';
import '../modules/news/repositories/news_repository.dart';
import '../modules/news/services/news_service.dart';
import '../modules/leads/controllers/login_lead_controller.dart';
import '../modules/leads/repositories/login_lead_repository.dart';
import '../modules/leads/services/lead_client_directory.dart';
import '../modules/leads/services/login_lead_service.dart';
import '../modules/admin_dashboard/controllers/admin_dashboard_controller.dart';
import '../modules/admin_dashboard/repositories/admin_dashboard_repository.dart';
import '../modules/admin_dashboard/services/admin_dashboard_service.dart';
import '../modules/users/user_providers.dart';
import '../modules/integrations/controllers/integration_1c_controller.dart';
import '../modules/integrations/repositories/integration_1c_repository.dart';
import '../modules/integrations/security/integration_1c_secret_store.dart';
import '../modules/integrations/services/integration_1c_service.dart';
import '../modules/integrations/services/integration_1c_worker.dart';
import '../modules/integrations/transport/integration_1c_transport.dart';
import '../modules/data_exchange/controllers/data_exchange_controller.dart';
import '../modules/data_exchange/services/data_exchange_service.dart';

final Database _db = Database();

// Интеграция с бухгалтерией / 1С. Воркер экспортируется для запуска
// и корректной остановки из bin/server.dart.
final Integration1CRepository integration1CRepository = Integration1CRepository(
  _db,
);
final Integration1CSecretStore integration1CSecretStore =
    Integration1CSecretStore();
final Integration1CTransport integration1CTransport =
    HttpIntegration1CTransport();
final Integration1CWorker integration1CWorker = Integration1CWorker(
  repository: integration1CRepository,
  transport: integration1CTransport,
  secretStore: integration1CSecretStore,
  database: _db,
);
final Integration1CService _integration1CService = Integration1CService(
  repository: integration1CRepository,
  secretStore: integration1CSecretStore,
  transport: integration1CTransport,
  worker: integration1CWorker,
  database: _db,
);
final Integration1CController _integration1CController =
    Integration1CController(_integration1CService);

final DataExchangeService _dataExchangeService = DataExchangeService(_db);
final DataExchangeController _dataExchangeController = DataExchangeController(
  _dataExchangeService,
);

// Repositories
final _equipmentTypeRepository = EquipmentTypeRepositoryImpl(_db);
final _equipmentItemRepository = EquipmentItemRepositoryImpl(_db);
final _maintenanceRepository = MaintenanceRepositoryImpl(_db);
final _equipmentBookingRepository = EquipmentBookingRepositoryImpl(_db);
final _repairTimeStandardRepository = RepairTimeStandardRepositoryImpl(_db);
final _competencyRepository = CompetencyRepositoryImpl(_db);
final _appointmentRepository = AppointmentRepositoryImpl(_db);
final _appointmentService = AppointmentService(_appointmentRepository, _db);
final _appointmentController = AppointmentController(_appointmentService);

final _serviceRepository = ServiceRepositoryImpl(_db);
final _servicePurchaseRepository = ServicePurchaseRepositoryImpl(_db);
final _serviceCatalogService = ServiceCatalogService(_serviceRepository, _db);
final _servicePurchaseService = ServicePurchaseService(
  _servicePurchaseRepository,
  _serviceRepository,
  _db,
);
final _serviceCatalogController = ServiceCatalogController(
  _serviceCatalogService,
);
final _servicePurchaseController = ServicePurchaseController(
  _servicePurchaseService,
);
final _clubCardRepository = ClubCardRepositoryImpl(_db);
final _clubCardTariffService = ClubCardTariffService(_clubCardRepository, _db);
final _clubCardTariffController = ClubCardTariffController(
  _clubCardTariffService,
);
final _clubCardAccessService = ClubCardAccessService(_db);
final _clientClubCardService = ClientClubCardService(
  _clubCardRepository,
  _clubCardAccessService,
  _db,
);
final _clubCardQrService = ClubCardQrService(
  _clubCardRepository,
  _clubCardAccessService,
  _db,
);
final _clientClubCardController = ClientClubCardController(
  _clientClubCardService,
  _clubCardQrService,
);

final _auditRepository = AuditRepositoryImpl(_db);
final _auditQueryService = AuditQueryService(_auditRepository);
final _auditController = AuditController(_auditQueryService);

final _permissionRepository = PermissionRepositoryImpl(_db);
final _permissionService = PermissionService(_permissionRepository, _db);
final _permissionController = PermissionController(_permissionService);
final _catalogAdminRepository = CatalogAdminRepository(_db);
final _catalogAdminService = CatalogAdminService(_catalogAdminRepository, _db);
final _catalogAdminController = CatalogAdminController(_catalogAdminService);
final _timesheetRepository = TimesheetRepository(_db);
final _timesheetService = TimesheetService(_timesheetRepository);
final _timesheetController = TimesheetController(_timesheetService);
final _reportRepository = ReportRepositoryImpl(_db);
final _reportService = ReportService(_reportRepository, _db);
final _reportController = ReportController(_reportService, _permissionService);
final _clientDynamicsService = ClientDynamicsService(_reportRepository, _db);
final _clientDynamicsController = ClientDynamicsController(
  _clientDynamicsService,
  _permissionService,
);
final _clientProgressService = ClientProgressService(_reportRepository, _db);
final _clientProgressController = ClientProgressController(
  _clientProgressService,
  _permissionService,
);
final _lessonStatsService = LessonStatsService(_reportRepository, _db);
final _lessonStatsController = LessonStatsController(
  _lessonStatsService,
  _permissionService,
);
final _revenueService = RevenueService(_reportRepository, _db);
final _revenueController = RevenueController(
  _revenueService,
  _permissionService,
);
final _roomLoadService = RoomLoadService(_reportRepository, _db);
final _roomLoadController = RoomLoadController(
  _roomLoadService,
  _permissionService,
);
final _payrollService = PayrollService(_reportRepository, _db);
final _payrollController = PayrollController(
  _payrollService,
  _permissionService,
);
final _equipmentUsageService = EquipmentUsageService(_reportRepository, _db);
final _equipmentUsageController = EquipmentUsageController(
  _equipmentUsageService,
  _permissionService,
);
final _maintenanceReportService = MaintenanceReportService(
  _reportRepository,
  _db,
);
final _maintenanceReportController = MaintenanceReportController(
  _maintenanceReportService,
  _permissionService,
);
final _clubCardSalesService = ClubCardSalesService(_reportRepository, _db);
final _clubCardSalesController = ClubCardSalesController(
  _clubCardSalesService,
  _permissionService,
);
final _serviceSalesService = ServiceSalesService(_reportRepository, _db);
final _serviceSalesController = ServiceSalesController(
  _serviceSalesService,
  _permissionService,
);
final _groupActivityService = GroupActivityService(_reportRepository, _db);
final _groupActivityController = GroupActivityController(
  _groupActivityService,
  _permissionService,
);

final _loginPageRepository = LoginPageRepositoryImpl(_db);
final _loginPageService = LoginPageService(_loginPageRepository);
final _loginPageController = LoginPageController(_loginPageService);
final _publicInfoRepository = PublicInfoRepositoryImpl(_db);
final _publicInfoService = PublicInfoService(_publicInfoRepository);
final _publicInfoController = PublicInfoController(_publicInfoService);
final _adminDashboardRepository = AdminDashboardRepositoryImpl(_db);
final _adminDashboardService = AdminDashboardService(
  _adminDashboardRepository,
  _publicInfoService,
  _auditQueryService,
);
final _adminDashboardController = AdminDashboardController(
  _adminDashboardService,
);
final _managerDashboardController = AdminDashboardController(
  _adminDashboardService,
  includeAudit: false,
  managerScoped: true,
);
final _trainerDashboardController = AdminDashboardController(
  _adminDashboardService,
  includeAudit: false,
  trainerScoped: true,
);
final _centerPhotoRepository = CenterPhotoRepositoryImpl(_db);
final _centerPhotoService = CenterPhotoService(_centerPhotoRepository);
final _centerPhotoController = CenterPhotoController(_centerPhotoService);
final _newsRepository = NewsRepositoryImpl(_db);
final _newsService = NewsService(_newsRepository);
final _newsController = NewsController(_newsService);

final _supportStaffRepository = SupportStaffRepositoryImpl(
  _db,
  _competencyRepository,
);

// Services
final _equipmentService = EquipmentServiceImpl(
  _equipmentTypeRepository,
  _equipmentItemRepository,
  _db,
);
final _maintenanceService = MaintenanceService(_maintenanceRepository);
final _equipmentBookingService = BookingServiceImpl(
  _equipmentBookingRepository,
  _db,
);
final _repairTimeStandardService = RepairTimeStandardService(
  _repairTimeStandardRepository,
);

final _trainingSlotRepository = TrainingSlotRepository(_db);
final _notificationRepository = NotificationRepositoryImpl(_db);
final _notificationService = NotificationService(_notificationRepository);
final _notificationAdminService = NotificationAdminService();
final _notificationCampaignService = NotificationCampaignService(
  notifications: _notificationService,
);
final _notificationAdminController = NotificationAdminController(
  service: _notificationAdminService,
  campaigns: _notificationCampaignService,
);
final _notificationController = NotificationController(
  _notificationService,
  _notificationAdminService,
  adminController: _notificationAdminController,
);
final _offlineSyncController = OfflineSyncController(OfflineSyncService());
final _loginLeadRepository = LoginLeadRepositoryImpl(
  _db,
  notifications: _notificationService,
);
final _loginLeadService = LoginLeadService(
  _loginLeadRepository,
  clients: UserServiceLeadClientDirectory(UserProviders().userService),
);
final _loginLeadController = LoginLeadController(_loginLeadService);
final _trainingSlotService = TrainingSlotService(
  _trainingSlotRepository,
  _db,
  notifications: _notificationService,
);
final _trainingSlotController = TrainingSlotController(_trainingSlotService);
final _autoScheduleService = AutoScheduleService(
  _db,
  _trainingSlotService,
  _trainingSlotRepository,
);
final _autoScheduleController = AutoScheduleController(_autoScheduleService);
final _clientSlotBookingController = ClientSlotBookingController(
  _db,
  notifications: _notificationService,
);
final _centerClosureRepository = CenterClosureRepository(_db);
final _centerClosureService = CenterClosureService(
  _centerClosureRepository,
  _trainingSlotRepository,
  _trainingSlotService,
  _db,
  notifications: _notificationService,
);
final _centerClosureController = CenterClosureController(_centerClosureService);
final _roomClosureRepository = RoomClosureRepository(_db);
final _roomClosureService = RoomClosureService(
  _roomClosureRepository,
  _trainingSlotRepository,
  _trainingSlotService,
  _db,
  notifications: _notificationService,
);
final _roomClosureController = RoomClosureController(_roomClosureService);
final _supportStaffService = SupportStaffService(
  _supportStaffRepository,
  _competencyRepository,
  _db,
);
final _employeeCompetencyService = EmployeeCompetencyService(
  _competencyRepository,
);

// Controllers
final _supportStaffController = SupportStaffController(_supportStaffService);
final _employeeCompetencyController = EmployeeCompetencyController(
  _employeeCompetencyService,
);
final _groupService = GroupService(_db.groups, _db);
final _groupAnnouncementService = GroupAnnouncementService(
  _db.groups,
  _db,
  notifications: _notificationService,
);
final _trainingGroupsController = TrainingGroupsController(
  _db,
  _groupService,
  _groupAnnouncementService,
);
final _analyticGroupsController = AnalyticGroupsController(
  _db,
  notifications: _notificationService,
  campaigns: _notificationCampaignService,
);
final _partnerCompaniesController = PartnerCompanyController(_db);
final _corporateBookingService = CorporateBookingService(_db);
final _corporateBookingController = CorporateBookingController(
  _corporateBookingService,
);
final _groupScheduleRuleService = GroupScheduleRuleService(
  _db.groups,
  _trainingSlotService,
);
final _groupScheduleController = GroupScheduleController(
  _db,
  ruleService: _groupScheduleRuleService,
);
final _trainingGroupTypesController = TrainingGroupTypesController(_db);
final _roomController = RoomController();
final _usersController = UsersController();
final _equipmentItemController = EquipmentItemController(
  _db,
  _equipmentService,
);
final _equipmentTypeController = EquipmentTypeController(
  _db,
  _equipmentService,
);
final _maintenanceController = MaintenanceController(_maintenanceService);
final _equipmentBookingController = BookingController(_equipmentBookingService);
final _repairTimeStandardController = RepairTimeStandardController(
  _repairTimeStandardService,
);
final _buildingController = BuildingController(_db);
final _roomScheduleController = RoomScheduleController(
  RoomProviders().roomScheduleService,
);

Handler _protectedHandler(Handler handler) {
  return requireAuth()(handler);
}

/// Проверяет право по маршруту: сущность берётся из `ResourceRoutePolicy`,
/// действие — из HTTP-метода (GET — просмотр, POST — создание, PUT —
/// изменение, DELETE и `/archive` — архивирование).
Handler _guardByPath(Handler handler) {
  return _protectedHandler(requireResourcePath(_permissionService)(handler));
}

// Прежние имена обёрток сохранены, чтобы маршруты читались как раньше.
// Право теперь вычисляется по пути, а не задаётся литералом.
Handler _adminHandler(Handler handler) => _guardByPath(handler);
Handler _managerHandler(Handler handler) => _guardByPath(handler);
Handler _trainerHandler(Handler handler) => _guardByPath(handler);
Handler _instructorHandler(Handler handler) => _guardByPath(handler);
Handler _employeeRolesOrAdminHandler(Handler handler) => _guardByPath(handler);
Handler _servicesStaffHandler(Handler handler) => _guardByPath(handler);
Handler _appointmentsActHandler(Handler handler) => _guardByPath(handler);
Handler _catalogManageHandler(Handler handler) => _guardByPath(handler);
Handler _purchaseCreateHandler(Handler handler) => _guardByPath(handler);
Handler _purchaseManageHandler(Handler handler) => _guardByPath(handler);
Handler _rolesManageHandler(Handler handler) => _guardByPath(handler);
Handler _auditHandler(Handler handler) => _guardByPath(handler);

/// Только администратор: операции, которых нет в матрице (назначение
/// клиентов и тренеров менеджеру, привязки инструктора).
Handler _adminOnlyHandler(Handler handler) {
  return _protectedHandler(
    requirePermission(Permissions.systemAdmin, _permissionService)(handler),
  );
}

/// Маршруты каталогов: чтение, создание, изменение, архивация.
Handler _catalogAdminRouter(CatalogAdminController controller) {
  final router = Router();
  for (final kind in CatalogKind.values) {
    final path = '/${kind.path}';
    router.get(path, (Request request) => controller.list(request, kind));
    router.get(
      '$path/<id>',
      (Request request, String id) => controller.getById(request, kind, id),
    );
    router.post(path, (Request request) => controller.create(request, kind));
    router.put(
      '$path/<id>',
      (Request request, String id) => controller.update(request, kind, id),
    );
    router.post(
      '$path/<id>/archive',
      (Request request, String id) => controller.archive(request, kind, id),
    );
    router.post(
      '$path/<id>/unarchive',
      (Request request, String id) => controller.unarchive(request, kind, id),
    );
    if (kind.supportsClone) {
      router.post(
        '$path/<id>/clone',
        (Request request, String id) => controller.clone(request, kind, id),
      );
    }
  }
  return router.call;
}

final Router router = Router()
  // Public routes
  ..get(
    '/api/health',
    (_) =>
        Response.ok('{"status": "OK", "message": "ФитСинтез Dart API MVP1"}'),
  )
  ..get('/api/config', CenterSettingsController.getPublicConfig)
  ..post('/api/auth/login', AuthController.login)
  ..post('/api/auth/register', AuthController.register)
  // Публичная страница входа: настройки и карусель фотографий групп.
  ..get('/api/public/login-page', _loginPageController.getPublic)
  ..get(
    '/api/public/login-page/slides/<id>/photo',
    _loginPageController.getPublicPhoto,
  )
  ..get('/api/public/center-load', _publicInfoController.getCenterLoad)
  ..get('/api/public/schedule', _publicInfoController.getSchedule)
  ..get('/api/public/directions', _publicInfoController.getDirections)
  ..get('/api/public/staff', _publicInfoController.getStaff)
  ..get('/api/public/center-photos', _centerPhotoController.getPublic)
  ..get(
    '/api/public/upcoming-lessons',
    _publicInfoController.getUpcomingLessons,
  )
  ..get('/api/public/news', _newsController.getPublic)
  ..post('/api/public/leads', _loginLeadController.createPublic)
  // Входящие события 1С: отдельная авторизация профилем/API-ключом,
  // без пользовательского JWT и без requireResourcePath.
  ..post('/api/integrations/1c/inbound', _integration1CController.inbound)
  // Фотографии страницы «О центре»: загрузка и удаление — только админ.
  ..post(
    '/api/admin/center-photos',
    (Request request) =>
        _adminOnlyHandler(_centerPhotoController.upload)(request),
  )
  ..delete(
    '/api/admin/center-photos/<id>',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => _centerPhotoController.delete(req, id),
    )(request),
  )
  // Настройка страницы входа — только администратор.
  ..get(
    '/api/admin/login-page',
    (Request request) =>
        _adminOnlyHandler(_loginPageController.getAdmin)(request),
  )
  ..put(
    '/api/admin/login-page',
    (Request request) =>
        _adminOnlyHandler(_loginPageController.updateAdmin)(request),
  )
  ..get(
    '/api/admin/news',
    (Request request) => _adminOnlyHandler(_newsController.getAll)(request),
  )
  ..post(
    '/api/admin/news',
    (Request request) => _adminOnlyHandler(_newsController.create)(request),
  )
  ..put(
    '/api/admin/news/<id>',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => _newsController.update(req, id),
    )(request),
  )
  ..delete(
    '/api/admin/news/<id>',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => _newsController.delete(req, id),
    )(request),
  )
  ..get(
    '/api/admin/leads',
    (Request request) => _managerHandler(_loginLeadController.getAll)(request),
  )
  ..get(
    '/api/admin/leads/managers',
    (Request request) =>
        _managerHandler(_loginLeadController.managers)(request),
  )
  ..get(
    '/api/admin/leads/<id>',
    (Request request, String id) => _managerHandler(
      (Request req) => _loginLeadController.getById(req, id),
    )(request),
  )
  ..put(
    '/api/admin/leads/<id>',
    (Request request, String id) => _managerHandler(
      (Request req) => _loginLeadController.update(req, id),
    )(request),
  )
  ..post(
    '/api/admin/leads/<id>/comments',
    (Request request, String id) => _managerHandler(
      (Request req) => _loginLeadController.addComment(req, id),
    )(request),
  )
  ..get(
    '/api/admin/leads/<id>/trial-options',
    (Request request, String id) => _managerHandler(
      (Request req) => _loginLeadController.trialOptions(req, id),
    )(request),
  )
  ..get(
    '/api/admin/leads/<id>/client-candidate',
    (Request request, String id) => _managerHandler(
      (Request req) => _loginLeadController.clientCandidate(req, id),
    )(request),
  )
  ..post(
    '/api/admin/leads/<id>/book-trial',
    (Request request, String id) => _managerHandler(
      (Request req) => _loginLeadController.bookTrial(req, id),
    )(request),
  )
  ..post(
    '/api/admin/leads/<id>/convert',
    (Request request, String id) => _managerHandler(
      (Request req) => _loginLeadController.convert(req, id),
    )(request),
  )
  ..put(
    '/api/admin/leads/<id>/process',
    (Request request, String id) => _managerHandler(
      (Request req) => _loginLeadController.setProcessed(req, id),
    )(request),
  )
  // Protected routes - общие
  ..get(
    '/api/auth/check',
    (Request request) => _protectedHandler(AuthController.checkAuth)(request),
  )
  ..get(
    '/api/profile',
    (Request request) =>
        _protectedHandler(_usersController.getProfile)(request),
  )
  ..get(
    '/api/profile/settings',
    (Request request) =>
        _protectedHandler(_usersController.getMySettings)(request),
  )
  ..put(
    '/api/profile/settings',
    (Request request) =>
        _protectedHandler(_usersController.updateMySettings)(request),
  )
  ..mount(
    '/api/notifications',
    _protectedHandler(_notificationController.router.call),
  )
  // Офлайн-синхронизация: личные данные и общие конфликты; права
  // проверяются внутри сервиса по каждой операции.
  ..mount('/api/sync', _protectedHandler(_offlineSyncController.router.call))
  ..get(
    '/api/settings/center',
    (Request request) =>
        _adminHandler(CenterSettingsController.getSettings)(request),
  )
  ..put(
    '/api/settings/center',
    (Request request) =>
        _adminHandler(CenterSettingsController.updateSettings)(request),
  )
  ..get(
    '/api/catalogs/goals-training',
    (Request request) =>
        _guardByPath(CatalogsController.getGoalsTraining)(request),
  )
  ..get(
    '/api/catalogs/levels-training',
    (Request request) =>
        _guardByPath(CatalogsController.getLevelsTraining)(request),
  )
  ..mount(
    '/api/catalog',
    _guardByPath(_catalogAdminRouter(_catalogAdminController)),
  )
  ..mount(
    '/api/training_group_types',
    (Request request) =>
        _protectedHandler(_trainingGroupTypesController.router.call)(request),
  )
  // Управление пользователями: просмотр — сотрудникам, создание — админу
  // и менеджеру (роль admin менеджеру недоступна).
  ..get(
    '/api/users',
    (Request request) =>
        _employeeRolesOrAdminHandler(_usersController.getUsers)(request),
  )
  ..post(
    '/api/users',
    (Request request) => _guardByPath(_usersController.createUser)(request),
  )
  ..get(
    '/api/users/<id>',
    (Request request, String id) => _protectedHandler(
      (Request req) => _usersController.getUserById(req, id),
    )(request),
  )
  ..put(
    '/api/users/<id>',
    (Request request, String id) => _protectedHandler(
      (Request req) => _usersController.updateUser(req, id),
    )(request),
  )
  ..delete(
    '/api/users/<id>',
    (Request request, String id) => _adminHandler(
      (Request req) => _usersController.deleteUser(req, id),
    )(request),
  )
  ..post(
    '/api/users/<id>/restore',
    (Request request, String id) => _adminHandler(
      (Request req) => _usersController.restoreUser(req, id),
    )(request),
  )
  ..get(
    '/api/users/<id>/roles',
    (Request request, String id) => _adminHandler(
      (Request req) => _usersController.getUserRoles(req, id),
    )(request),
  )
  ..put(
    '/api/users/<id>/roles',
    (Request request, String id) => _rolesManageHandler(
      (Request req) => _usersController.updateUserRoles(req, id),
    )(request),
  )
  ..get(
    '/api/users/<id>/settings',
    (Request request, String id) => _adminHandler(
      (Request req) => _usersController.getUserSettings(req, id),
    )(request),
  )
  ..put(
    '/api/users/<id>/settings',
    (Request request, String id) => _adminHandler(
      (Request req) => _usersController.updateUserSettings(req, id),
    )(request),
  )
  ..post(
    '/api/users/<id>/avatar',
    (Request request, String id) => _protectedHandler(
      (Request req) => _usersController.uploadAvatar(req, id),
    )(request),
  )
  ..post(
    '/api/users/<id>/reset-password',
    (Request request, String id) => _adminHandler(
      (Request req) => _usersController.resetPasswordForUser(req, id),
    )(request),
  )
  ..post(
    '/api/users/reset-password',
    (Request request) => _adminHandler(_usersController.resetPassword)(request),
  )
  ..get(
    '/api/roles',
    (Request request) => _adminHandler(_usersController.getRoles)(request),
  )
  ..get(
    '/api/audit',
    (Request request) => _auditHandler(_auditController.getAll)(request),
  )
  // Сводка для главного экрана администратора. Маршрут не входит в матрицу
  // прав, поэтому по умолчанию доступен только администратору.
  ..get(
    '/api/admin/dashboard',
    (Request request) =>
        _adminHandler(_adminDashboardController.getSummary)(request),
  )
  ..get(
    '/api/manager/dashboard',
    (Request request) => _protectedHandler(
      requireManagerOrAdmin()(_managerDashboardController.getSummary),
    )(request),
  )
  ..get(
    '/api/trainer/dashboard',
    (Request request) => _protectedHandler(
      requireTrainerDashboardAccess()(_trainerDashboardController.getSummary),
    )(request),
  )
  // Матрица прав: просмотр и изменение — только администратор.
  ..get(
    '/api/permissions/matrix',
    (Request request) =>
        _adminHandler(_permissionController.getMatrix)(request),
  )
  ..put(
    '/api/permissions/matrix',
    (Request request) =>
        _adminHandler(_permissionController.updateMatrix)(request),
  )
  ..delete(
    '/api/permissions/matrix',
    (Request request) =>
        _adminHandler(_permissionController.resetMatrix)(request),
  )
  ..get(
    '/api/permissions/me',
    (Request request) =>
        _protectedHandler(_permissionController.getMyPermissions)(request),
  )
  ..get('/api/users/<id>/permissions', (Request request, String id) {
    return _adminHandler(
      (Request req) => _permissionController.getUserPermissions(req, id),
    )(request);
  })
  ..delete('/api/users/<id>/permissions', (Request request, String id) {
    return _adminHandler(
      (Request req) => _permissionController.resetUserPermissions(req, id),
    )(request);
  })
  ..put('/api/users/<id>/permissions/<permission>', (
    Request request,
    String id,
    String permission,
  ) {
    return _adminHandler(
      (Request req) =>
          _permissionController.setUserOverride(req, id, permission),
    )(request);
  })
  ..delete('/api/users/<id>/permissions/<permission>', (
    Request request,
    String id,
    String permission,
  ) {
    return _adminHandler(
      (Request req) =>
          _permissionController.removeUserOverride(req, id, permission),
    )(request);
  })
  // Employee Competency routes (только для админа)
  ..get('/api/employees/<userId>/competencies', (
    Request request,
    String userId,
  ) {
    return _adminHandler(
      (Request req) =>
          _employeeCompetencyController.getCompetencies(req, userId),
    )(request);
  })
  ..post('/api/employees/<userId>/competencies', (
    Request request,
    String userId,
  ) {
    return _adminHandler(
      (Request req) => _employeeCompetencyController.addCompetency(req, userId),
    )(request);
  })
  ..delete('/api/employees/<userId>/competencies/<compId>', (
    Request request,
    String userId,
    String compId,
  ) {
    return _adminHandler(
      (Request req) =>
          _employeeCompetencyController.deleteCompetency(req, userId, compId),
    )(request);
  })
  // Training routes
  ..get(
    '/api/training/plans',
    (Request request) =>
        _guardByPath(TrainingController.getTrainingPlans)(request),
  )
  ..get(
    '/api/training/exercises',
    (Request request) => _guardByPath(TrainingController.getExercises)(request),
  )
  // Schedule routes
  ..get(
    '/api/schedule',
    (Request request) => _guardByPath(ScheduleController.getSchedule)(request),
  )
  ..post(
    '/api/auto-schedule',
    (Request request) => _guardByPath(_autoScheduleController.build)(request),
  )
  ..get(
    '/api/timesheets',
    (Request request) =>
        _guardByPath(_timesheetController.getTimesheet)(request),
  )
  ..get(
    '/api/reports/trainer-load',
    (Request request) =>
        _guardByPath(_reportController.getTrainerLoad)(request),
  )
  ..post(
    '/api/reports/trainer-load',
    (Request request) =>
        _guardByPath(_reportController.rebuildTrainerLoad)(request),
  )
  ..get(
    '/api/reports/client-dynamics',
    (Request request) =>
        _guardByPath(_clientDynamicsController.getReport)(request),
  )
  ..post(
    '/api/reports/client-dynamics',
    (Request request) =>
        _guardByPath(_clientDynamicsController.rebuildReport)(request),
  )
  // Алиас из примера ТЗ: /api/reports/client_dynamics.
  ..get(
    '/api/reports/client_dynamics',
    (Request request) =>
        _guardByPath(_clientDynamicsController.getReport)(request),
  )
  ..post(
    '/api/reports/client_dynamics',
    (Request request) =>
        _guardByPath(_clientDynamicsController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/client-progress',
    (Request request) =>
        _guardByPath(_clientProgressController.getReport)(request),
  )
  ..post(
    '/api/reports/client-progress',
    (Request request) =>
        _guardByPath(_clientProgressController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/client_progress',
    (Request request) =>
        _guardByPath(_clientProgressController.getReport)(request),
  )
  ..post(
    '/api/reports/client_progress',
    (Request request) =>
        _guardByPath(_clientProgressController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/lesson-stats',
    (Request request) =>
        _guardByPath(_lessonStatsController.getReport)(request),
  )
  ..post(
    '/api/reports/lesson-stats',
    (Request request) =>
        _guardByPath(_lessonStatsController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/lesson_stats',
    (Request request) =>
        _guardByPath(_lessonStatsController.getReport)(request),
  )
  ..post(
    '/api/reports/lesson_stats',
    (Request request) =>
        _guardByPath(_lessonStatsController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/revenue',
    (Request request) => _guardByPath(_revenueController.getReport)(request),
  )
  ..post(
    '/api/reports/revenue',
    (Request request) =>
        _guardByPath(_revenueController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/room-load',
    (Request request) => _guardByPath(_roomLoadController.getReport)(request),
  )
  ..post(
    '/api/reports/room-load',
    (Request request) =>
        _guardByPath(_roomLoadController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/room_load',
    (Request request) => _guardByPath(_roomLoadController.getReport)(request),
  )
  ..post(
    '/api/reports/room_load',
    (Request request) =>
        _guardByPath(_roomLoadController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/payroll',
    (Request request) => _guardByPath(_payrollController.getReport)(request),
  )
  ..post(
    '/api/reports/payroll',
    (Request request) =>
        _guardByPath(_payrollController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/equipment-usage',
    (Request request) =>
        _guardByPath(_equipmentUsageController.getReport)(request),
  )
  ..post(
    '/api/reports/equipment-usage',
    (Request request) =>
        _guardByPath(_equipmentUsageController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/equipment_usage',
    (Request request) =>
        _guardByPath(_equipmentUsageController.getReport)(request),
  )
  ..post(
    '/api/reports/equipment_usage',
    (Request request) =>
        _guardByPath(_equipmentUsageController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/maintenance',
    (Request request) =>
        _guardByPath(_maintenanceReportController.getReport)(request),
  )
  ..post(
    '/api/reports/maintenance',
    (Request request) =>
        _guardByPath(_maintenanceReportController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/club-card-sales',
    (Request request) =>
        _guardByPath(_clubCardSalesController.getReport)(request),
  )
  ..post(
    '/api/reports/club-card-sales',
    (Request request) =>
        _guardByPath(_clubCardSalesController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/service-sales',
    (Request request) =>
        _guardByPath(_serviceSalesController.getReport)(request),
  )
  ..post(
    '/api/reports/service-sales',
    (Request request) =>
        _guardByPath(_serviceSalesController.rebuildReport)(request),
  )
  ..get(
    '/api/reports/group-activity',
    (Request request) =>
        _guardByPath(_groupActivityController.getReport)(request),
  )
  ..post(
    '/api/reports/group-activity',
    (Request request) =>
        _guardByPath(_groupActivityController.rebuildReport)(request),
  )
  ..post(
    '/api/schedule',
    (Request request) =>
        _trainerHandler(ScheduleController.createSchedule)(request),
  )
  ..get(
    '/api/training-slots',
    (Request request) => _guardByPath(_trainingSlotController.list)(request),
  )
  ..get(
    '/api/training-slots/rooms',
    (Request request) => _guardByPath(_trainingSlotController.rooms)(request),
  )
  ..get(
    '/api/training-slots/equipment-types',
    (Request request) =>
        _guardByPath(_trainingSlotController.equipmentTypes)(request),
  )
  ..post(
    '/api/training-slots',
    (Request request) => _guardByPath(_trainingSlotController.create)(request),
  )
  ..get(
    '/api/training-slots/<id>',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.getSlot(req, id),
    )(request),
  )
  ..put(
    '/api/training-slots/<id>',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.update(req, id),
    )(request),
  )
  ..post(
    '/api/training-slots/<id>/publish',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.publish(req, id),
    )(request),
  )
  ..post(
    '/api/training-slots/<id>/unpublish',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.unpublish(req, id),
    )(request),
  )
  ..post(
    '/api/training-slots/<id>/archive',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.archive(req, id),
    )(request),
  )
  ..post(
    '/api/training-slots/<id>/restore',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.restore(req, id),
    )(request),
  )
  ..post(
    '/api/training-slots/<id>/lessons',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.createLessons(req, id),
    )(request),
  )
  ..get(
    '/api/training-slots/<id>/lessons',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.lessons(req, id),
    )(request),
  )
  ..get(
    '/api/lessons/reschedules',
    (Request request) => _guardByPath(
      (Request req) => _trainingSlotController.reschedules(req),
    )(request),
  )
  ..get(
    '/api/lessons/<id>',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.lesson(req, id),
    )(request),
  )
  ..post(
    '/api/lessons/<id>/cancel',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.cancelLesson(req, id),
    )(request),
  )
  ..post(
    '/api/training-slots/<id>/apply-schedule',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.applySchedule(req, id),
    )(request),
  )
  ..post(
    '/api/training-slots/<id>/cancel-lessons',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.cancelAllLessons(req, id),
    )(request),
  )
  ..post(
    '/api/lessons/<id>/attendance',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.markAttendance(req, id),
    )(request),
  )
  ..post(
    '/api/lessons/<id>/complete',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.completeLesson(req, id),
    )(request),
  )
  ..post(
    '/api/lessons/<id>/reschedule',
    (Request request, String id) => _guardByPath(
      (Request req) => _trainingSlotController.rescheduleLesson(req, id),
    )(request),
  )
  // Разовые закрытия центра: праздники, приостановка, техзакрытие.
  ..get(
    '/api/center-closures',
    (Request request) => _guardByPath(_centerClosureController.list)(request),
  )
  ..get(
    '/api/center-closures/preview',
    (Request request) =>
        _guardByPath(_centerClosureController.preview)(request),
  )
  ..post(
    '/api/center-closures',
    (Request request) => _guardByPath(_centerClosureController.create)(request),
  )
  ..post(
    '/api/center-closures/<id>/cancel',
    (Request request, String id) => _guardByPath(
      (Request req) => _centerClosureController.cancel(req, id),
    )(request),
  )
  ..get(
    '/api/center-closures/<id>/restore-preview',
    (Request request, String id) => _guardByPath(
      (Request req) => _centerClosureController.restorePreview(req, id),
    )(request),
  )
  ..post(
    '/api/center-closures/<id>/restore-lessons',
    (Request request, String id) => _guardByPath(
      (Request req) => _centerClosureController.restore(req, id),
    )(request),
  )
  // Разовые закрытия помещений: приостановка и техзакрытие.
  ..get(
    '/api/room-closures',
    (Request request) => _guardByPath(_roomClosureController.list)(request),
  )
  ..get(
    '/api/room-closures/preview',
    (Request request) => _guardByPath(_roomClosureController.preview)(request),
  )
  ..post(
    '/api/room-closures',
    (Request request) => _guardByPath(_roomClosureController.create)(request),
  )
  ..post(
    '/api/room-closures/<id>/cancel',
    (Request request, String id) => _guardByPath(
      (Request req) => _roomClosureController.cancel(req, id),
    )(request),
  )
  ..get(
    '/api/room-closures/<id>/restore-preview',
    (Request request, String id) => _guardByPath(
      (Request req) => _roomClosureController.restorePreview(req, id),
    )(request),
  )
  ..post(
    '/api/room-closures/<id>/restore-lessons',
    (Request request, String id) => _guardByPath(
      (Request req) => _roomClosureController.restore(req, id),
    )(request),
  )
  // Manager routes
  ..get(
    '/api/manager/clients',
    (Request request) =>
        _managerHandler(ManagerController.getAssignedClients)(request),
  )
  ..get(
    '/api/manager/instructors',
    (Request request) =>
        _managerHandler(ManagerController.getAssignedInstructors)(request),
  )
  ..get(
    '/api/manager/trainers',
    (Request request) =>
        _managerHandler(ManagerController.getAssignedTrainers)(request),
  )
  ..post(
    '/api/managers/<id>/clients',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => ManagerController.assignClients(req, id),
    )(request),
  )
  ..get(
    '/api/managers/<id>/clients/ids',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => ManagerController.getAssignedClientIds(req, id),
    )(request),
  )
  ..post(
    '/api/managers/<id>/instructors',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => ManagerController.assignInstructors(req, id),
    )(request),
  )
  ..get(
    '/api/managers/<id>/instructors/ids',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => ManagerController.getAssignedInstructorIds(req, id),
    )(request),
  )
  ..post(
    '/api/managers/<id>/trainers',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => ManagerController.assignTrainers(req, id),
    )(request),
  )
  ..get(
    '/api/managers/<id>/trainers/ids',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => ManagerController.getAssignedTrainerIds(req, id),
    )(request),
  )
  // Routes for admins to get data for a specific manager
  ..get(
    '/api/managers/<id>/clients',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => ManagerController.getAssignedClientsForManager(req, id),
    )(request),
  )
  ..get(
    '/api/managers/<id>/instructors',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) =>
          ManagerController.getAssignedInstructorsForManager(req, id),
    )(request),
  )
  ..get(
    '/api/managers/<id>/trainers',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) => ManagerController.getAssignedTrainersForManager(req, id),
    )(request),
  )
  // Instructor routes
  ..get(
    '/api/instructor/clients',
    (Request request) =>
        _instructorHandler(InstructorController.getAssignedClients)(request),
  )
  ..get(
    '/api/instructor/trainers',
    (Request request) =>
        _instructorHandler(InstructorController.getAssignedTrainers)(request),
  )
  ..get(
    '/api/instructor/manager',
    (Request request) =>
        _instructorHandler(InstructorController.getAssignedManager)(request),
  )
  // Routes for admins to get data for a specific instructor
  ..get(
    '/api/instructors/<id>/clients',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) =>
          InstructorController.getAssignedClientsForInstructor(req, id),
    )(request),
  )
  ..get(
    '/api/instructors/<id>/trainers',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) =>
          InstructorController.getAssignedTrainersForInstructor(req, id),
    )(request),
  )
  ..get(
    '/api/instructors/<id>/manager',
    (Request request, String id) => _adminOnlyHandler(
      (Request req) =>
          InstructorController.getAssignedManagerForInstructor(req, id),
    )(request),
  )
  // Dashboard routes
  ..get(
    '/api/dashboard/client/<userId>',
    (Request request, String userId) => _protectedHandler(
      (Request req) => DashboardController.getClientDashboardData(req, userId),
    )(request),
  )
  // Client routes
  ..get(
    '/api/client/groups',
    (Request request) =>
        _protectedHandler(_trainingGroupsController.getClientGroups)(request),
  )
  ..get(
    '/api/client/groups/<id>/announcements',
    (Request request, String id) => _protectedHandler(
      (Request req) =>
          _trainingGroupsController.getClientGroupAnnouncements(req, id),
    )(request),
  )
  ..get(
    '/api/client/groups/<id>/schedule',
    (Request request, String id) => _protectedHandler(
      (Request req) => _groupScheduleController.getClientSchedule(req, id),
    )(request),
  )
  ..get(
    '/api/client/trainer-slots',
    (Request request) =>
        _protectedHandler(_clientSlotBookingController.list)(request),
  )
  ..get(
    '/api/client/trainers',
    (Request request) =>
        _protectedHandler(_clientSlotBookingController.trainers)(request),
  )
  ..post(
    '/api/client/trainer-slots/<id>/book',
    (Request request, String id) => _protectedHandler(
      (Request req) => _clientSlotBookingController.book(req, id),
    )(request),
  )
  ..post(
    '/api/client/trainer-slots/<id>/cancel',
    (Request request, String id) => _protectedHandler(
      (Request req) => _clientSlotBookingController.cancel(req, id),
    )(request),
  )
  ..post(
    '/api/client/groups/<id>/announcements/read',
    (Request request, String id) => _protectedHandler(
      (Request req) =>
          _trainingGroupsController.markClientAnnouncementsRead(req, id),
    )(request),
  )
  // Своя цифровая клубная карта: доступ только владельцу.
  ..get(
    '/api/client/club-cards',
    (Request request) => _protectedHandler(
      (Request req) => _clientClubCardController.listMine(req),
    )(request),
  )
  ..get(
    '/api/client/club-cards/<id>',
    (Request request, String id) => _protectedHandler(
      (Request req) => _clientClubCardController.getMine(req, id),
    )(request),
  )
  ..get(
    '/api/client/club-cards/<id>/qr',
    (Request request, String id) => _protectedHandler(
      (Request req) => _clientClubCardController.qrMine(req, id),
    )(request),
  )
  ..put(
    '/api/client/profile',
    (Request request) =>
        _protectedHandler(_usersController.updateClientProfile)(request),
  )
  ..get(
    '/api/client/instructor',
    (Request request) =>
        _protectedHandler(_usersController.getInstructorForClient)(request),
  )
  ..get(
    '/api/client/manager',
    (Request request) =>
        _protectedHandler(_usersController.getManagerForClient)(request),
  )
  ..get(
    '/api/client/trainer',
    (Request request) =>
        _protectedHandler(_usersController.getTrainerForClient)(request),
  )
  ..get(
    '/api/client/anthropometry',
    (Request request) =>
        _protectedHandler(AnthropometryController.getAnthropometry)(request),
  )
  ..post(
    '/api/client/anthropometry',
    (Request request) =>
        _protectedHandler(AnthropometryController.saveAnthropometry)(request),
  )
  ..get(
    '/api/client/anthropometry/fixed',
    (Request request) => _protectedHandler(
      AnthropometryController.getFixedAnthropometry,
    )(request),
  )
  ..post(
    '/api/client/anthropometry/fixed',
    (Request request) => _protectedHandler(
      AnthropometryController.saveFixedAnthropometry,
    )(request),
  )
  ..post(
    '/api/client/anthropometry/photo',
    (Request request) =>
        _protectedHandler(AnthropometryController.uploadPhoto)(request),
  )
  ..get(
    '/api/client/anthropometry/somatotype',
    (Request request) =>
        _protectedHandler(AnthropometryController.getSomatotype)(request),
  )
  ..get(
    '/api/client/anthropometry/whtr-profiles',
    (Request request) =>
        _protectedHandler(AnthropometryController.getWhtrProfiles)(request),
  )
  ..get(
    '/api/client/anthropometry/measurements/<id>/whtr',
    (Request request, String id) => _protectedHandler(
      (Request req) => AnthropometryController.getWhtrForMeasurement(req, id),
    )(request),
  )
  ..get(
    '/api/client/calorie-tracking',
    (Request request) => _guardByPath(
      CalorieTrackingController.getCalorieTrackingDataForClient,
    )(request),
  )
  ..post(
    '/api/client/calorie-tracking',
    (Request request) => _guardByPath(
      CalorieTrackingController.addCalorieTrackingEntry,
    )(request),
  )
  ..put(
    '/api/client/calorie-tracking/<id>',
    (Request request, String id) => _guardByPath(
      (Request req) =>
          CalorieTrackingController.updateCalorieTrackingEntry(req, id),
    )(request),
  )
  ..delete(
    '/api/client/calorie-tracking/<id>',
    (Request request, String id) => _guardByPath(
      (Request req) =>
          CalorieTrackingController.deleteCalorieTrackingEntry(req, id),
    )(request),
  )
  ..get(
    '/api/client/progress',
    (Request request) =>
        _protectedHandler(ProgressController.getProgressDataForClient)(request),
  )
  ..get(
    '/api/recommendations/<id>',
    (Request request, String id) => _protectedHandler(
      (Request req) => RecommendationsController.getRecommendation(
        req,
        id,
        _permissionService,
      ),
    )(request),
  )
  ..get(
    '/api/clients/<userId>/measurements/<measurementId>/metabolic-rate',
    (Request request, String userId, String measurementId) => _protectedHandler(
      (Request req) => RecommendationsController.getMetabolicRate(
        req,
        userId,
        measurementId,
        _permissionService,
      ),
    )(request),
  )
  // Свои предпочтения — только просмотр; изменение доступно лишь
  // администратору и менеджеру через `/api/clients/<id>/preferences`.
  ..get(
    '/api/client/preferences',
    (Request request) =>
        _protectedHandler(ClientPreferenceController.getMyPreferences)(request),
  )
  // Admin routes for client anthropometry
  ..get(
    '/api/admin/clients/<id>/anthropometry',
    (Request request, String id) => _adminHandler(
      (Request req) => AnthropometryController.getAnthropometry(req, id),
    )(request),
  )
  ..post(
    '/api/admin/clients/<id>/anthropometry',
    (Request request, String id) => _adminHandler(
      (Request req) => AnthropometryController.saveAnthropometry(req, id),
    )(request),
  )
  ..get(
    '/api/admin/clients/<id>/anthropometry/fixed',
    (Request request, String id) => _adminHandler(
      (Request req) => AnthropometryController.getFixedAnthropometry(req, id),
    )(request),
  )
  ..post(
    '/api/admin/clients/<id>/anthropometry/fixed',
    (Request request, String id) => _adminHandler(
      (Request req) => AnthropometryController.saveFixedAnthropometry(req, id),
    )(request),
  )
  ..get(
    '/api/admin/clients/<id>/anthropometry/somatotype',
    (Request request, String id) => _adminHandler(
      (Request req) => AnthropometryController.getSomatotype(req, id),
    )(request),
  )
  ..get(
    '/api/admin/clients/<id>/anthropometry/whtr-profiles',
    (Request request, String id) => _adminHandler(
      (Request req) => AnthropometryController.getWhtrProfiles(req, id),
    )(request),
  )
  ..post(
    '/api/admin/clients/<id>/anthropometry/<measurementId>/archive',
    (Request request, String id, String measurementId) => _adminHandler(
      (Request req) => AnthropometryController.archiveAnthropometryMeasurement(
        req,
        id,
        measurementId,
      ),
    )(request),
  )
  ..put(
    '/api/admin/clients/<id>/anthropometry/<measurementId>/unarchive',
    (Request request, String id, String measurementId) => _adminHandler(
      (Request req) =>
          AnthropometryController.unarchiveAnthropometryMeasurement(
            req,
            id,
            measurementId,
          ),
    )(request),
  )
  ..get(
    '/api/admin/clients/<id>/measurements/<measurementId>/whtr',
    (Request request, String id, String measurementId) => _adminHandler(
      (Request req) =>
          AnthropometryController.getWhtrForMeasurement(req, measurementId),
    )(request),
  )
  // Work Schedule routes
  ..get(
    '/api/work-schedules',
    (Request request) =>
        _guardByPath(WorkScheduleController.getWorkSchedules)(request),
  )
  ..get(
    '/api/work-schedules/<id>/conflicts',
    (Request request, String id) => _guardByPath(
      (Request req) => WorkScheduleController.getConflicts(req, id),
    )(request),
  )
  ..post(
    '/api/work-schedules',
    (Request request) =>
        _adminHandler(WorkScheduleController.createWorkSchedule)(request),
  )
  ..put(
    '/api/work-schedules',
    (Request request) =>
        _adminHandler(WorkScheduleController.updateWorkSchedule)(request),
  )
  ..delete(
    '/api/work-schedules',
    (Request request) =>
        _adminHandler(WorkScheduleController.deleteWorkSchedule)(request),
  )
  // Chat routes
  ..get(
    '/api/chats',
    (Request request) => _guardByPath(ChatHttpController.getChats)(request),
  )
  ..get(
    '/api/chats/stats',
    (Request request) =>
        _protectedHandler(ChatHttpController.getStats)(request),
  )
  ..get(
    '/api/chats/<id>/messages',
    (Request request, String id) => _protectedHandler(
      (Request req) => ChatHttpController.getMessages(req, id),
    )(request),
  )
  ..post(
    '/api/chats/private',
    (Request request) =>
        _guardByPath(ChatHttpController.createOrGetPrivateChat)(request),
  )
  ..post(
    '/api/chat',
    (Request request) => _guardByPath(
      (Request req) => ChatHttpController.createGroupChat(req),
    )(request),
  ) // New route for group chat
  ..get(
    '/api/chat/ws',
    (Request request) => _guardByPath(ChatWsController.handler)(request),
  )
  // Training Groups routes (Admin access)
  ..mount(
    '/api/training_groups',
    _employeeRolesOrAdminHandler(_trainingGroupsController.router.call),
  )
  // Analytic Groups routes (Admin access)
  ..mount(
    '/api/analytic_groups',
    _adminHandler(_analyticGroupsController.router.call),
  )
  ..mount(
    '/api/partner_companies',
    _adminHandler(_partnerCompaniesController.router.call),
  )
  ..mount(
    '/api/corporate_slot_bookings',
    _adminHandler(_corporateBookingController.router.call),
  )
  // Group Schedule routes (Admin access)
  ..mount(
    '/api/group_schedules',
    _adminHandler(_groupScheduleController.router.call),
  )
  // Infrastructure routes
  ..mount(
    '/api/rooms',
    _guardByPath((Request request) {
      final router = Router();
      router.mount('/', _roomController.router.call);
      router.mount('/', _roomScheduleController.router.call);
      return router.call(request);
    }),
  )
  ..mount('/api/equipment/items', (Request request) {
    final router = Router();
    router.mount('/', _equipmentItemController.handler);
    return _adminHandler(router.call)(request);
  })
  ..mount(
    '/api/equipment/types',
    _adminHandler(_equipmentTypeController.handler),
  )
  ..mount(
    '/api/maintenance/standards',
    _adminHandler(_repairTimeStandardController.router.call),
  )
  ..mount('/api/maintenance', _adminHandler(_maintenanceController.handler))
  ..mount(
    '/api/bookings',
    _adminHandler(_equipmentBookingController.router.call),
  )
  ..mount('/api/buildings', _adminHandler(_buildingController.router.call))
  // Support Staff routes (Admin access)
  ..get('/api/support-staff', _adminHandler(_supportStaffController.getAll))
  ..post('/api/support-staff', _adminHandler(_supportStaffController.create))
  ..get('/api/support-staff/<id>', (Request request, String id) {
    return _adminHandler(
      (Request req) => _supportStaffController.getById(req, id),
    )(request);
  })
  ..put('/api/support-staff/<id>', (Request request, String id) {
    return _adminHandler(
      (Request req) => _supportStaffController.update(req, id),
    )(request);
  })
  ..delete('/api/support-staff/<id>', (Request request, String id) {
    return _adminHandler(
      (Request req) => _supportStaffController.archive(req, id),
    )(request);
  })
  ..put('/api/support-staff/<id>/unarchive', (Request request, String id) {
    return _adminHandler(
      (Request req) => _supportStaffController.unarchive(req, id),
    )(request);
  })
  ..get('/api/support-staff/<staffId>/competencies', (
    Request request,
    String staffId,
  ) {
    return _adminHandler(
      (Request req) => _supportStaffController.getCompetencies(req, staffId),
    )(request);
  })
  ..post('/api/support-staff/<staffId>/competencies', (
    Request request,
    String staffId,
  ) {
    return _adminHandler(
      (Request req) => _supportStaffController.addCompetency(req, staffId),
    )(request);
  })
  ..delete('/api/support-staff/<staffId>/competencies/<compId>', (
    Request request,
    String staffId,
    String compId,
  ) {
    return _adminHandler(
      (Request req) =>
          _supportStaffController.deleteCompetency(req, staffId, compId),
    )(request);
  })
  ..get(
    '/api/appointments',
    (Request request) =>
        _servicesStaffHandler(_appointmentController.getAll)(request),
  )
  ..post('/api/appointments/<id>/complete', (Request request, String id) {
    return _appointmentsActHandler(
      (Request req) => _appointmentController.complete(req, id),
    )(request);
  })
  ..post('/api/appointments/<id>/skip', (Request request, String id) {
    return _appointmentsActHandler(
      (Request req) => _appointmentController.skip(req, id),
    )(request);
  })
  // Каталог услуг: чтение для всех авторизованных.
  ..get(
    '/api/services',
    (Request request) =>
        _guardByPath(_serviceCatalogController.getAll)(request),
  )
  ..get(
    '/api/services/types',
    (Request request) =>
        _guardByPath(_serviceCatalogController.getTypes)(request),
  )
  ..get(
    '/api/services/specializations',
    (Request request) =>
        _guardByPath(_serviceCatalogController.getSpecializations)(request),
  )
  ..get('/api/services/<id>', (Request request, String id) {
    return _guardByPath(
      (Request req) => _serviceCatalogController.getById(req, id),
    )(request);
  })
  ..post(
    '/api/services',
    (Request request) =>
        _catalogManageHandler(_serviceCatalogController.create)(request),
  )
  ..put('/api/services/<id>', (Request request, String id) {
    return _catalogManageHandler(
      (Request req) => _serviceCatalogController.update(req, id),
    )(request);
  })
  ..post('/api/services/<id>/archive', (Request request, String id) {
    return _catalogManageHandler(
      (Request req) => _serviceCatalogController.archive(req, id),
    )(request);
  })
  ..post('/api/services/<id>/unarchive', (Request request, String id) {
    return _catalogManageHandler(
      (Request req) => _serviceCatalogController.unarchive(req, id),
    )(request);
  })
  // Оформление услуги — менеджер и администратор.
  ..post(
    '/api/service-purchases',
    (Request request) =>
        _purchaseCreateHandler(_servicePurchaseController.create)(request),
  )
  ..get(
    '/api/service-purchases',
    (Request request) =>
        _guardByPath(_servicePurchaseController.getHistory)(request),
  )
  ..post(
    '/api/service-purchases/<id>/activate',
    (Request request, String id) => _guardByPath(
      (Request req) => _servicePurchaseController.activate(req, id),
    )(request),
  )
  ..post(
    '/api/service-purchases/<id>/payment',
    (Request request, String id) => _purchaseManageHandler(
      (Request req) => _servicePurchaseController.registerPayment(req, id),
    )(request),
  )
  ..put('/api/service-purchases/<id>', (Request request, String id) {
    return _purchaseManageHandler(
      (Request req) => _servicePurchaseController.update(req, id),
    )(request);
  })
  ..post('/api/service-purchases/<id>/archive', (Request request, String id) {
    return _purchaseManageHandler(
      (Request req) => _servicePurchaseController.archive(req, id),
    )(request);
  })
  ..post(
    '/api/service-purchases/<id>/unarchive',
    (Request request, String id) => _purchaseManageHandler(
      (Request req) => _servicePurchaseController.unarchive(req, id),
    )(request),
  )
  // Виды клубных карт: каталог тарифов.
  ..get(
    '/api/catalog/club-cards',
    (Request request) => _guardByPath(_clubCardTariffController.list)(request),
  )
  ..get('/api/catalog/club-cards/<id>', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clubCardTariffController.getById(req, id),
    )(request);
  })
  ..post(
    '/api/catalog/club-cards',
    (Request request) =>
        _guardByPath(_clubCardTariffController.create)(request),
  )
  ..put('/api/catalog/club-cards/<id>', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clubCardTariffController.update(req, id),
    )(request);
  })
  ..post('/api/catalog/club-cards/<id>/archive', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clubCardTariffController.archive(req, id),
    )(request);
  })
  ..post('/api/catalog/club-cards/<id>/unarchive', (
    Request request,
    String id,
  ) {
    return _guardByPath(
      (Request req) => _clubCardTariffController.unarchive(req, id),
    )(request);
  })
  // Выпущенные клубные карты клиентов.
  ..get(
    '/api/club-cards',
    (Request request) => _guardByPath(_clientClubCardController.list)(request),
  )
  ..post(
    '/api/club-cards',
    (Request request) => _guardByPath(_clientClubCardController.issue)(request),
  )
  ..post(
    '/api/club-cards/qr/validate',
    (Request request) =>
        _guardByPath(_clientClubCardController.validateQr)(request),
  )
  ..get('/api/club-cards/<id>', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.getById(req, id),
    )(request);
  })
  ..get('/api/club-cards/<id>/qr', (Request request, String id) {
    return _guardByPath((Request req) => _clientClubCardController.qr(req, id))(
      request,
    );
  })
  ..post('/api/club-cards/<id>/activate', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.activate(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/freeze', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.freeze(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/unfreeze', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.unfreeze(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/extend', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.extend(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/block', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.block(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/unblock', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.unblock(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/close', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.close(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/payment', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.registerPayment(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/consume', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.consume(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/restore', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.restore(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/archive', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.archive(req, id),
    )(request);
  })
  ..post('/api/club-cards/<id>/unarchive', (Request request, String id) {
    return _guardByPath(
      (Request req) => _clientClubCardController.unarchive(req, id),
    )(request);
  })
  ..get('/api/clients/<id>/services', (Request request, String id) {
    return _guardByPath(
      (Request req) => _servicePurchaseController.getClientServices(req, id),
    )(request);
  })
  // Предпочтения клиента: просмотр — по праву `clients.view`,
  // изменение — по `clients.edit` (администратор и менеджер).
  ..get('/api/clients/<id>/preferences', (Request request, String id) {
    return _guardByPath(
      (Request req) => ClientPreferenceController.getClientPreferences(req, id),
    )(request);
  })
  ..put('/api/clients/<id>/preferences', (Request request, String id) {
    return _guardByPath(
      (Request req) =>
          ClientPreferenceController.updateClientPreferences(req, id),
    )(request);
  })
  ..post(
    '/api/measurements/visualize',
    _protectedHandler(MeasurementsController.getVisualizationData),
  )
  // Интеграция с бухгалтерией / 1С — только администратор.
  ..get(
    '/api/integrations/1c/settings',
    (Request request) =>
        _guardByPath(_integration1CController.listSettings)(request),
  )
  ..put(
    '/api/integrations/1c/settings',
    (Request request) =>
        _guardByPath(_integration1CController.saveSettings)(request),
  )
  ..post(
    '/api/integrations/1c/test-connection',
    (Request request) =>
        _guardByPath(_integration1CController.testConnection)(request),
  )
  ..post(
    '/api/integrations/1c/sync',
    (Request request) => _guardByPath(_integration1CController.sync)(request),
  )
  ..get(
    '/api/integrations/1c/status',
    (Request request) => _guardByPath(_integration1CController.status)(request),
  )
  ..get(
    '/api/integrations/1c/queue',
    (Request request) => _guardByPath(_integration1CController.queue)(request),
  )
  ..post(
    '/api/integrations/1c/queue/<id>/retry',
    (Request request, String id) => _guardByPath(
      (Request req) => _integration1CController.retryQueueItem(req, id),
    )(request),
  )
  ..post(
    '/api/integrations/1c/queue/<id>/cancel',
    (Request request, String id) => _guardByPath(
      (Request req) => _integration1CController.cancelQueueItem(req, id),
    )(request),
  )
  ..get(
    '/api/integrations/1c/logs',
    (Request request) => _guardByPath(_integration1CController.logs)(request),
  )
  ..get(
    '/api/integrations/1c/logs/export',
    (Request request) =>
        _guardByPath(_integration1CController.exportLogs)(request),
  )
  ..get(
    '/api/integrations/1c/mappings',
    (Request request) =>
        _guardByPath(_integration1CController.listMappings)(request),
  )
  ..put(
    '/api/integrations/1c/mappings',
    (Request request) =>
        _guardByPath(_integration1CController.upsertMappings)(request),
  )
  // Импорт и экспорт основных таблиц через XLSX — только администратор.
  ..get(
    '/api/data-exchange/entities',
    (Request request) =>
        _guardByPath(_dataExchangeController.entities)(request),
  )
  ..get(
    '/api/data-exchange/export',
    (Request request) =>
        _guardByPath(_dataExchangeController.exportXlsx)(request),
  )
  ..post(
    '/api/data-exchange/import',
    (Request request) =>
        _guardByPath(_dataExchangeController.importXlsx)(request),
  );
