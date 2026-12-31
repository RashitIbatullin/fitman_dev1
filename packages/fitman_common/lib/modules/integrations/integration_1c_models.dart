import 'package:freezed_annotation/freezed_annotation.dart';

part 'integration_1c_models.freezed.dart';
part 'integration_1c_models.g.dart';

/// Направление обмена.
enum Integration1CDirection {
  outgoing,
  incoming;
}

/// Тип сущности в очереди обмена.
enum Integration1CEntityType {
  client,
  employee,
  equipment,
  payment,
  refund,
  subscription,
  @JsonValue('service_rendered')
  serviceRendered,
  @JsonValue('corporate_client')
  corporateClient;

  String get wire => switch (this) {
        Integration1CEntityType.serviceRendered => 'service_rendered',
        Integration1CEntityType.corporateClient => 'corporate_client',
        _ => name,
      };
}

/// Операция обмена.
enum Integration1COperation {
  create,
  update,
  delete,
  cancel,
  refund;
}

/// Статус задачи очереди.
///
/// `failed` — попытка не удалась, но запланирован повтор; `dead_letter` —
/// повторы исчерпаны или ошибка неисправима без ручного вмешательства.
enum Integration1CQueueStatus {
  pending,
  processing,
  sent,
  confirmed,
  failed,
  @JsonValue('dead_letter')
  deadLetter,
  cancelled,
  skipped,
  conflict;

  String get wire => switch (this) {
        Integration1CQueueStatus.deadLetter => 'dead_letter',
        _ => name,
      };
}

/// Тип авторизации исходящих запросов в 1С.
enum Integration1CAuthType {
  @JsonValue('api_key')
  apiKey,
  basic,
  none;

  String get wire => switch (this) {
        Integration1CAuthType.apiKey => 'api_key',
        _ => name,
      };
}

/// Тип сопоставляемой сущности или справочника.
enum Integration1CMappingEntityType {
  client,
  payment,
  refund,
  subscription,
  @JsonValue('service_rendered')
  serviceRendered,
  @JsonValue('corporate_client')
  corporateClient,
  service,
  @JsonValue('club_card_tariff')
  clubCardTariff,
  @JsonValue('payment_method')
  paymentMethod,
  @JsonValue('document_type')
  documentType,
  employee,
  equipment,
  @JsonValue('equipment_type')
  equipmentType,
  room,
  @JsonValue('training_group')
  trainingGroup;

  String get wire => switch (this) {
        Integration1CMappingEntityType.serviceRendered => 'service_rendered',
        Integration1CMappingEntityType.corporateClient => 'corporate_client',
        Integration1CMappingEntityType.clubCardTariff => 'club_card_tariff',
        Integration1CMappingEntityType.paymentMethod => 'payment_method',
        Integration1CMappingEntityType.documentType => 'document_type',
        Integration1CMappingEntityType.equipmentType => 'equipment_type',
        Integration1CMappingEntityType.trainingGroup => 'training_group',
        _ => name,
      };
}

/// Профиль подключения к 1С. Секретов в модели нет по построению.
@freezed
class Integration1CSettings with _$Integration1CSettings {
  const factory Integration1CSettings({
    required String id,
    required String name,
    required String baseUrl,
    required Integration1CAuthType authType,
    String? username,
    String? credentialEnvVar,
    @Default(false) bool hasCredentials,
    @Default(true) bool verifyTls,
    @Default(30) int timeoutSeconds,
    @Default(false) bool isActive,
    @Default(false) bool autoSyncEnabled,
    @Default(5) int syncIntervalMinutes,
    @Default(20) int batchSize,
    @Default(5) int maxAttempts,
    @Default(60) int retryBaseDelaySeconds,
    @Default(3600) int retryMaxDelaySeconds,
    @Default(false) bool dryRun,
    @Default(true) bool syncClients,
    @Default(true) bool syncPayments,
    @Default(true) bool syncSubscriptions,
    @Default(true) bool syncServices,
    @Default(false) bool syncCorporateClients,
    @Default(false) bool syncEmployees,
    @Default(false) bool syncEquipment,
    @Default(false) bool allowClientUpdatesFrom1c,
    @Default(false) bool allowSubscriptionUpdatesFrom1c,
    @Default(false) bool allowEmployeeUpdatesFrom1c,
    @Default(false) bool allowEquipmentUpdatesFrom1c,
    @Default('visit') String servicePayloadMode,
    @Default('ПоступлениеНаличных') String paymentDocumentType,
    @Default('ПоступлениеНаРасчетныйСчет')
    String paymentIncomingDocumentType,
    @Default('РеализацияТоваровУслуг') String subscriptionDocumentType,
    @Default('РеализацияТоваровУслуг') String serviceDocumentType,
    @Default(180) int queueRetentionDays,
    @Default(180) int logRetentionDays,
    @Default(true) bool asyncPollEnabled,
    @Default(30) int pollIntervalSeconds,
    @Default(40) int maxPollAttempts,
    @Default(<String, dynamic>{}) Map<String, dynamic> config,
    DateTime? lastAutoRunAt,
    DateTime? lastAttemptAt,
    DateTime? lastSuccessAt,
    String? lastError,
    DateTime? lastTestAt,
    bool? lastTestOk,
    String? lastTestMessage,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Integration1CSettings;

  factory Integration1CSettings.fromJson(Map<String, dynamic> json) =>
      _$Integration1CSettingsFromJson(json);
}

/// Задача очереди обмена.
@freezed
class Integration1CQueueItem with _$Integration1CQueueItem {
  const factory Integration1CQueueItem({
    required String id,
    required String profileId,
    required Integration1CDirection direction,
    required Integration1CEntityType entityType,
    String? entityId,
    String? externalId,
    required Integration1COperation operation,
    required int entityVersion,
    required String idempotencyKey,
    required Map<String, dynamic> payload,
    required Integration1CQueueStatus status,
    @Default(0) int attemptCount,
    @Default(0) int pollAttemptCount,
    DateTime? nextRetryAt,
    String? lastError,
    int? lastHttpStatus,
    Map<String, dynamic>? response,
    String? correlationId,
    String? externalOperationId,
    @Default('fitman') String origin,
    DateTime? leaseUntil,
    DateTime? processingStartedAt,
    DateTime? sentAt,
    DateTime? confirmedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? archivedAt,
  }) = _Integration1CQueueItem;

  factory Integration1CQueueItem.fromJson(Map<String, dynamic> json) =>
      _$Integration1CQueueItemFromJson(json);
}

/// Запись журнала синхронизации.
@freezed
class Integration1CLogRecord with _$Integration1CLogRecord {
  const factory Integration1CLogRecord({
    required String id,
    String? profileId,
    String? queueId,
    required String level,
    required String event,
    String? entityType,
    String? entityId,
    required String message,
    Map<String, dynamic>? details,
    String? correlationId,
    DateTime? createdAt,
  }) = _Integration1CLogRecord;

  factory Integration1CLogRecord.fromJson(Map<String, dynamic> json) =>
      _$Integration1CLogRecordFromJson(json);
}

/// Сопоставление локальной сущности с объектом 1С.
@freezed
class Integration1CMapping with _$Integration1CMapping {
  const factory Integration1CMapping({
    required String id,
    required String profileId,
    required Integration1CMappingEntityType entityType,
    required String localId,
    String? externalId,
    String? externalCode,
    String? externalTitle,
    String? externalVersion,
    @Default('synced') String syncStatus,
    String? lastSource,
    DateTime? lastSyncedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) = _Integration1CMapping;

  factory Integration1CMapping.fromJson(Map<String, dynamic> json) =>
      _$Integration1CMappingFromJson(json);
}

/// Сводка состояния интеграции для панели мониторинга.
@freezed
class Integration1CStatus with _$Integration1CStatus {
  const factory Integration1CStatus({
    String? activeProfileId,
    String? profileName,
    @Default(false) bool isActive,
    @Default(false) bool autoSyncEnabled,
    @Default(false) bool dryRun,
    bool? connectionOk,
    DateTime? lastConnectionTestAt,
    String? lastConnectionTestMessage,
    DateTime? lastSuccessfulSyncAt,
    DateTime? lastAttemptAt,
    String? lastError,
    @Default(0) int totalCount,
    @Default(0) int pendingCount,
    @Default(0) int processingCount,
    @Default(0) int sentCount,
    @Default(0) int confirmedCount,
    @Default(0) int failedCount,
    @Default(0) int deadLetterCount,
    @Default(0) int cancelledCount,
    @Default(0) int skippedCount,
    @Default(0) int conflictCount,
    @Default(0) int outgoingCount,
    @Default(0) int incomingCount,
    DateTime? oldestPendingAt,
  }) = _Integration1CStatus;

  factory Integration1CStatus.fromJson(Map<String, dynamic> json) =>
      _$Integration1CStatusFromJson(json);
}

/// Результат проверки подключения.
@freezed
class Integration1CTestResult with _$Integration1CTestResult {
  const factory Integration1CTestResult({
    required bool ok,
    int? httpStatus,
    required String message,
    @Default(0) int latencyMs,
    DateTime? testedAt,
  }) = _Integration1CTestResult;

  factory Integration1CTestResult.fromJson(Map<String, dynamic> json) =>
      _$Integration1CTestResultFromJson(json);
}

/// Результат ручного запуска синхронизации.
@freezed
class Integration1CSyncResult with _$Integration1CSyncResult {
  const factory Integration1CSyncResult({
    required String profileId,
    @Default(false) bool dryRun,
    @Default(0) int enqueued,
    @Default(0) int processed,
    @Default(0) int confirmed,
    @Default(0) int failed,
    @Default(0) int skipped,
    @Default(<String>[]) List<String> errors,
  }) = _Integration1CSyncResult;

  factory Integration1CSyncResult.fromJson(Map<String, dynamic> json) =>
      _$Integration1CSyncResultFromJson(json);
}

/// Ответ входящего endpoint 1С.
@freezed
class Integration1CInboundAck with _$Integration1CInboundAck {
  const factory Integration1CInboundAck({
    required String eventId,
    String? queueId,
    @Default(false) bool duplicate,
    @Default('pending') String status,
  }) = _Integration1CInboundAck;

  factory Integration1CInboundAck.fromJson(Map<String, dynamic> json) =>
      _$Integration1CInboundAckFromJson(json);
}
