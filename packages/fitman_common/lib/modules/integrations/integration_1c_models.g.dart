// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'integration_1c_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$Integration1CSettingsImpl _$$Integration1CSettingsImplFromJson(
  Map<String, dynamic> json,
) => _$Integration1CSettingsImpl(
  id: json['id'] as String,
  name: json['name'] as String,
  baseUrl: json['base_url'] as String,
  authType: $enumDecode(_$Integration1CAuthTypeEnumMap, json['auth_type']),
  username: json['username'] as String?,
  credentialEnvVar: json['credential_env_var'] as String?,
  hasCredentials: json['has_credentials'] as bool? ?? false,
  verifyTls: json['verify_tls'] as bool? ?? true,
  timeoutSeconds: (json['timeout_seconds'] as num?)?.toInt() ?? 30,
  isActive: json['is_active'] as bool? ?? false,
  autoSyncEnabled: json['auto_sync_enabled'] as bool? ?? false,
  syncIntervalMinutes: (json['sync_interval_minutes'] as num?)?.toInt() ?? 5,
  batchSize: (json['batch_size'] as num?)?.toInt() ?? 20,
  maxAttempts: (json['max_attempts'] as num?)?.toInt() ?? 5,
  retryBaseDelaySeconds:
      (json['retry_base_delay_seconds'] as num?)?.toInt() ?? 60,
  retryMaxDelaySeconds:
      (json['retry_max_delay_seconds'] as num?)?.toInt() ?? 3600,
  dryRun: json['dry_run'] as bool? ?? false,
  syncClients: json['sync_clients'] as bool? ?? true,
  syncPayments: json['sync_payments'] as bool? ?? true,
  syncSubscriptions: json['sync_subscriptions'] as bool? ?? true,
  syncServices: json['sync_services'] as bool? ?? true,
  syncCorporateClients: json['sync_corporate_clients'] as bool? ?? false,
  syncEmployees: json['sync_employees'] as bool? ?? false,
  syncEquipment: json['sync_equipment'] as bool? ?? false,
  allowClientUpdatesFrom1c:
      json['allow_client_updates_from1c'] as bool? ?? false,
  allowSubscriptionUpdatesFrom1c:
      json['allow_subscription_updates_from1c'] as bool? ?? false,
  allowEmployeeUpdatesFrom1c:
      json['allow_employee_updates_from1c'] as bool? ?? false,
  allowEquipmentUpdatesFrom1c:
      json['allow_equipment_updates_from1c'] as bool? ?? false,
  servicePayloadMode: json['service_payload_mode'] as String? ?? 'visit',
  paymentDocumentType:
      json['payment_document_type'] as String? ?? 'ПоступлениеНаличных',
  paymentIncomingDocumentType:
      json['payment_incoming_document_type'] as String? ??
      'ПоступлениеНаРасчетныйСчет',
  subscriptionDocumentType:
      json['subscription_document_type'] as String? ?? 'РеализацияТоваровУслуг',
  serviceDocumentType:
      json['service_document_type'] as String? ?? 'РеализацияТоваровУслуг',
  queueRetentionDays: (json['queue_retention_days'] as num?)?.toInt() ?? 180,
  logRetentionDays: (json['log_retention_days'] as num?)?.toInt() ?? 180,
  asyncPollEnabled: json['async_poll_enabled'] as bool? ?? true,
  pollIntervalSeconds: (json['poll_interval_seconds'] as num?)?.toInt() ?? 30,
  maxPollAttempts: (json['max_poll_attempts'] as num?)?.toInt() ?? 40,
  config: json['config'] as Map<String, dynamic>? ?? const <String, dynamic>{},
  lastAutoRunAt: json['last_auto_run_at'] == null
      ? null
      : DateTime.parse(json['last_auto_run_at'] as String),
  lastAttemptAt: json['last_attempt_at'] == null
      ? null
      : DateTime.parse(json['last_attempt_at'] as String),
  lastSuccessAt: json['last_success_at'] == null
      ? null
      : DateTime.parse(json['last_success_at'] as String),
  lastError: json['last_error'] as String?,
  lastTestAt: json['last_test_at'] == null
      ? null
      : DateTime.parse(json['last_test_at'] as String),
  lastTestOk: json['last_test_ok'] as bool?,
  lastTestMessage: json['last_test_message'] as String?,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$$Integration1CSettingsImplToJson(
  _$Integration1CSettingsImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'base_url': instance.baseUrl,
  'auth_type': _$Integration1CAuthTypeEnumMap[instance.authType]!,
  'username': instance.username,
  'credential_env_var': instance.credentialEnvVar,
  'has_credentials': instance.hasCredentials,
  'verify_tls': instance.verifyTls,
  'timeout_seconds': instance.timeoutSeconds,
  'is_active': instance.isActive,
  'auto_sync_enabled': instance.autoSyncEnabled,
  'sync_interval_minutes': instance.syncIntervalMinutes,
  'batch_size': instance.batchSize,
  'max_attempts': instance.maxAttempts,
  'retry_base_delay_seconds': instance.retryBaseDelaySeconds,
  'retry_max_delay_seconds': instance.retryMaxDelaySeconds,
  'dry_run': instance.dryRun,
  'sync_clients': instance.syncClients,
  'sync_payments': instance.syncPayments,
  'sync_subscriptions': instance.syncSubscriptions,
  'sync_services': instance.syncServices,
  'sync_corporate_clients': instance.syncCorporateClients,
  'sync_employees': instance.syncEmployees,
  'sync_equipment': instance.syncEquipment,
  'allow_client_updates_from1c': instance.allowClientUpdatesFrom1c,
  'allow_subscription_updates_from1c': instance.allowSubscriptionUpdatesFrom1c,
  'allow_employee_updates_from1c': instance.allowEmployeeUpdatesFrom1c,
  'allow_equipment_updates_from1c': instance.allowEquipmentUpdatesFrom1c,
  'service_payload_mode': instance.servicePayloadMode,
  'payment_document_type': instance.paymentDocumentType,
  'payment_incoming_document_type': instance.paymentIncomingDocumentType,
  'subscription_document_type': instance.subscriptionDocumentType,
  'service_document_type': instance.serviceDocumentType,
  'queue_retention_days': instance.queueRetentionDays,
  'log_retention_days': instance.logRetentionDays,
  'async_poll_enabled': instance.asyncPollEnabled,
  'poll_interval_seconds': instance.pollIntervalSeconds,
  'max_poll_attempts': instance.maxPollAttempts,
  'config': instance.config,
  'last_auto_run_at': instance.lastAutoRunAt?.toIso8601String(),
  'last_attempt_at': instance.lastAttemptAt?.toIso8601String(),
  'last_success_at': instance.lastSuccessAt?.toIso8601String(),
  'last_error': instance.lastError,
  'last_test_at': instance.lastTestAt?.toIso8601String(),
  'last_test_ok': instance.lastTestOk,
  'last_test_message': instance.lastTestMessage,
  'created_at': instance.createdAt?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
};

const _$Integration1CAuthTypeEnumMap = {
  Integration1CAuthType.apiKey: 'api_key',
  Integration1CAuthType.basic: 'basic',
  Integration1CAuthType.none: 'none',
};

_$Integration1CQueueItemImpl _$$Integration1CQueueItemImplFromJson(
  Map<String, dynamic> json,
) => _$Integration1CQueueItemImpl(
  id: json['id'] as String,
  profileId: json['profile_id'] as String,
  direction: $enumDecode(_$Integration1CDirectionEnumMap, json['direction']),
  entityType: $enumDecode(
    _$Integration1CEntityTypeEnumMap,
    json['entity_type'],
  ),
  entityId: json['entity_id'] as String?,
  externalId: json['external_id'] as String?,
  operation: $enumDecode(_$Integration1COperationEnumMap, json['operation']),
  entityVersion: (json['entity_version'] as num).toInt(),
  idempotencyKey: json['idempotency_key'] as String,
  payload: json['payload'] as Map<String, dynamic>,
  status: $enumDecode(_$Integration1CQueueStatusEnumMap, json['status']),
  attemptCount: (json['attempt_count'] as num?)?.toInt() ?? 0,
  pollAttemptCount: (json['poll_attempt_count'] as num?)?.toInt() ?? 0,
  nextRetryAt: json['next_retry_at'] == null
      ? null
      : DateTime.parse(json['next_retry_at'] as String),
  lastError: json['last_error'] as String?,
  lastHttpStatus: (json['last_http_status'] as num?)?.toInt(),
  response: json['response'] as Map<String, dynamic>?,
  correlationId: json['correlation_id'] as String?,
  externalOperationId: json['external_operation_id'] as String?,
  origin: json['origin'] as String? ?? 'fitman',
  leaseUntil: json['lease_until'] == null
      ? null
      : DateTime.parse(json['lease_until'] as String),
  processingStartedAt: json['processing_started_at'] == null
      ? null
      : DateTime.parse(json['processing_started_at'] as String),
  sentAt: json['sent_at'] == null
      ? null
      : DateTime.parse(json['sent_at'] as String),
  confirmedAt: json['confirmed_at'] == null
      ? null
      : DateTime.parse(json['confirmed_at'] as String),
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
  archivedAt: json['archived_at'] == null
      ? null
      : DateTime.parse(json['archived_at'] as String),
);

Map<String, dynamic> _$$Integration1CQueueItemImplToJson(
  _$Integration1CQueueItemImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'profile_id': instance.profileId,
  'direction': _$Integration1CDirectionEnumMap[instance.direction]!,
  'entity_type': _$Integration1CEntityTypeEnumMap[instance.entityType]!,
  'entity_id': instance.entityId,
  'external_id': instance.externalId,
  'operation': _$Integration1COperationEnumMap[instance.operation]!,
  'entity_version': instance.entityVersion,
  'idempotency_key': instance.idempotencyKey,
  'payload': instance.payload,
  'status': _$Integration1CQueueStatusEnumMap[instance.status]!,
  'attempt_count': instance.attemptCount,
  'poll_attempt_count': instance.pollAttemptCount,
  'next_retry_at': instance.nextRetryAt?.toIso8601String(),
  'last_error': instance.lastError,
  'last_http_status': instance.lastHttpStatus,
  'response': instance.response,
  'correlation_id': instance.correlationId,
  'external_operation_id': instance.externalOperationId,
  'origin': instance.origin,
  'lease_until': instance.leaseUntil?.toIso8601String(),
  'processing_started_at': instance.processingStartedAt?.toIso8601String(),
  'sent_at': instance.sentAt?.toIso8601String(),
  'confirmed_at': instance.confirmedAt?.toIso8601String(),
  'created_at': instance.createdAt?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
  'archived_at': instance.archivedAt?.toIso8601String(),
};

const _$Integration1CDirectionEnumMap = {
  Integration1CDirection.outgoing: 'outgoing',
  Integration1CDirection.incoming: 'incoming',
};

const _$Integration1CEntityTypeEnumMap = {
  Integration1CEntityType.client: 'client',
  Integration1CEntityType.employee: 'employee',
  Integration1CEntityType.equipment: 'equipment',
  Integration1CEntityType.payment: 'payment',
  Integration1CEntityType.refund: 'refund',
  Integration1CEntityType.subscription: 'subscription',
  Integration1CEntityType.serviceRendered: 'service_rendered',
  Integration1CEntityType.corporateClient: 'corporate_client',
};

const _$Integration1COperationEnumMap = {
  Integration1COperation.create: 'create',
  Integration1COperation.update: 'update',
  Integration1COperation.delete: 'delete',
  Integration1COperation.cancel: 'cancel',
  Integration1COperation.refund: 'refund',
};

const _$Integration1CQueueStatusEnumMap = {
  Integration1CQueueStatus.pending: 'pending',
  Integration1CQueueStatus.processing: 'processing',
  Integration1CQueueStatus.sent: 'sent',
  Integration1CQueueStatus.confirmed: 'confirmed',
  Integration1CQueueStatus.failed: 'failed',
  Integration1CQueueStatus.deadLetter: 'dead_letter',
  Integration1CQueueStatus.cancelled: 'cancelled',
  Integration1CQueueStatus.skipped: 'skipped',
  Integration1CQueueStatus.conflict: 'conflict',
};

_$Integration1CLogRecordImpl _$$Integration1CLogRecordImplFromJson(
  Map<String, dynamic> json,
) => _$Integration1CLogRecordImpl(
  id: json['id'] as String,
  profileId: json['profile_id'] as String?,
  queueId: json['queue_id'] as String?,
  level: json['level'] as String,
  event: json['event'] as String,
  entityType: json['entity_type'] as String?,
  entityId: json['entity_id'] as String?,
  message: json['message'] as String,
  details: json['details'] as Map<String, dynamic>?,
  correlationId: json['correlation_id'] as String?,
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$$Integration1CLogRecordImplToJson(
  _$Integration1CLogRecordImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'profile_id': instance.profileId,
  'queue_id': instance.queueId,
  'level': instance.level,
  'event': instance.event,
  'entity_type': instance.entityType,
  'entity_id': instance.entityId,
  'message': instance.message,
  'details': instance.details,
  'correlation_id': instance.correlationId,
  'created_at': instance.createdAt?.toIso8601String(),
};

_$Integration1CMappingImpl _$$Integration1CMappingImplFromJson(
  Map<String, dynamic> json,
) => _$Integration1CMappingImpl(
  id: json['id'] as String,
  profileId: json['profile_id'] as String,
  entityType: $enumDecode(
    _$Integration1CMappingEntityTypeEnumMap,
    json['entity_type'],
  ),
  localId: json['local_id'] as String,
  externalId: json['external_id'] as String?,
  externalCode: json['external_code'] as String?,
  externalTitle: json['external_title'] as String?,
  externalVersion: json['external_version'] as String?,
  syncStatus: json['sync_status'] as String? ?? 'synced',
  lastSource: json['last_source'] as String?,
  lastSyncedAt: json['last_synced_at'] == null
      ? null
      : DateTime.parse(json['last_synced_at'] as String),
  createdAt: json['created_at'] == null
      ? null
      : DateTime.parse(json['created_at'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$$Integration1CMappingImplToJson(
  _$Integration1CMappingImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'profile_id': instance.profileId,
  'entity_type': _$Integration1CMappingEntityTypeEnumMap[instance.entityType]!,
  'local_id': instance.localId,
  'external_id': instance.externalId,
  'external_code': instance.externalCode,
  'external_title': instance.externalTitle,
  'external_version': instance.externalVersion,
  'sync_status': instance.syncStatus,
  'last_source': instance.lastSource,
  'last_synced_at': instance.lastSyncedAt?.toIso8601String(),
  'created_at': instance.createdAt?.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
};

const _$Integration1CMappingEntityTypeEnumMap = {
  Integration1CMappingEntityType.client: 'client',
  Integration1CMappingEntityType.payment: 'payment',
  Integration1CMappingEntityType.refund: 'refund',
  Integration1CMappingEntityType.subscription: 'subscription',
  Integration1CMappingEntityType.serviceRendered: 'service_rendered',
  Integration1CMappingEntityType.corporateClient: 'corporate_client',
  Integration1CMappingEntityType.service: 'service',
  Integration1CMappingEntityType.clubCardTariff: 'club_card_tariff',
  Integration1CMappingEntityType.paymentMethod: 'payment_method',
  Integration1CMappingEntityType.documentType: 'document_type',
  Integration1CMappingEntityType.employee: 'employee',
  Integration1CMappingEntityType.equipment: 'equipment',
  Integration1CMappingEntityType.equipmentType: 'equipment_type',
  Integration1CMappingEntityType.room: 'room',
  Integration1CMappingEntityType.trainingGroup: 'training_group',
};

_$Integration1CStatusImpl _$$Integration1CStatusImplFromJson(
  Map<String, dynamic> json,
) => _$Integration1CStatusImpl(
  activeProfileId: json['active_profile_id'] as String?,
  profileName: json['profile_name'] as String?,
  isActive: json['is_active'] as bool? ?? false,
  autoSyncEnabled: json['auto_sync_enabled'] as bool? ?? false,
  dryRun: json['dry_run'] as bool? ?? false,
  connectionOk: json['connection_ok'] as bool?,
  lastConnectionTestAt: json['last_connection_test_at'] == null
      ? null
      : DateTime.parse(json['last_connection_test_at'] as String),
  lastConnectionTestMessage: json['last_connection_test_message'] as String?,
  lastSuccessfulSyncAt: json['last_successful_sync_at'] == null
      ? null
      : DateTime.parse(json['last_successful_sync_at'] as String),
  lastAttemptAt: json['last_attempt_at'] == null
      ? null
      : DateTime.parse(json['last_attempt_at'] as String),
  lastError: json['last_error'] as String?,
  totalCount: (json['total_count'] as num?)?.toInt() ?? 0,
  pendingCount: (json['pending_count'] as num?)?.toInt() ?? 0,
  processingCount: (json['processing_count'] as num?)?.toInt() ?? 0,
  sentCount: (json['sent_count'] as num?)?.toInt() ?? 0,
  confirmedCount: (json['confirmed_count'] as num?)?.toInt() ?? 0,
  failedCount: (json['failed_count'] as num?)?.toInt() ?? 0,
  deadLetterCount: (json['dead_letter_count'] as num?)?.toInt() ?? 0,
  cancelledCount: (json['cancelled_count'] as num?)?.toInt() ?? 0,
  skippedCount: (json['skipped_count'] as num?)?.toInt() ?? 0,
  conflictCount: (json['conflict_count'] as num?)?.toInt() ?? 0,
  outgoingCount: (json['outgoing_count'] as num?)?.toInt() ?? 0,
  incomingCount: (json['incoming_count'] as num?)?.toInt() ?? 0,
  oldestPendingAt: json['oldest_pending_at'] == null
      ? null
      : DateTime.parse(json['oldest_pending_at'] as String),
);

Map<String, dynamic> _$$Integration1CStatusImplToJson(
  _$Integration1CStatusImpl instance,
) => <String, dynamic>{
  'active_profile_id': instance.activeProfileId,
  'profile_name': instance.profileName,
  'is_active': instance.isActive,
  'auto_sync_enabled': instance.autoSyncEnabled,
  'dry_run': instance.dryRun,
  'connection_ok': instance.connectionOk,
  'last_connection_test_at': instance.lastConnectionTestAt?.toIso8601String(),
  'last_connection_test_message': instance.lastConnectionTestMessage,
  'last_successful_sync_at': instance.lastSuccessfulSyncAt?.toIso8601String(),
  'last_attempt_at': instance.lastAttemptAt?.toIso8601String(),
  'last_error': instance.lastError,
  'total_count': instance.totalCount,
  'pending_count': instance.pendingCount,
  'processing_count': instance.processingCount,
  'sent_count': instance.sentCount,
  'confirmed_count': instance.confirmedCount,
  'failed_count': instance.failedCount,
  'dead_letter_count': instance.deadLetterCount,
  'cancelled_count': instance.cancelledCount,
  'skipped_count': instance.skippedCount,
  'conflict_count': instance.conflictCount,
  'outgoing_count': instance.outgoingCount,
  'incoming_count': instance.incomingCount,
  'oldest_pending_at': instance.oldestPendingAt?.toIso8601String(),
};

_$Integration1CTestResultImpl _$$Integration1CTestResultImplFromJson(
  Map<String, dynamic> json,
) => _$Integration1CTestResultImpl(
  ok: json['ok'] as bool,
  httpStatus: (json['http_status'] as num?)?.toInt(),
  message: json['message'] as String,
  latencyMs: (json['latency_ms'] as num?)?.toInt() ?? 0,
  testedAt: json['tested_at'] == null
      ? null
      : DateTime.parse(json['tested_at'] as String),
);

Map<String, dynamic> _$$Integration1CTestResultImplToJson(
  _$Integration1CTestResultImpl instance,
) => <String, dynamic>{
  'ok': instance.ok,
  'http_status': instance.httpStatus,
  'message': instance.message,
  'latency_ms': instance.latencyMs,
  'tested_at': instance.testedAt?.toIso8601String(),
};

_$Integration1CSyncResultImpl _$$Integration1CSyncResultImplFromJson(
  Map<String, dynamic> json,
) => _$Integration1CSyncResultImpl(
  profileId: json['profile_id'] as String,
  dryRun: json['dry_run'] as bool? ?? false,
  enqueued: (json['enqueued'] as num?)?.toInt() ?? 0,
  processed: (json['processed'] as num?)?.toInt() ?? 0,
  confirmed: (json['confirmed'] as num?)?.toInt() ?? 0,
  failed: (json['failed'] as num?)?.toInt() ?? 0,
  skipped: (json['skipped'] as num?)?.toInt() ?? 0,
  errors:
      (json['errors'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
);

Map<String, dynamic> _$$Integration1CSyncResultImplToJson(
  _$Integration1CSyncResultImpl instance,
) => <String, dynamic>{
  'profile_id': instance.profileId,
  'dry_run': instance.dryRun,
  'enqueued': instance.enqueued,
  'processed': instance.processed,
  'confirmed': instance.confirmed,
  'failed': instance.failed,
  'skipped': instance.skipped,
  'errors': instance.errors,
};

_$Integration1CInboundAckImpl _$$Integration1CInboundAckImplFromJson(
  Map<String, dynamic> json,
) => _$Integration1CInboundAckImpl(
  eventId: json['event_id'] as String,
  queueId: json['queue_id'] as String?,
  duplicate: json['duplicate'] as bool? ?? false,
  status: json['status'] as String? ?? 'pending',
);

Map<String, dynamic> _$$Integration1CInboundAckImplToJson(
  _$Integration1CInboundAckImpl instance,
) => <String, dynamic>{
  'event_id': instance.eventId,
  'queue_id': instance.queueId,
  'duplicate': instance.duplicate,
  'status': instance.status,
};
