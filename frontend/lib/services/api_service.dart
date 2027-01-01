import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/modules/chat/chat_models.dart';

import 'api/admin_api.dart';
import 'api/auth_api.dart';
import 'api/base_api.dart';
export 'api/base_api.dart' show ApiException;
import 'api/catalogs_api.dart';
import 'api/center_api.dart';
import 'api/chat_api.dart';
import 'api/client_api.dart';
import 'api/groups_api.dart';
import 'api/infrastructure_api.dart';
import 'api/maintenance_api.dart';
import 'api/instructor_api.dart';
import 'api/manager_api.dart';
import 'api/recommendation_api.dart';
import 'api/room_schedule_api.dart';
import 'api/schedule_api.dart';
import 'api/training_slot_api.dart';
import 'api/timesheets_api.dart';
import 'api/reports_api.dart';
import 'api/center_closure_api.dart';
import 'api/room_closure_api.dart';
import 'api/support_staff_api.dart';
import 'api/employee_api.dart';
import 'api/notifications_api.dart';
import 'api/login_page_api.dart';
import 'api/public_info_api.dart';
import 'api/news_api.dart';
import 'api/leads_api.dart';
import 'package:fitman_common/modules/support_staff/competency.model.dart';
import 'package:fitman_common/modules/support_staff/support_staff.model.dart';
import 'package:fitman_common/modules/groups/training_group_replacement_employee.model.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:fitman_common/modules/groups/analytic_group.model.dart';
import 'package:fitman_common/modules/groups/group_schedule.model.dart';
import 'package:fitman_common/modules/groups/training_group_type.model.dart';
import 'package:fitman_common/modules/rooms/room_schedule.model.dart';

class ApiService {
  // Instantiate all the modular services
  static final AuthApiService _authApi = AuthApiService();
  static final InfrastructureApiService _infrastructureApi =
      InfrastructureApiService();
  static final MaintenanceApiService _maintenanceApi = MaintenanceApiService();
  static final GroupsApiService _groupsApi = GroupsApiService();
  static final ChatApiService _chatApi = ChatApiService();
  static final ManagerApiService _managerApi = ManagerApiService();
  static final InstructorApiService _instructorApi = InstructorApiService();
  static final ClientApiService _clientApi = ClientApiService();
  static final CatalogsApiService _catalogsApi = CatalogsApiService();
  static final ScheduleApiService _scheduleApi = ScheduleApiService();
  static final AdminApiService _adminApi = AdminApiService();
  static final RecommendationApiService _recommendationApi =
      RecommendationApiService();
  static final SupportStaffApi _supportStaffApi = SupportStaffApi();
  static final RoomScheduleApiService _roomScheduleApi =
      RoomScheduleApiService();
  static final EmployeeApiService _employeeApi = EmployeeApiService();
  static final TrainingSlotApi _trainingSlotApi = TrainingSlotApi();
  static final TimesheetsApiService _timesheetsApi = TimesheetsApiService();
  static final ReportsApiService _reportsApi = ReportsApiService();
  static final CenterClosureApi _centerClosureApi = CenterClosureApi();
  static final RoomClosureApi _roomClosureApi = RoomClosureApi();
  static final CenterApiService _centerApi = CenterApiService();
  static final NotificationsApi _notificationsApi = NotificationsApi();
  static final LoginPageApiService _loginPageApi = LoginPageApiService();
  static final PublicInfoApiService _publicInfoApi = PublicInfoApiService();
  static final NewsApiService _newsApi = NewsApiService();
  static final LeadsApiService _leadsApi = LeadsApiService();

  // --- Token and Session Management ---
  static Future<void> init() => BaseApiService.init();
  static Future<void> saveToken(String token) =>
      BaseApiService.saveToken(token);
  static Future<void> clearToken() => BaseApiService.clearToken();
  static String? get currentToken => BaseApiService.currentToken;
  static String get baseUrl => BaseApiService.baseUrl;

  // --- Страница входа ---
  static Future<PublicLoginPageData> getPublicLoginPage() =>
      _loginPageApi.getPublicPage();

  static Future<LoginPageAdminData> getAdminLoginPage() =>
      _loginPageApi.getAdminPage();

  static Future<LoginPageAdminData> saveAdminLoginPage({
    required bool isEnabled,
    required LoginPageCarouselMode carouselMode,
    required String headline,
    required String contactPhone,
    required String contactAddress,
    required String contactHours,
    required List<LoginPageSlide> slides,
  }) => _loginPageApi.saveAdminPage(
    isEnabled: isEnabled,
    carouselMode: carouselMode,
    headline: headline,
    contactPhone: contactPhone,
    contactAddress: contactAddress,
    contactHours: contactHours,
    slides: slides,
  );

  static Future<CenterLoad> getPublicCenterLoad() =>
      _publicInfoApi.getCenterLoad();

  static Future<PublicSchedule> getPublicSchedule(DateTime date) =>
      _publicInfoApi.getSchedule(date);

  static Future<List<LoginNews>> getPublicNews() => _newsApi.getPublicNews();

  static Future<List<LoginNews>> getAdminNews() => _newsApi.getAdminNews();

  static Future<LoginNews> createNews({
    required String title,
    required String body,
    required bool isPublished,
  }) => _newsApi.createNews(title: title, body: body, isPublished: isPublished);

  static Future<LoginNews> updateNews({
    required String id,
    required String title,
    required String body,
    required bool isPublished,
  }) => _newsApi.updateNews(
    id: id,
    title: title,
    body: body,
    isPublished: isPublished,
  );

  static Future<void> deleteNews(String id) => _newsApi.deleteNews(id);

  static Future<List<PublicDirection>> getPublicDirections() =>
      _publicInfoApi.getDirections();

  static Future<List<PublicStaffMember>> getPublicStaff() =>
      _publicInfoApi.getStaff();

  static Future<List<CenterPhoto>> getPublicCenterPhotos() =>
      _publicInfoApi.getCenterPhotos();

  static Future<CenterPhoto> uploadCenterPhoto(
    List<int> photoBytes,
    String fileName, {
    String caption = '',
  }) =>
      _publicInfoApi.uploadCenterPhoto(photoBytes, fileName, caption: caption);

  static Future<void> deleteCenterPhoto(String id) =>
      _publicInfoApi.deleteCenterPhoto(id);

  static Future<List<PublicScheduleLesson>> getPublicUpcomingLessons({
    int limit = 3,
  }) => _publicInfoApi.getUpcomingLessons(limit: limit);

  static Future<void> createLead({
    required String name,
    required String phone,
    required String direction,
    required String comment,
    required bool consent,
  }) => _leadsApi.createLead(
    name: name,
    phone: phone,
    direction: direction,
    comment: comment,
    consent: consent,
  );

  static Future<List<LoginLead>> getAdminLeads({
    int? status,
    String? search,
    String? assigneeId,
  }) => _leadsApi.getAdminLeads(
    status: status,
    search: search,
    assigneeId: assigneeId,
  );

  static Future<LoginLeadDetail> getAdminLead(String id) =>
      _leadsApi.getAdminLead(id);

  static Future<LoginLead> updateAdminLead(
    String id, {
    int? status,
    bool assigneeProvided = false,
    String? assigneeId,
    bool nextContactProvided = false,
    DateTime? nextContactAt,
  }) => _leadsApi.updateAdminLead(
    id,
    status: status,
    assigneeProvided: assigneeProvided,
    assigneeId: assigneeId,
    nextContactProvided: nextContactProvided,
    nextContactAt: nextContactAt,
  );

  static Future<LoginLeadDetail> addLeadComment(String id, String body) =>
      _leadsApi.addLeadComment(id, body);

  static Future<List<LoginLeadTrialOption>> getLeadTrialOptions(String id) =>
      _leadsApi.getLeadTrialOptions(id);

  static Future<User?> getLeadClientCandidate(String id) =>
      _leadsApi.getLeadClientCandidate(id);

  static Future<LoginLeadDetail> bookLeadTrial(String id, String lessonId) =>
      _leadsApi.bookLeadTrial(id, lessonId);

  static Future<LoginLeadDetail> convertLead(
    String id, {
    String? userId,
    String? password,
    String? email,
    String? firstName,
    String? lastName,
  }) => _leadsApi.convertLead(
    id,
    userId: userId,
    password: password,
    email: email,
    firstName: firstName,
    lastName: lastName,
  );

  static Future<List<User>> getLeadManagers() => _leadsApi.getLeadManagers();

  static Future<LoginLead> setLeadProcessed(String id, bool processed) =>
      _leadsApi.setLeadProcessed(id, processed);

  // --- Center settings ---
  static Future<Map<String, dynamic>> getPublicConfig() =>
      _centerApi.getPublicConfig();
  static Future<Map<String, dynamic>> getCenterSettings() =>
      _centerApi.getCenterSettings();
  static Future<Map<String, dynamic>> updateCenterSettings(
    String timezone, {
    required int bufferMinutes,
  }) => _centerApi.updateCenterSettings(timezone, bufferMinutes: bufferMinutes);

  // --- Auth & User Methods ---
  static Future<AuthResponse> login(String phone, String password) =>
      _authApi.login(phone, password);

  static Future<AuthResponse> register({
    required String? email,
    required String password,
    required String firstName,
    required String lastName,
    required List<String> roles,
    String? phone,
    String? gender,
    DateTime? dateOfBirth,
  }) => _authApi.register(
    email: email,
    password: password,
    firstName: firstName,
    lastName: lastName,
    roles: roles,
    phone: phone,
    gender: gender,
    dateOfBirth: dateOfBirth,
  );

  static Future<User> checkTokenAndGetUser() => _authApi.checkTokenAndGetUser();
  static Future<User> createUser(CreateUserRequest request) =>
      _authApi.createUser(request);
  static Future<User> updateUser(UpdateUserRequest request) =>
      _authApi.updateUser(request);
  static Future<List<User>> getUsers({
    String? role,
    int? offset,
    int? limit,
    bool? isArchived,
    String? managerId,
    String? trainerId,
    String? groupId,
  }) => _authApi.getUsers(
    role: role,
    offset: offset,
    limit: limit,
    isArchived: isArchived,
    managerId: managerId,
    trainerId: trainerId,
    groupId: groupId,
  );
  static Future<User> getUserById(String userId) =>
      _authApi.getUserById(userId);
  static Future<List<Role>> getAllRoles() => _authApi.getAllRoles();
  static Future<List<Role>> getUserRoles(String userId) =>
      _authApi.getUserRoles(userId);
  static Future<void> updateUserRoles(String userId, List<String> roleNames) =>
      _authApi.updateUserRoles(userId, roleNames);
  static Future<void> archiveUser(String userId, {String? reason}) =>
      _authApi.archiveUser(userId, reason: reason);
  static Future<Map<String, dynamic>> uploadAvatar(
    List<int> photoBytes,
    String fileName,
    String userId,
  ) => _authApi.uploadAvatar(photoBytes, fileName, userId);
  static Future<void> resetUserPassword(String userId, String newPassword) =>
      _authApi.resetUserPassword(userId, newPassword);

  // --- Employee Competency Methods ---
  static Future<List<Competency>> getEmployeeCompetencies(String userId) =>
      _employeeApi.getCompetencies(userId);
  static Future<Competency> addEmployeeCompetency(
    String userId,
    Competency competency,
  ) => _employeeApi.addCompetency(userId, competency);
  static Future<void> deleteEmployeeCompetency(
    String userId,
    String competencyId,
  ) => _employeeApi.deleteCompetency(userId, competencyId);

  // --- Infrastructure Methods ---
  static Future<List<Room>> getAllRooms({
    String? buildingId,
    int? roomType,
    bool? isActive,
    bool? isArchived,
  }) => _infrastructureApi.getAllRooms(
    buildingId: buildingId,
    roomType: roomType,
    isActive: isActive,
    isArchived: isArchived,
  );
  static Future<Room> getRoomById(String id) =>
      _infrastructureApi.getRoomById(id);
  static Future<Map<String, dynamic>> getRoomTimeline(
    String roomId,
    DateTime date,
  ) => _infrastructureApi.getRoomTimeline(roomId, date);
  static Future<Map<String, dynamic>> getCenterTimeline(
    DateTime from,
    int days,
  ) => _infrastructureApi.getCenterTimeline(from, days);
  static Future<Room> createRoom(Room room) =>
      _infrastructureApi.createRoom(room);
  static Future<Room> updateRoom(String id, Room room) =>
      _infrastructureApi.updateRoom(id, room);
  static Future<List<RoomZone>> getRoomZones(
    String roomId, {
    bool includeArchived = false,
  }) =>
      _infrastructureApi.getRoomZones(roomId, includeArchived: includeArchived);
  static Future<RoomZone> createRoomZone(String roomId, RoomZone zone) =>
      _infrastructureApi.createRoomZone(roomId, zone);
  static Future<RoomZone> updateRoomZone(
    String roomId,
    String zoneId,
    RoomZone zone,
  ) => _infrastructureApi.updateRoomZone(roomId, zoneId, zone);
  static Future<void> archiveRoomZone(String roomId, String zoneId) =>
      _infrastructureApi.archiveRoomZone(roomId, zoneId);

  static Future<List<RoomZoneInventory>> getRoomZoneInventory(
    String roomId,
    String zoneId,
  ) => _infrastructureApi.getRoomZoneInventory(roomId, zoneId);

  static Future<RoomZoneInventory> saveRoomZoneInventory(
    String roomId,
    String zoneId, {
    required String equipmentTypeId,
    required int quantity,
    String? notes,
  }) => _infrastructureApi.saveRoomZoneInventory(
    roomId,
    zoneId,
    equipmentTypeId: equipmentTypeId,
    quantity: quantity,
    notes: notes,
  );

  static Future<void> deleteRoomZoneInventory(
    String roomId,
    String zoneId,
    String inventoryId,
  ) => _infrastructureApi.deleteRoomZoneInventory(roomId, zoneId, inventoryId);

  static Future<List<RoomZoneInventoryCheck>> getRoomZoneInventoryChecks(
    String roomId,
    String zoneId,
  ) => _infrastructureApi.getRoomZoneInventoryChecks(roomId, zoneId);

  static Future<RoomZoneInventoryCheck> checkRoomZoneInventory(
    String roomId,
    String zoneId, {
    required List<RoomZoneInventoryCheckItem> items,
    String? notes,
  }) => _infrastructureApi.checkRoomZoneInventory(
    roomId,
    zoneId,
    items: items,
    notes: notes,
  );

  static Future<List<RoomZoneInventory>> getRoomInventory(String roomId) =>
      _infrastructureApi.getRoomInventory(roomId);

  static Future<RoomZoneInventory> saveRoomInventory(
    String roomId, {
    required String equipmentTypeId,
    required int quantity,
    String? notes,
  }) => _infrastructureApi.saveRoomInventory(
    roomId,
    equipmentTypeId: equipmentTypeId,
    quantity: quantity,
    notes: notes,
  );

  static Future<void> deleteRoomInventory(String roomId, String inventoryId) =>
      _infrastructureApi.deleteRoomInventory(roomId, inventoryId);

  static Future<List<RoomZoneInventoryCheck>> getRoomInventoryChecks(
    String roomId,
  ) => _infrastructureApi.getRoomInventoryChecks(roomId);

  static Future<RoomZoneInventoryCheck> checkRoomInventory(
    String roomId, {
    required List<RoomZoneInventoryCheckItem> items,
    String? notes,
  }) =>
      _infrastructureApi.checkRoomInventory(roomId, items: items, notes: notes);

  // --- Уведомления ---

  static Future<List<AppNotification>> getNotifications({
    bool unreadOnly = false,
    int limit = 50,
  }) => _notificationsApi.getAll(unreadOnly: unreadOnly, limit: limit);

  static Future<int> getUnreadNotificationsCount() =>
      _notificationsApi.unreadCount();

  static Future<void> markNotificationRead(String id) =>
      _notificationsApi.markRead(id);

  static Future<int> markAllNotificationsRead() =>
      _notificationsApi.markAllRead();

  static Future<int> markChatNotificationsRead(String chatId) =>
      _notificationsApi.markChatRead(chatId);
  static Future<void> deleteRoom(String id) =>
      _infrastructureApi.deleteRoom(id);

  static Future<List<Building>> getAllBuildings({bool? isArchived}) =>
      _infrastructureApi.getAllBuildings(isArchived: isArchived);
  static Future<Building> getBuildingById(String id) =>
      _infrastructureApi.getBuildingById(id);
  static Future<Building> createBuilding(Building building) =>
      _infrastructureApi.createBuilding(building);
  static Future<Building> updateBuilding(String id, Building building) =>
      _infrastructureApi.updateBuilding(id, building);
  static Future<void> deleteBuilding(String id) =>
      _infrastructureApi.deleteBuilding(id);

  static Future<List<EquipmentItem>> getAllEquipmentItems({
    String? roomId,
    bool? isArchived,
  }) => _infrastructureApi.getAllEquipmentItems(
    roomId: roomId,
    isArchived: isArchived,
  );
  static Future<EquipmentItem> getEquipmentItemById(String id) =>
      _infrastructureApi.getEquipmentItemById(id);
  static Future<void> archiveEquipmentItem(String id, String reason) =>
      _infrastructureApi.archiveEquipmentItem(id, reason);
  static Future<void> unarchiveEquipmentItem(String id) =>
      _infrastructureApi.unarchiveEquipmentItem(id);

  static Future<EquipmentItem> createEquipmentItem(
    EquipmentItem equipmentItem,
  ) => _infrastructureApi.createEquipmentItem(equipmentItem);
  static Future<EquipmentItem> updateEquipmentItem(
    String id,
    EquipmentItem equipmentItem,
  ) => _infrastructureApi.updateEquipmentItem(id, equipmentItem);

  static Future<List<EquipmentBooking>> getEquipmentBookings({
    String? equipmentItemId,
  }) =>
      _infrastructureApi.getEquipmentBookings(equipmentItemId: equipmentItemId);

  static Future<EquipmentBookingAvailability>
  checkEquipmentBookingAvailability({
    required String equipmentItemId,
    required DateTime startTime,
    required DateTime endTime,
    String? excludeBookingId,
  }) => _infrastructureApi.checkEquipmentBookingAvailability(
    equipmentItemId: equipmentItemId,
    startTime: startTime,
    endTime: endTime,
    excludeBookingId: excludeBookingId,
  );

  static Future<EquipmentBooking> createEquipmentBooking(
    EquipmentBooking booking, {
    bool allowQueue = false,
  }) => _infrastructureApi.createEquipmentBooking(
    booking,
    allowQueue: allowQueue,
  );

  static Future<EquipmentBooking> updateEquipmentBooking(
    EquipmentBooking booking, {
    bool allowQueue = false,
  }) => _infrastructureApi.updateEquipmentBooking(
    booking,
    allowQueue: allowQueue,
  );

  static Future<EquipmentBooking> cancelEquipmentBooking(String id) =>
      _infrastructureApi.cancelEquipmentBooking(id);

  static Future<EquipmentBooking> completeEquipmentBooking(String id) =>
      _infrastructureApi.completeEquipmentBooking(id);

  static Future<List<EquipmentType>> getAllEquipmentTypes({
    EquipmentCategory? category,
    bool? isArchived,
  }) => _infrastructureApi.getAllEquipmentTypes(
    category: category,
    isArchived: isArchived,
  );
  static Future<EquipmentType> getEquipmentTypeById(String id) =>
      _infrastructureApi.getEquipmentTypeById(id);
  static Future<EquipmentType> createEquipmentType(
    EquipmentType equipmentType,
  ) => _infrastructureApi.createEquipmentType(equipmentType);
  static Future<EquipmentType> updateEquipmentType(
    String id,
    EquipmentType equipmentType,
  ) => _infrastructureApi.updateEquipmentType(id, equipmentType);
  static Future<void> deleteEquipmentType(String id) =>
      _infrastructureApi.deleteEquipmentType(id);
  static Future<void> archiveEquipmentType(String id, String reason) =>
      _infrastructureApi.archiveEquipmentType(id, reason);
  static Future<void> unarchiveEquipmentType(String id) =>
      _infrastructureApi.unarchiveEquipmentType(id);

  static Future<String> uploadRoomPhoto({
    required String roomId,
    required List<int> photoBytes,
    required String fileName,
  }) => _infrastructureApi.uploadRoomPhoto(
    roomId: roomId,
    photoBytes: photoBytes,
    fileName: fileName,
  );

  // ADDED METHOD
  static Future<void> removeRoomPhoto({
    required String roomId,
    required String photoUrl,
  }) => _infrastructureApi.removeRoomPhoto(roomId: roomId, photoUrl: photoUrl);

  static Future<String> uploadEquipmentPhoto({
    required String equipmentId,
    required List<int> photoBytes,
    required String fileName,
  }) => _infrastructureApi.uploadEquipmentPhoto(
    equipmentId: equipmentId,
    photoBytes: photoBytes,
    fileName: fileName,
  );

  static Future<void> removeEquipmentPhoto({
    required String equipmentId,
    required String photoUrl,
  }) => _infrastructureApi.removeEquipmentPhoto(
    equipmentId: equipmentId,
    photoUrl: photoUrl,
  );

  // --- Room Schedule Methods ---
  static Future<List<RoomSchedule>> getRoomSchedules(String roomId) =>
      _roomScheduleApi.getRoomSchedules(roomId);
  static Future<void> updateRoomSchedules(
    String roomId,
    List<RoomSchedule> schedules,
  ) => _roomScheduleApi.updateRoomSchedules(roomId, schedules);

  // --- Maintenance History Methods ---
  static Future<List<EquipmentMaintenanceHistory>> getAllMaintenanceHistory() =>
      _maintenanceApi.getAllMaintenanceHistory();
  static Future<List<EquipmentMaintenanceHistory>> getMaintenanceHistory(
    String itemId, {
    bool includeArchived = false,
  }) => _maintenanceApi.getMaintenanceHistory(
    itemId,
    includeArchived: includeArchived,
  );
  static Future<EquipmentMaintenanceHistory> createMaintenanceHistory(
    EquipmentMaintenanceHistory history,
  ) => _maintenanceApi.createMaintenanceHistory(history);
  static Future<EquipmentMaintenanceHistory> updateMaintenanceHistory(
    String historyId,
    EquipmentMaintenanceHistory history,
  ) => _maintenanceApi.updateMaintenanceHistory(historyId, history);
  static Future<void> archiveMaintenanceHistory(
    String historyId,
    String reason,
  ) => _maintenanceApi.archiveMaintenanceHistory(historyId, reason);

  static Future<void> unarchiveMaintenanceHistory(String historyId) =>
      _maintenanceApi.unarchiveMaintenanceHistory(historyId);

  static Future<EquipmentMaintenanceHistory> getMaintenanceHistoryById(
    String id,
  ) => _maintenanceApi.getMaintenanceHistoryById(id);

  static Future<List<MaintenanceStatusHistoryRecord>> getStatusHistory(
    String maintenanceId,
  ) => _maintenanceApi.getStatusHistory(maintenanceId);

  static Future<String> uploadMaintenancePhoto({
    required String maintenanceId,
    required List<int> photoBytes,
    required String fileName,
    String? comment,
    required String timing,
  }) => _maintenanceApi.uploadMaintenancePhoto(
    maintenanceId: maintenanceId,
    photoBytes: photoBytes,
    fileName: fileName,
    comment: comment,
    timing: timing,
  );

  static Future<AvailableExecutorsResponse> getAvailableExecutors() =>
      _maintenanceApi.getAvailableExecutors();

  // --- Repair Time Standard Methods ---
  static Future<List<RepairTimeStandard>> getRepairTimeStandards({
    bool includeArchived = false,
  }) =>
      _maintenanceApi.getRepairTimeStandards(includeArchived: includeArchived);
  static Future<RepairTimeStandard> createRepairTimeStandard(
    RepairTimeStandard standard,
  ) => _maintenanceApi.createRepairTimeStandard(standard);
  static Future<RepairTimeStandard> updateRepairTimeStandard(
    String standardId,
    RepairTimeStandard standard,
  ) => _maintenanceApi.updateRepairTimeStandard(standardId, standard);
  static Future<void> archiveRepairTimeStandard(
    String standardId,
    String reason,
  ) => _maintenanceApi.archiveRepairTimeStandard(standardId, reason);
  static Future<void> unarchiveRepairTimeStandard(String standardId) =>
      _maintenanceApi.unarchiveRepairTimeStandard(standardId);

  // --- Group Methods ---
  static Future<List<TrainingGroup>> getAllTrainingGroups({
    String? searchQuery,
    String? groupTypeId,
    bool? isActive,
    bool? isArchived,
    String? trainerId,
    String? instructorId,
    String? managerId,
  }) => _groupsApi.getAllTrainingGroups(
    searchQuery: searchQuery,
    groupTypeId: groupTypeId,
    isActive: isActive,
    isArchived: isArchived,
    trainerId: trainerId,
    instructorId: instructorId,
    managerId: managerId,
  );
  static Future<TrainingGroup> getTrainingGroupById(String id) =>
      _groupsApi.getTrainingGroupById(id);
  static Future<TrainingGroup> createTrainingGroup(TrainingGroup group) =>
      _groupsApi.createTrainingGroup(group);
  static Future<TrainingGroup> updateTrainingGroup(TrainingGroup group) =>
      _groupsApi.updateTrainingGroup(group);
  static Future<void> deleteTrainingGroup(String id) =>
      _groupsApi.deleteTrainingGroup(id);

  static Future<List<AnalyticGroup>> getAllAnalyticGroups({
    bool? isActive,
    bool? isArchived,
  }) => _groupsApi.getAllAnalyticGroups(
    isActive: isActive,
    isArchived: isArchived,
  );
  static Future<AnalyticGroup> getAnalyticGroupById(String id) =>
      _groupsApi.getAnalyticGroupById(id);
  static Future<AnalyticGroup> createAnalyticGroup(AnalyticGroup group) =>
      _groupsApi.createAnalyticGroup(group);
  static Future<AnalyticGroup> updateAnalyticGroup(AnalyticGroup group) =>
      _groupsApi.updateAnalyticGroup(group);
  static Future<void> deleteAnalyticGroup(String id) =>
      _groupsApi.deleteAnalyticGroup(id);

  static Future<List<AnalyticGroupMailing>> getAnalyticGroupMailings(
    String groupId,
  ) => _groupsApi.getAnalyticGroupMailings(groupId);

  static Future<AnalyticGroupMailing> sendAnalyticGroupMailing(
    String groupId, {
    required String title,
    required String body,
  }) => _groupsApi.sendAnalyticGroupMailing(groupId, title: title, body: body);

  static Future<List<PartnerCompany>> getPartnerCompanies({bool? isArchived}) =>
      _groupsApi.getPartnerCompanies(isArchived: isArchived);

  static Future<PartnerCompany> createPartnerCompany(PartnerCompany company) =>
      _groupsApi.createPartnerCompany(company);

  static Future<PartnerCompany> updatePartnerCompany(PartnerCompany company) =>
      _groupsApi.updatePartnerCompany(company);

  static Future<void> archivePartnerCompany(String id) =>
      _groupsApi.archivePartnerCompany(id);

  static Future<List<CorporateSlotBooking>> getCorporateBookings(
    String partnerCompanyId,
  ) => _groupsApi.getCorporateBookings(partnerCompanyId);

  static Future<CorporateSlotBooking> createCorporateBooking(
    CorporateSlotBooking booking,
  ) => _groupsApi.createCorporateBooking(booking);

  static Future<CorporateSlotBooking> updateCorporateBooking(
    CorporateSlotBooking booking,
  ) => _groupsApi.updateCorporateBooking(booking);

  static Future<CorporateSlotBooking> cancelCorporateBooking(String id) =>
      _groupsApi.cancelCorporateBooking(id);

  static Future<List<GroupSchedule>> getGroupSchedules(String groupId) =>
      _groupsApi.getGroupSchedules(groupId);
  static Future<GroupSchedule> createGroupSchedule(
    String groupId,
    GroupSchedule slot,
  ) => _groupsApi.createGroupSchedule(groupId, slot);
  static Future<GroupSchedule> updateGroupSchedule(GroupSchedule slot) =>
      _groupsApi.updateGroupSchedule(slot);
  static Future<void> deleteGroupSchedule(String id) =>
      _groupsApi.deleteGroupSchedule(id);
  static Future<Map<String, dynamic>> getGroupScheduleRule(String groupId) =>
      _groupsApi.getGroupScheduleRule(groupId);
  static Future<Map<String, dynamic>> saveGroupScheduleRule(
    String groupId,
    GroupScheduleRule rule,
  ) => _groupsApi.saveGroupScheduleRule(groupId, rule);
  static Future<Map<String, dynamic>> generateGroupLessons(
    String groupId, {
    DateTime? from,
    DateTime? to,
    List<DateTime>? dates,
    Map<DateTime, DateTime>? moves,
  }) => _groupsApi.generateGroupLessons(
    groupId,
    from: from,
    to: to,
    dates: dates,
    moves: moves,
  );

  static Future<AutoScheduleResult> buildAutoSchedule({
    required String startDate,
    required String endDate,
    required int sessionsPerWeek,
    required int durationMinutes,
    required bool onlyUnscheduled,
    required bool publish,
    List<String>? clientIds,
  }) => _trainingSlotApi.buildAutoSchedule(
    startDate: startDate,
    endDate: endDate,
    sessionsPerWeek: sessionsPerWeek,
    durationMinutes: durationMinutes,
    onlyUnscheduled: onlyUnscheduled,
    publish: publish,
    clientIds: clientIds,
  );

  static Future<List<String>> getTrainingGroupMembers(String groupId) =>
      _groupsApi.getTrainingGroupMembers(groupId);
  static Future<void> addTrainingGroupMember(String groupId, String userId) =>
      _groupsApi.addTrainingGroupMember(groupId, userId);
  static Future<void> removeTrainingGroupMember(
    String groupId,
    String userId,
  ) => _groupsApi.removeTrainingGroupMember(groupId, userId);

  static Future<List<TrainingGroupReplacementEmployee>> getReplacementsForGroup(
    String groupId,
  ) => _groupsApi.getReplacementsForGroup(groupId);

  static Future<List<TrainingGroupUserRemove>> getRemovalsForGroup(
    String groupId,
  ) => _groupsApi.getRemovalsForGroup(groupId);

  static Future<List<GroupAnnouncement>> getGroupAnnouncements(
    String groupId, {
    bool includeArchived = false,
  }) => _groupsApi.getGroupAnnouncements(
    groupId,
    includeArchived: includeArchived,
  );

  static Future<GroupAnnouncement> createGroupAnnouncement(
    String groupId, {
    required String body,
    String? title,
    bool isPinned = false,
  }) => _groupsApi.createGroupAnnouncement(
    groupId,
    body: body,
    title: title,
    isPinned: isPinned,
  );

  static Future<GroupAnnouncement> hideGroupAnnouncement(
    String groupId,
    String announcementId,
  ) => _groupsApi.hideGroupAnnouncement(groupId, announcementId);

  static Future<String> uploadGroupPhoto({
    required String groupId,
    required List<int> photoBytes,
    required String fileName,
  }) => _groupsApi.uploadGroupPhoto(
    groupId: groupId,
    photoBytes: photoBytes,
    fileName: fileName,
  );

  static Future<void> removeGroupPhoto({
    required String groupId,
    required String photoUrl,
  }) => _groupsApi.removeGroupPhoto(groupId: groupId, photoUrl: photoUrl);

  static Future<void> markGroupAnnouncementsRead(String groupId) =>
      _groupsApi.markGroupAnnouncementsRead(groupId);

  static Future<List<TrainingGroup>> getClientGroups({String? clientId}) =>
      _groupsApi.getClientGroups(clientId: clientId);

  static Future<List<GroupAnnouncement>> getClientGroupAnnouncements(
    String groupId, {
    String? clientId,
  }) => _groupsApi.getClientGroupAnnouncements(groupId, clientId: clientId);

  static Future<Map<String, dynamic>> getClientGroupSchedule(
    String groupId, {
    String? clientId,
  }) => _groupsApi.getClientGroupSchedule(groupId, clientId: clientId);

  static Future<void> markClientGroupAnnouncementsRead(String groupId) =>
      _groupsApi.markClientGroupAnnouncementsRead(groupId);

  static Future<List<Map<String, dynamic>>> getClientTrainerSlots({
    String? trainerId,
  }) => _groupsApi.getClientTrainerSlots(trainerId: trainerId);

  static Future<List<Map<String, dynamic>>> getClientTrainers() =>
      _groupsApi.getClientTrainers();

  static Future<Map<String, dynamic>> bookClientTrainerSlot(String slotId) =>
      _groupsApi.bookClientTrainerSlot(slotId);

  static Future<Map<String, dynamic>> cancelClientTrainerSlot(String slotId) =>
      _groupsApi.cancelClientTrainerSlot(slotId);

  static Future<void> replaceStaff({
    required String groupId,
    required String oldStaffId,
    required String newStaffId,
    required String role,
    required String reason,
  }) => _groupsApi.replaceStaff(
    groupId: groupId,
    oldStaffId: oldStaffId,
    newStaffId: newStaffId,
    role: role,
    reason: reason,
  );

  static Future<void> removeStaff({
    required String groupId,
    required String staffId,
    required String role,
    required String reason,
  }) => _groupsApi.removeStaff(
    groupId: groupId,
    staffId: staffId,
    role: role,
    reason: reason,
  );

  static Future<List<TrainingGroupType>> getAllTrainingGroupTypes() =>
      _groupsApi.getAllTrainingGroupTypes();

  // --- Group Movement Methods ---
  static Future<void> moveClient({
    required String clientId,
    String? fromGroupId,
    String? toGroupId,
    required String reason,
  }) => _groupsApi.moveClient(
    clientId: clientId,
    fromGroupId: fromGroupId,
    toGroupId: toGroupId,
    reason: reason,
  );

  static Future<List<GroupMovement>> getGroupMovements(String groupId) =>
      _groupsApi.getGroupMovements(groupId);

  static Future<List<GroupMovement>> getUserMovements(String userId) =>
      _groupsApi.getUserMovements(userId);

  // --- Chat Methods ---
  static Future<List<Chat>> getChats({String? userId}) =>
      _chatApi.getChats(userId: userId);
  static Future<ChatStats> getChatStats() => _chatApi.getStats();
  static Future<List<Message>> getMessages(
    String chatId, {
    int limit = 50,
    int offset = 0,
  }) => _chatApi.getMessages(chatId, limit: limit, offset: offset);
  static Future<String> createOrGetPrivateChat(String peerId) =>
      _chatApi.createOrGetPrivateChat(peerId);
  static Future<Chat> createGroupChat(String name, List<String> memberIds) =>
      _chatApi.createGroupChat(name, memberIds);
  static Future<Message> uploadChatAttachment({
    required String chatId,
    required List<int> fileBytes,
    required String fileName,
  }) => _chatApi.uploadChatAttachment(
    chatId: chatId,
    fileBytes: fileBytes,
    fileName: fileName,
  );

  // --- Manager Methods ---
  static Future<List<User>> getAssignedClients(String managerId) =>
      _managerApi.getAssignedClients(managerId);
  static Future<List<User>> getAssignedInstructors(String managerId) =>
      _managerApi.getAssignedInstructors(managerId);
  static Future<List<User>> getAssignedTrainers(String managerId) =>
      _managerApi.getAssignedTrainers(managerId);

  static Future<List<String>> getAssignedClientIds(String managerId) =>
      _managerApi.getAssignedClientIds(managerId);
  static Future<List<String>> getAssignedInstructorIds(String managerId) =>
      _managerApi.getAssignedInstructorIds(managerId);
  static Future<List<String>> getAssignedTrainerIds(String managerId) =>
      _managerApi.getAssignedTrainerIds(managerId);

  static Future<void> assignClientsToManager(
    String managerId,
    List<String> clientIds,
  ) => _managerApi.assignClientsToManager(managerId, clientIds);
  static Future<void> assignInstructorsToManager(
    String managerId,
    List<String> instructorIds,
  ) => _managerApi.assignInstructorsToManager(managerId, instructorIds);
  static Future<void> assignTrainersToManager(
    String managerId,
    List<String> trainerIds,
  ) => _managerApi.assignTrainersToManager(managerId, trainerIds);

  // --- Instructor Methods ---
  static Future<List<User>> getAssignedClientsForInstructor(
    String instructorId,
  ) => _instructorApi.getAssignedClientsForInstructor(instructorId);
  static Future<List<User>> getAssignedTrainersForInstructor(
    String instructorId,
  ) => _instructorApi.getAssignedTrainersForInstructor(instructorId);
  static Future<User> getAssignedManagerForInstructor(String instructorId) =>
      _instructorApi.getAssignedManagerForInstructor(instructorId);

  // --- Client Methods ---
  static Future<Map<String, dynamic>> getClientDashboardData(String userId) =>
      _clientApi.getClientDashboardData(userId);
  static Future<User?> getInstructorForClient() =>
      _clientApi.getInstructorForClient();
  static Future<User?> getManagerForClient() =>
      _clientApi.getManagerForClient();
  static Future<User?> getTrainerForClient() =>
      _clientApi.getTrainerForClient();

  static Future<List<AnthropometryMeasurement>> getAnthropometryMeasurements({
    bool? includeArchived,
  }) =>
      _clientApi.getAnthropometryMeasurements(includeArchived: includeArchived);
  static Future<AnthropometryMeasurement> saveAnthropometryMeasurement(
    AnthropometryMeasurement measurement,
  ) => _clientApi.saveAnthropometryMeasurement(measurement);
  static Future<AnthropometryFixed?> getFixedAnthropometry() =>
      _clientApi.getFixedAnthropometry();
  static Future<AnthropometryFixed> saveFixedAnthropometry(
    AnthropometryFixed fixedData,
  ) => _clientApi.saveFixedAnthropometry(fixedData);

  static Future<Map<String, dynamic>> getSomatotypeProfile() =>
      _clientApi.getSomatotypeProfile();
  static Future<WhtrProfiles> getWhtrProfiles() => _clientApi.getWhtrProfiles();

  static Future<WhtrProfile> getWhtrForMeasurement(
    String measurementId, {
    String? clientId,
  }) async {
    if (clientId != null) {
      return _adminApi.getWhtrForMeasurement(clientId, measurementId);
    }
    return _clientApi.getWhtrForMeasurement(measurementId);
  }

  static Future<Map<String, dynamic>> uploadAnthropometryPhoto({
    required List<int> photoBytes,
    required String fileName,
  }) => _clientApi.uploadAnthropometryPhoto(
    photoBytes: photoBytes,
    fileName: fileName,
  );

  static Future<User> updateClientProfile(Map<String, dynamic> profileData) =>
      _clientApi.updateClientProfile(profileData);
  static Future<List<dynamic>> getCalorieTrackingData({String? clientId}) =>
      _clientApi.getCalorieTrackingData(clientId: clientId);
  static Future<void> addCalorieTrackingEntry({
    required DateTime date,
    required String training,
    required int consumed,
    required int burned,
    String? lessonId,
    String? clientId,
  }) => _clientApi.addCalorieTrackingEntry(
    date: date,
    training: training,
    consumed: consumed,
    burned: burned,
    lessonId: lessonId,
    clientId: clientId,
  );
  static Future<void> updateCalorieTrackingEntry({
    required String id,
    required DateTime date,
    required String training,
    required int consumed,
    required int burned,
    String? lessonId,
  }) => _clientApi.updateCalorieTrackingEntry(
    id: id,
    date: date,
    training: training,
    consumed: consumed,
    burned: burned,
    lessonId: lessonId,
  );
  static Future<void> deleteCalorieTrackingEntry({
    required String id,
    required String reason,
  }) => _clientApi.deleteCalorieTrackingEntry(id: id, reason: reason);
  static Future<Map<String, dynamic>> getClientPreferences({
    String? clientId,
  }) => _clientApi.getClientPreferences(clientId: clientId);
  static Future<Map<String, dynamic>> saveClientPreferences(
    String clientId,
    Map<String, dynamic> preferences,
  ) => _clientApi.saveClientPreferences(clientId, preferences);
  static Future<Map<String, dynamic>> getProgressData() =>
      _clientApi.getProgressData();

  static Future<List<VisualizationDataPoint>> getVisualizationData(
    List<String> measurementIds,
  ) => _clientApi.getVisualizationData(measurementIds);

  // --- Catalog and Schedule Methods ---
  static Future<List<dynamic>> getTrainingPlans() =>
      _catalogsApi.getTrainingPlans();
  static Future<List<GoalTraining>> getTrainingGoals() =>
      _catalogsApi.getTrainingGoals();
  static Future<List<LevelTraining>> getTrainingLevels() =>
      _catalogsApi.getTrainingLevels();
  static Future<List<ScheduleItem>> getSchedule({
    DateTime? from,
    DateTime? to,
    String? userId,
    String? managerId,
  }) => _scheduleApi.getSchedule(
    from: from,
    to: to,
    userId: userId,
    managerId: managerId,
  );
  static Future<TimesheetData> getTimesheet({
    required String from,
    required String to,
    required String grid,
    String group = 'all',
    String? employeeId,
    bool includeArchived = false,
  }) => _timesheetsApi.getTimesheet(
    from: from,
    to: to,
    grid: grid,
    group: group,
    employeeId: employeeId,
    includeArchived: includeArchived,
  );

  static Future<TrainerLoadReport> getTrainerLoadReport({
    required String month,
    String? trainerId,
  }) => _reportsApi.getTrainerLoad(month: month, trainerId: trainerId);

  static Future<TrainerLoadReport> rebuildTrainerLoadReport({
    required String month,
  }) => _reportsApi.rebuildTrainerLoad(month: month);

  static Future<ClientDynamicsReport> getClientDynamicsReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.getClientDynamics(startDate: startDate, endDate: endDate);

  static Future<ClientDynamicsReport> rebuildClientDynamicsReport({
    required String startDate,
    required String endDate,
  }) =>
      _reportsApi.rebuildClientDynamics(startDate: startDate, endDate: endDate);

  static Future<ClientProgressReport> getClientProgressReport({
    required String startDate,
    required String endDate,
    String? clientId,
    String? trainerId,
  }) => _reportsApi.getClientProgress(
    startDate: startDate,
    endDate: endDate,
    clientId: clientId,
    trainerId: trainerId,
  );

  static Future<ClientProgressReport> rebuildClientProgressReport({
    required String startDate,
    required String endDate,
    String? clientId,
    String? trainerId,
  }) => _reportsApi.rebuildClientProgress(
    startDate: startDate,
    endDate: endDate,
    clientId: clientId,
    trainerId: trainerId,
  );

  static Future<LessonStatsReport> getLessonStatsReport({
    required String startDate,
    required String endDate,
    int? format,
    String? roomId,
  }) => _reportsApi.getLessonStats(
    startDate: startDate,
    endDate: endDate,
    format: format,
    roomId: roomId,
  );

  static Future<LessonStatsReport> rebuildLessonStatsReport({
    required String startDate,
    required String endDate,
    int? format,
    String? roomId,
  }) => _reportsApi.rebuildLessonStats(
    startDate: startDate,
    endDate: endDate,
    format: format,
    roomId: roomId,
  );

  static Future<RevenueReport> getRevenueReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.getRevenue(startDate: startDate, endDate: endDate);

  static Future<RevenueReport> rebuildRevenueReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.rebuildRevenue(startDate: startDate, endDate: endDate);

  static Future<RoomLoadReport> getRoomLoadReport({
    required String startDate,
    required String endDate,
    String? roomId,
  }) => _reportsApi.getRoomLoad(
    startDate: startDate,
    endDate: endDate,
    roomId: roomId,
  );

  static Future<RoomLoadReport> rebuildRoomLoadReport({
    required String startDate,
    required String endDate,
    String? roomId,
  }) => _reportsApi.rebuildRoomLoad(
    startDate: startDate,
    endDate: endDate,
    roomId: roomId,
  );

  static Future<PayrollReport> getPayrollReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.getPayroll(startDate: startDate, endDate: endDate);

  static Future<PayrollReport> rebuildPayrollReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.rebuildPayroll(startDate: startDate, endDate: endDate);

  static Future<EquipmentUsageReport> getEquipmentUsageReport({
    required String startDate,
    required String endDate,
    String? typeId,
  }) => _reportsApi.getEquipmentUsage(
    startDate: startDate,
    endDate: endDate,
    typeId: typeId,
  );

  static Future<EquipmentUsageReport> rebuildEquipmentUsageReport({
    required String startDate,
    required String endDate,
    String? typeId,
  }) => _reportsApi.rebuildEquipmentUsage(
    startDate: startDate,
    endDate: endDate,
    typeId: typeId,
  );

  static Future<MaintenanceReport> getMaintenanceReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.getMaintenance(startDate: startDate, endDate: endDate);

  static Future<MaintenanceReport> rebuildMaintenanceReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.rebuildMaintenance(startDate: startDate, endDate: endDate);

  static Future<ClubCardSalesReport> getClubCardSalesReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.getClubCardSales(startDate: startDate, endDate: endDate);

  static Future<ClubCardSalesReport> rebuildClubCardSalesReport({
    required String startDate,
    required String endDate,
  }) =>
      _reportsApi.rebuildClubCardSales(startDate: startDate, endDate: endDate);

  static Future<ServiceSalesReport> getServiceSalesReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.getServiceSales(startDate: startDate, endDate: endDate);

  static Future<ServiceSalesReport> rebuildServiceSalesReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.rebuildServiceSales(startDate: startDate, endDate: endDate);

  static Future<GroupActivityReport> getGroupActivityReport({
    required String startDate,
    required String endDate,
  }) => _reportsApi.getGroupActivity(startDate: startDate, endDate: endDate);

  static Future<GroupActivityReport> rebuildGroupActivityReport({
    required String startDate,
    required String endDate,
  }) =>
      _reportsApi.rebuildGroupActivity(startDate: startDate, endDate: endDate);

  static Future<List<dynamic>> getWorkSchedules() =>
      _scheduleApi.getWorkSchedules();
  static Future<void> updateWorkSchedule(Map<String, dynamic> schedule) =>
      _scheduleApi.updateWorkSchedule(schedule);
  static Future<Map<String, dynamic>> getWorkScheduleConflicts(
    String id, {
    required String startTime,
    required String endTime,
    required bool isDayOff,
  }) => _scheduleApi.getWorkScheduleConflicts(
    id,
    startTime: startTime,
    endTime: endTime,
    isDayOff: isDayOff,
  );

  static Future<List<dynamic>> getTrainingSlots({
    bool includeArchived = false,
  }) => _trainingSlotApi.list(includeArchived: includeArchived);

  static Future<List<dynamic>> getTrainingSlotRooms() =>
      _trainingSlotApi.rooms();

  static Future<List<dynamic>> getTrainingSlotEquipmentTypes() =>
      _trainingSlotApi.equipmentTypes();

  static Future<Map<String, dynamic>> getTrainingSlot(String id) =>
      _trainingSlotApi.getSlot(id);

  static Future<Map<String, dynamic>> createTrainingSlot(
    Map<String, dynamic> body,
  ) => _trainingSlotApi.create(body);

  static Future<Map<String, dynamic>> updateTrainingSlot(
    String id,
    Map<String, dynamic> body,
  ) => _trainingSlotApi.update(id, body);

  static Future<Map<String, dynamic>> archiveTrainingSlot(
    String id, {
    String? reason,
  }) => _trainingSlotApi.archive(id, reason: reason);

  static Future<Map<String, dynamic>> restoreTrainingSlot(String id) =>
      _trainingSlotApi.restore(id);

  static Future<Map<String, dynamic>> publishTrainingSlot(String id) =>
      _trainingSlotApi.publish(id);

  static Future<Map<String, dynamic>> unpublishTrainingSlot(String id) =>
      _trainingSlotApi.unpublish(id);

  static Future<int> cancelAllTrainingSlotLessons(
    String slotId, {
    required String comment,
  }) => _trainingSlotApi.cancelAllLessons(slotId, comment: comment);

  static Future<Map<String, dynamic>> applyTrainingSlotSchedule(
    String slotId,
  ) => _trainingSlotApi.applySchedule(slotId);

  static Future<List<dynamic>> getLessonReschedules({
    DateTime? from,
    DateTime? to,
  }) => _trainingSlotApi.reschedules(from: from, to: to);

  static Future<List<dynamic>> getTrainingSlotLessons(String slotId) =>
      _trainingSlotApi.lessons(slotId);

  static Future<List<dynamic>> getCenterClosures() => _centerClosureApi.list();

  static Future<List<dynamic>> previewCenterClosure({
    required String startAt,
    String? endsAt,
  }) => _centerClosureApi.preview(startAt: startAt, endsAt: endsAt);

  static Future<Map<String, dynamic>> createCenterClosure(
    Map<String, dynamic> body,
  ) => _centerClosureApi.create(body);

  static Future<Map<String, dynamic>> cancelCenterClosure(
    String id, {
    required String reason,
  }) => _centerClosureApi.cancel(id, reason: reason);

  static Future<List<dynamic>> previewCenterClosureRestore(String id) =>
      _centerClosureApi.restorePreview(id);

  static Future<Map<String, dynamic>> restoreCenterClosureLessons(
    String id, {
    List<String>? lessonIds,
    String? comment,
  }) => _centerClosureApi.restore(id, lessonIds: lessonIds, comment: comment);

  static Future<List<dynamic>> getRoomClosures() => _roomClosureApi.list();

  static Future<List<dynamic>> previewRoomClosure({
    required String roomId,
    required String startAt,
    String? endsAt,
  }) =>
      _roomClosureApi.preview(roomId: roomId, startAt: startAt, endsAt: endsAt);

  static Future<Map<String, dynamic>> createRoomClosure(
    Map<String, dynamic> body,
  ) => _roomClosureApi.create(body);

  static Future<Map<String, dynamic>> cancelRoomClosure(
    String id, {
    required String reason,
  }) => _roomClosureApi.cancel(id, reason: reason);

  static Future<List<dynamic>> previewRoomClosureRestore(String id) =>
      _roomClosureApi.restorePreview(id);

  static Future<Map<String, dynamic>> restoreRoomClosureLessons(
    String id, {
    List<String>? lessonIds,
    String? comment,
  }) => _roomClosureApi.restore(id, lessonIds: lessonIds, comment: comment);

  static Future<Map<String, dynamic>> getTrainingLesson(String id) =>
      _trainingSlotApi.getLesson(id);

  static Future<Map<String, dynamic>> cancelTrainingLesson(
    String id, {
    required String reasonCode,
    String? comment,
  }) => _trainingSlotApi.cancelLesson(
    id,
    reasonCode: reasonCode,
    comment: comment,
  );

  static Future<Map<String, dynamic>> markTrainingAttendance(
    String id,
    Map<String, int> attendance,
  ) => _trainingSlotApi.markAttendance(id, attendance);

  static Future<Map<String, dynamic>> completeTrainingLesson(
    String id, {
    required Map<String, int> attendance,
    String? note,
  }) => _trainingSlotApi.completeLesson(id, attendance: attendance, note: note);

  static Future<Map<String, dynamic>> rescheduleTrainingLesson(
    String id, {
    required String startAt,
    int? durationMinutes,
    String? roomId,
    String reasonCode = 'admin',
    String? comment,
  }) => _trainingSlotApi.rescheduleLesson(
    id,
    startAt: startAt,
    durationMinutes: durationMinutes,
    roomId: roomId,
    reasonCode: reasonCode,
    comment: comment,
  );

  static Future<List<dynamic>> createTrainingLessons(
    String slotId, {
    required List<String> dates,
    List<Map<String, dynamic>> participants = const [],
    int? durationMinutes,
    List<Map<String, dynamic>> schedule = const [],
  }) => _trainingSlotApi.createLessons(
    slotId,
    dates: dates,
    participants: participants,
    durationMinutes: durationMinutes,
    schedule: schedule,
  );

  static Future<Map<String, dynamic>> getRecommendation(
    String clientId, {
    String? measurementId,
  }) => _recommendationApi.getRecommendation(
    clientId,
    measurementId: measurementId,
  );

  static Future<MetabolicProfile> getMetabolicRate(
    String clientId,
    String measurementId,
  ) => _recommendationApi.getMetabolicRate(clientId, measurementId);

  // --- Admin Methods ---
  static Future<List<AnthropometryMeasurement>>
  getAnthropometryMeasurementsForClient(
    String clientId, {
    bool? includeArchived,
  }) => _adminApi.getAnthropometryMeasurementsForClient(
    clientId,
    includeArchived: includeArchived,
  );

  static Future<AnthropometryMeasurement> saveAnthropometryMeasurementForClient(
    String clientId,
    AnthropometryMeasurement measurement,
  ) => _adminApi.saveAnthropometryMeasurementForClient(clientId, measurement);

  static Future<AnthropometryFixed?> getFixedAnthropometryForClient(
    String clientId,
  ) => _adminApi.getFixedAnthropometryForClient(clientId);

  static Future<AnthropometryFixed> saveFixedAnthropometryForClient(
    String clientId,
    AnthropometryFixed fixedData,
  ) => _adminApi.saveFixedAnthropometryForClient(clientId, fixedData);

  static Future<Map<String, dynamic>> getSomatotypeProfileForClient(
    String clientId,
  ) => _adminApi.getSomatotypeProfileForClient(clientId);
  static Future<WhtrProfiles> getWhtrProfilesForClient(String clientId) =>
      _adminApi.getWhtrProfilesForClient(clientId);

  static Future<void> archiveAnthropometryMeasurement(
    String clientId,
    String measurementId,
    String reason,
  ) => _adminApi.archiveAnthropometryMeasurement(
    clientId,
    measurementId,
    reason,
  );

  static Future<void> unarchiveAnthropometryMeasurement(
    String clientId,
    String measurementId,
  ) => _adminApi.unarchiveAnthropometryMeasurement(clientId, measurementId);

  // --- Support Staff Methods ---
  static Future<List<SupportStaff>> getAllSupportStaff({bool? isArchived}) =>
      _supportStaffApi.getAll(includeArchived: isArchived);

  static Future<SupportStaff> getSupportStaffById(String id) =>
      _supportStaffApi.getById(id);

  static Future<SupportStaff> createSupportStaff(SupportStaff staff) =>
      _supportStaffApi.create(staff);

  static Future<SupportStaff> updateSupportStaff(
    String id,
    SupportStaff staff,
  ) => _supportStaffApi.update(id, staff);

  static Future<void> archiveSupportStaff(String id, String reason) =>
      _supportStaffApi.archive(id, reason);

  static Future<void> unarchiveSupportStaff(String id) =>
      _supportStaffApi.unarchive(id);

  static Future<List<Competency>> getCompetencies(String staffId) =>
      _supportStaffApi.getCompetencies(staffId);

  static Future<Competency> addCompetency(
    String staffId,
    Competency competency,
  ) => _supportStaffApi.addCompetency(staffId, competency);

  static Future<void> deleteCompetency(String staffId, String competencyId) =>
      _supportStaffApi.deleteCompetency(staffId, competencyId);
}
