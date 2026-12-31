import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/audit/audit_service.dart';
import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/integrations/repositories/integration_1c_repository.dart';
import 'package:fitman_backend/modules/integrations/security/integration_1c_secret_store.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_profile_resolver.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_support.dart';
import 'package:fitman_backend/modules/integrations/services/integration_1c_worker.dart';
import 'package:fitman_backend/modules/integrations/transport/integration_1c_transport.dart';
import 'package:fitman_common/fitman_common.dart';

/// Бизнес-операции интеграции: настройки, проверка, ручной запуск,
/// очередь, журнал, сопоставления и входящие события.
class Integration1CService {
  Integration1CService({
    required Integration1CRepository repository,
    required Integration1CSecretStore secretStore,
    required Integration1CTransport transport,
    required Integration1CWorker worker,
    required Database database,
    AuditService auditService = const AuditService(),
  })  : _repository = repository,
        _secretStore = secretStore,
        _transport = transport,
        _worker = worker,
        _database = database,
        _auditService = auditService,
        _resolver = Integration1CProfileResolver(
          repository: repository,
          secretStore: secretStore,
        );

  final Integration1CRepository _repository;
  final Integration1CSecretStore _secretStore;
  final Integration1CTransport _transport;
  final Integration1CWorker _worker;
  final Database _database;
  final AuditService _auditService;
  final Integration1CProfileResolver _resolver;

  // -------------------------------------------------------------------------
  // Настройки
  // -------------------------------------------------------------------------

  Future<List<Integration1CSettings>> listSettings() async {
    final settings = await _repository.listSettings();
    final result = <Integration1CSettings>[];
    for (final item in settings) {
      final stored = await _repository.getStoredSettings(item.id);
      result.add(_withActualSecretState(stored?.settings ?? item, stored));
    }
    return result;
  }

  Integration1CSettings _withActualSecretState(
    Integration1CSettings settings,
    Integration1CStoredSettings? stored,
  ) {
    final hasEncrypted = stored?.credentialsEncrypted?.isNotEmpty == true;
    final hasEnv =
        _secretStore.envValue(settings.credentialEnvVar ?? '') != null;
    return settings.copyWith(hasCredentials: hasEncrypted || hasEnv);
  }

  Future<Integration1CSettings?> getSettingsById(String id) async {
    final stored = await _repository.getStoredSettings(id);
    if (stored == null) return null;
    return _withActualSecretState(stored.settings, stored);
  }

  /// Разрешает профиль и его секрет. Ошибка секрета не бросается:
  /// воркер должен иметь возможность записать её в статус и журнал.
  Future<Integration1CResolvedProfile> resolveProfile(String? profileId) {
    return _resolver.resolve(profileId);
  }

  Integration1CTransportConfig transportConfig(
    Integration1CResolvedProfile profile,
  ) {
    return Integration1CTransportConfig(
      baseUrl: profile.settings.baseUrl,
      authType: profile.settings.authType,
      verifyTls: profile.settings.verifyTls,
      timeoutSeconds: profile.settings.timeoutSeconds,
      config: profile.settings.config,
      apiKey: profile.credentials.apiKey,
      username: profile.credentials.username,
      password: profile.credentials.password,
    );
  }

  /// PUT настроек: создание или изменение профиля. Секрет принимается
  /// только в этом запросе и сразу шифруется; в ответ не попадает.
  Future<Integration1CSettings> saveSettings(
    Map<String, dynamic> data, {
    required AuditContext audit,
  }) async {
    final existingId = _string(data, 'id');
    final stored = existingId == null || existingId.isEmpty
        ? null
        : await _repository.getStoredSettings(existingId);
    if (existingId != null && existingId.isNotEmpty && stored == null) {
      throw const NotFoundException('Профиль интеграции не найден');
    }
    final current = stored?.settings;
    final authType = _parseAuthType(
      _string(data, 'authType', 'auth_type'),
      current?.authType ?? Integration1CAuthType.apiKey,
    );

    final settings = Integration1CSettings(
      id: current?.id ?? '',
      name: _string(data, 'name') ?? current?.name ?? 'Основная 1С',
      baseUrl: _string(data, 'baseUrl', 'base_url') ?? current?.baseUrl ?? '',
      authType: authType,
      username: _string(data, 'username') ?? current?.username,
      credentialEnvVar:
          _string(data, 'credentialEnvVar', 'credential_env_var') ??
              current?.credentialEnvVar,
      hasCredentials: current?.hasCredentials ?? false,
      verifyTls: _bool(data, 'verifyTls', 'verify_tls') ??
          current?.verifyTls ??
          true,
      timeoutSeconds:
          _int(data, 'timeoutSeconds', 'timeout_seconds') ??
              current?.timeoutSeconds ??
              30,
      isActive: _bool(data, 'isActive', 'is_active') ??
          current?.isActive ??
          false,
      autoSyncEnabled: _bool(data, 'autoSyncEnabled', 'auto_sync_enabled') ??
          current?.autoSyncEnabled ??
          false,
      syncIntervalMinutes:
          _int(data, 'syncIntervalMinutes', 'sync_interval_minutes') ??
              current?.syncIntervalMinutes ??
              5,
      batchSize: _int(data, 'batchSize', 'batch_size') ??
          current?.batchSize ??
          20,
      maxAttempts: _int(data, 'maxAttempts', 'max_attempts') ??
          current?.maxAttempts ??
          5,
      retryBaseDelaySeconds:
          _int(data, 'retryBaseDelaySeconds', 'retry_base_delay_seconds') ??
              current?.retryBaseDelaySeconds ??
              60,
      retryMaxDelaySeconds:
          _int(data, 'retryMaxDelaySeconds', 'retry_max_delay_seconds') ??
              current?.retryMaxDelaySeconds ??
              3600,
      dryRun: _bool(data, 'dryRun', 'dry_run') ?? current?.dryRun ?? false,
      syncClients: _bool(data, 'syncClients', 'sync_clients') ??
          current?.syncClients ??
          true,
      syncPayments: _bool(data, 'syncPayments', 'sync_payments') ??
          current?.syncPayments ??
          true,
      syncSubscriptions:
          _bool(data, 'syncSubscriptions', 'sync_subscriptions') ??
              current?.syncSubscriptions ??
              true,
      syncServices: _bool(data, 'syncServices', 'sync_services') ??
          current?.syncServices ??
          true,
      syncCorporateClients:
          _bool(data, 'syncCorporateClients', 'sync_corporate_clients') ??
              current?.syncCorporateClients ??
              false,
      syncEmployees: _bool(data, 'syncEmployees', 'sync_employees') ??
          current?.syncEmployees ??
          false,
      syncEquipment: _bool(data, 'syncEquipment', 'sync_equipment') ??
          current?.syncEquipment ??
          false,
      allowClientUpdatesFrom1c:
          _bool(data, 'allowClientUpdatesFrom1c', 'allow_client_updates_from_1c') ??
              current?.allowClientUpdatesFrom1c ??
              false,
      allowSubscriptionUpdatesFrom1c:
          _bool(
            data,
            'allowSubscriptionUpdatesFrom1c',
            'allow_subscription_updates_from_1c',
          ) ??
              current?.allowSubscriptionUpdatesFrom1c ??
              false,
      allowEmployeeUpdatesFrom1c: _bool(
            data,
            'allowEmployeeUpdatesFrom1c',
            'allow_employee_updates_from_1c',
          ) ??
              current?.allowEmployeeUpdatesFrom1c ??
              false,
      allowEquipmentUpdatesFrom1c: _bool(
            data,
            'allowEquipmentUpdatesFrom1c',
            'allow_equipment_updates_from_1c',
          ) ??
              current?.allowEquipmentUpdatesFrom1c ??
              false,
      servicePayloadMode:
          _string(data, 'servicePayloadMode', 'service_payload_mode') ??
              current?.servicePayloadMode ??
              'visit',
      paymentDocumentType:
          _string(data, 'paymentDocumentType', 'payment_document_type') ??
              current?.paymentDocumentType ??
              'ПоступлениеНаличных',
      paymentIncomingDocumentType: _string(
            data,
            'paymentIncomingDocumentType',
            'payment_incoming_document_type',
          ) ??
              current?.paymentIncomingDocumentType ??
              'ПоступлениеНаРасчетныйСчет',
      subscriptionDocumentType: _string(
            data,
            'subscriptionDocumentType',
            'subscription_document_type',
          ) ??
              current?.subscriptionDocumentType ??
              'РеализацияТоваровУслуг',
      serviceDocumentType:
          _string(data, 'serviceDocumentType', 'service_document_type') ??
              current?.serviceDocumentType ??
              'РеализацияТоваровУслуг',
      queueRetentionDays:
          _int(data, 'queueRetentionDays', 'queue_retention_days') ??
              current?.queueRetentionDays ??
              180,
      logRetentionDays: _int(data, 'logRetentionDays', 'log_retention_days') ??
          current?.logRetentionDays ??
          180,
      asyncPollEnabled: _bool(data, 'asyncPollEnabled', 'async_poll_enabled') ??
          current?.asyncPollEnabled ??
          true,
      pollIntervalSeconds:
          _int(data, 'pollIntervalSeconds', 'poll_interval_seconds') ??
              current?.pollIntervalSeconds ??
              30,
      maxPollAttempts: _int(data, 'maxPollAttempts', 'max_poll_attempts') ??
          current?.maxPollAttempts ??
          40,
      config: _map(data['config']) ?? current?.config ?? const {},
    );
    _validateSettings(settings);

    final clearSecret = _bool(data, 'clearStoredSecret', 'clear_stored_secret') ??
        false;
    var envVar = settings.credentialEnvVar;
    if (envVar != null && envVar.isEmpty) envVar = null;
    if (envVar != null &&
        !RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$').hasMatch(envVar)) {
      throw const ValidationException(
        'Имя переменной окружения указано некорректно',
      );
    }

    final apiKeyInput = _string(data, 'apiKey', 'api_key');
    final passwordInput = _string(data, 'password');
    final secretProvided = authType == Integration1CAuthType.basic
        ? passwordInput != null && passwordInput.isNotEmpty
        : authType == Integration1CAuthType.apiKey &&
            apiKeyInput != null &&
            apiKeyInput.isNotEmpty;
    final hasEnvKey = data.containsKey('credentialEnvVar') ||
        data.containsKey('credential_env_var');
    if (secretProvided && hasEnvKey && envVar != null) {
      throw const ValidationException(
        'Укажите либо секрет, либо переменную окружения, но не оба источника',
      );
    }

    String? encrypted = stored?.credentialsEncrypted;
    if (authType == Integration1CAuthType.none || clearSecret) {
      encrypted = null;
      if (clearSecret) envVar = null;
    } else if (secretProvided) {
      if (!_secretStore.canEncrypt) {
        throw const ValidationException(
          'Сохранение секрета недоступно: задайте мастер-ключ '
          'INTEGRATION_1C_ENCRYPTION_KEY (base64, 32 байта) в окружении backend',
        );
      }
      var credentials = <String, dynamic>{};
      if (stored?.credentialsEncrypted != null &&
          _secretStore.canEncrypt) {
        try {
          final decoded = jsonDecode(
            await _secretStore.decrypt(stored!.credentialsEncrypted!),
          );
          if (decoded is Map) {
            credentials = decoded.map(
              (key, value) => MapEntry(key.toString(), value),
            );
          }
        } catch (_) {
          credentials = {};
        }
      }
      if (authType == Integration1CAuthType.apiKey) {
        credentials['apiKey'] = apiKeyInput;
      } else {
        credentials['password'] = passwordInput;
        if (settings.username != null) {
          credentials['username'] = settings.username;
        }
      }
      encrypted = await _secretStore.encrypt(jsonEncode(credentials));
      envVar = null;
    } else if (hasEnvKey && envVar != null) {
      encrypted = null;
    } else if (hasEnvKey && envVar == null) {
      // Явно очищена ссылка на env; сохранённый шифротекст не трогаем.
    }

    final finalSettings = settings.copyWith(
      credentialEnvVar: envVar,
      hasCredentials: encrypted != null || envVar != null,
    );
    final saved = await _repository.saveSettings(
      settings: finalSettings,
      credentialsEncrypted: encrypted,
      actorId: audit.actorId,
    );
    await _auditService.record(
      session: await _database.connection,
      tableName: 'integration_1c_settings',
      rowPk: saved.id,
      action: current == null ? 'INSERT' : 'UPDATE',
      context: audit,
      oldValues: current?.toJson(),
      newValues: saved.toJson(),
    );
    return saved;
  }

  void _validateSettings(Integration1CSettings s) {
    if (s.name.trim().isEmpty || s.name.length > 200) {
      throw const ValidationException('Укажите название профиля (до 200 символов)');
    }
    final uri = Uri.tryParse(s.baseUrl.trim());
    if (uri == null ||
        !(uri.scheme == 'https' || uri.scheme == 'http') ||
        uri.host.isEmpty) {
      throw const ValidationException(
        'URL веб-сервиса 1С должен начинаться с http:// или https://',
      );
    }
    if (uri.userInfo.isNotEmpty) {
      throw const ValidationException(
        'Логин и пароль нельзя указывать внутри URL — используйте настройки авторизации',
      );
    }
    final loopback = const {
      'localhost',
      '127.0.0.1',
      '::1',
      '[::1]',
    }.contains(uri.host.toLowerCase());
    if (uri.scheme == 'http' && !loopback) {
      throw const ValidationException(
        'Для внешнего адреса 1С требуется HTTPS; HTTP допускается только для localhost',
      );
    }
    if (s.authType == Integration1CAuthType.basic &&
        (s.username == null || s.username!.trim().isEmpty)) {
      throw const ValidationException('Для Basic-авторизации укажите логин');
    }
    if (s.timeoutSeconds < 1 || s.timeoutSeconds > 300) {
      throw const ValidationException('Таймаут должен быть от 1 до 300 секунд');
    }
    if (s.syncIntervalMinutes < 1 || s.syncIntervalMinutes > 1440) {
      throw const ValidationException(
        'Интервал синхронизации должен быть от 1 до 1440 минут',
      );
    }
    if (s.batchSize < 1 || s.batchSize > 500) {
      throw const ValidationException('Размер пакета должен быть от 1 до 500');
    }
    if (s.maxAttempts < 1 || s.maxAttempts > 100) {
      throw const ValidationException('Число попыток должно быть от 1 до 100');
    }
    if (s.retryBaseDelaySeconds < 1 ||
        s.retryMaxDelaySeconds < s.retryBaseDelaySeconds) {
      throw const ValidationException(
        'Базовая задержка должна быть не меньше 1 с и не больше максимальной',
      );
    }
    if (s.queueRetentionDays < 1 || s.logRetentionDays < 1) {
      throw const ValidationException('Срок хранения должен быть не меньше 1 дня');
    }
    if (s.servicePayloadMode != 'visit') {
      throw const ValidationException(
        'В MVP поддерживается передача факта посещения (visit)',
      );
    }
    if (s.pollIntervalSeconds < 5 || s.pollIntervalSeconds > 86400) {
      throw const ValidationException(
        'Интервал опроса асинхронной операции — от 5 до 86400 секунд',
      );
    }
    if (s.maxPollAttempts < 1 || s.maxPollAttempts > 1000) {
      throw const ValidationException(
        'Число попыток опроса асинхронной операции — от 1 до 1000',
      );
    }
    if (s.paymentDocumentType.trim().isEmpty ||
        s.paymentIncomingDocumentType.trim().isEmpty ||
        s.subscriptionDocumentType.trim().isEmpty ||
        s.serviceDocumentType.trim().isEmpty) {
      throw const ValidationException(
        'Типы документов 1С не могут быть пустыми',
      );
    }
  }

  // -------------------------------------------------------------------------
  // Проверка подключения
  // -------------------------------------------------------------------------

  Future<Integration1CTestResult> testConnection(
    String? profileId, {
    required AuditContext audit,
  }) async {
    final resolved = await resolveProfile(profileId);
    final settings = resolved.settings;
    late final Integration1CTestResult result;
    if (resolved.credentialError != null) {
      result = Integration1CTestResult(
        ok: false,
        message: resolved.credentialError!,
        testedAt: DateTime.now().toUtc(),
      );
    } else {
      result = await _transport.testConnection(transportConfig(resolved));
    }
    await _repository.saveConnectionTest(
      id: settings.id,
      ok: result.ok,
      message: result.message,
      error: result.ok ? null : result.message,
    );
    await _repository.addLog(
      profileId: settings.id,
      level: result.ok ? 'info' : 'warning',
      event: 'connection_test',
      message: result.ok
          ? 'Проверка подключения к 1С успешна'
          : 'Проверка подключения к 1С не удалась',
      details: {
        'httpStatus': result.httpStatus,
        'latencyMs': result.latencyMs,
        'message': result.message,
      },
    );
    await _auditService.record(
      session: await _database.connection,
      tableName: 'integration_1c_settings',
      rowPk: settings.id,
      action: 'TEST',
      context: audit,
      newValues: {
        'ok': result.ok,
        'http_status': result.httpStatus,
        'message': result.message,
      },
    );
    return result;
  }

  // -------------------------------------------------------------------------
  // Очередь, журнал, статус
  // -------------------------------------------------------------------------

  Future<Integration1CStatus> status(String? profileId) {
    return _repository.getStatus(profileId);
  }

  Future<Integration1CPage<Integration1CQueueItem>> listQueue(
    Integration1CQueueFilter filter,
  ) {
    return _repository.listQueue(filter);
  }

  Future<Integration1CPage<Integration1CLogRecord>> listLogs(
    Integration1CLogFilter filter,
  ) async {
    final page = await _repository.listLogs(filter);
    return Integration1CPage(
      items: [
        for (final item in page.items)
          item.copyWith(
            message: Integration1CDataMasker.maskText(item.message) ?? '',
            details: item.details == null
                ? null
                : Integration1CDataMasker.mask(item.details)
                    as Map<String, dynamic>,
          ),
      ],
      total: page.total,
      limit: page.limit,
      offset: page.offset,
    );
  }

  Future<List<Integration1CMapping>> listMappings({
    String? profileId,
    Integration1CMappingEntityType? entityType,
  }) {
    return _repository.listMappings(
      profileId: profileId,
      entityType: entityType,
    );
  }

  Future<Integration1CMapping> upsertMapping(
    Map<String, dynamic> data, {
    required AuditContext audit,
  }) async {
    final profileId = _string(data, 'profileId', 'profile_id');
    final entityTypeRaw = _string(data, 'entityType', 'entity_type');
    final localId = _string(data, 'localId', 'local_id');
    final externalId = _string(data, 'externalId', 'external_id');
    if (profileId == null) {
      throw const ValidationException('Укажите профиль интеграции');
    }
    final entityType = _parseMappingType(entityTypeRaw);
    if (entityType == null) {
      throw const ValidationException('Неизвестный тип сопоставления');
    }
    if (localId == null || localId.trim().isEmpty) {
      throw const ValidationException('Укажите локальный идентификатор');
    }
    if (externalId == null || externalId.trim().isEmpty) {
      throw const ValidationException('Укажите внешний идентификатор 1С');
    }
    final stored = await _repository.getStoredSettings(profileId);
    if (stored == null) {
      throw const NotFoundException('Профиль интеграции не найден');
    }
    final mapping = await _repository.upsertMapping(
      profileId: profileId,
      entityType: entityType,
      localId: localId.trim(),
      externalId: externalId.trim(),
      externalCode: _string(data, 'externalCode', 'external_code'),
      externalTitle: _string(data, 'externalTitle', 'external_title'),
      externalVersion: _string(data, 'externalVersion', 'external_version'),
    );
    await _auditService.record(
      session: await _database.connection,
      tableName: 'integration_1c_mappings',
      rowPk: mapping.id,
      action: 'UPSERT',
      context: audit,
      newValues: mapping.toJson(),
    );
    return mapping;
  }

  Future<Integration1CQueueItem> retryQueueItem(
    String id, {
    required AuditContext audit,
  }) async {
    final old = await _repository.getQueueItem(id);
    if (old == null) {
      throw const NotFoundException('Задача очереди не найдена');
    }
    final updated = await _repository.retryQueueItem(id, actorId: audit.actorId);
    await _auditService.record(
      session: await _database.connection,
      tableName: 'integration_1c_queue',
      rowPk: id,
      action: 'RETRY',
      context: audit,
      oldValues: {'status': old.status.wire, 'attempt_count': old.attemptCount},
      newValues: {'status': 'pending', 'attempt_count': 0},
    );
    await _repository.addLog(
      profileId: old.profileId,
      queueId: old.id,
      level: 'info',
      event: 'manual_retry',
      entityType: old.entityType.wire,
      entityId: old.entityId,
      message: 'Задача поставлена в очередь повторно администратором',
      correlationId: old.correlationId,
    );
    await _worker.runOnce(
      old.profileId,
      forceSend: true,
      processIncoming: true,
      ignoreSchedule: true,
    );
    return await _repository.getQueueItem(id) ?? updated;
  }

  Future<Integration1CQueueItem> cancelQueueItem(
    String id, {
    required AuditContext audit,
  }) async {
    final old = await _repository.getQueueItem(id);
    if (old == null) {
      throw const NotFoundException('Задача очереди не найдена');
    }
    final updated = await _repository.cancelQueueItem(id, actorId: audit.actorId);
    await _auditService.record(
      session: await _database.connection,
      tableName: 'integration_1c_queue',
      rowPk: id,
      action: 'CANCEL',
      context: audit,
      oldValues: {'status': old.status.wire},
      newValues: {'status': 'cancelled'},
    );
    await _repository.addLog(
      profileId: old.profileId,
      queueId: old.id,
      level: 'info',
      event: 'manual_cancel',
      entityType: old.entityType.wire,
      entityId: old.entityId,
      message: 'Задача отменена администратором',
      correlationId: old.correlationId,
    );
    return updated;
  }

  // -------------------------------------------------------------------------
  // Ручной запуск и backfill
  // -------------------------------------------------------------------------

  Future<Integration1CSyncResult> manualSync({
    String? profileId,
    Set<Integration1CEntityType>? entityTypes,
    DateTime? from,
    DateTime? to,
    bool? dryRun,
    required AuditContext audit,
  }) async {
    final resolved = await resolveProfile(profileId);
    final settings = resolved.settings;
    final requested = entityTypes == null || entityTypes.isEmpty
        ? _enabledTypes(settings)
        : entityTypes;
    for (final type in requested) {
      if (!_enabledTypes(settings).contains(type)) {
        throw ValidationException(
          'Синхронизация по типу «${type.wire}» выключена в настройках',
        );
      }
    }
    if (from != null && to != null && !from.isBefore(to)) {
      throw const ValidationException('Начало периода должно быть раньше конца');
    }
    final effectiveDryRun = dryRun ?? settings.dryRun;
    if (!settings.isActive && !effectiveDryRun) {
      throw const ValidationException(
        'Интеграция неактивна. Включите её или запустите сухой прогон',
      );
    }

    final enqueued = await _repository.enqueueBackfill(
      settings: settings,
      entityTypes: requested,
      from: from,
      to: to,
    );
    Integration1CSyncResult result;
    if (effectiveDryRun) {
      result = Integration1CSyncResult(
        profileId: settings.id,
        dryRun: true,
        enqueued: enqueued,
      );
    } else {
      final processed = await _worker.runOnce(
        settings.id,
        forceSend: true,
        processIncoming: false,
        ignoreSchedule: true,
      );
      result = processed.copyWith(enqueued: enqueued);
    }
    await _repository.addLog(
      profileId: settings.id,
      level: result.errors.isEmpty ? 'info' : 'warning',
      event: 'manual_sync',
      message: result.dryRun
          ? 'Сухой прогон: задачи поставлены без отправки'
          : 'Ручной запуск синхронизации завершён',
      details: {
        'entityTypes': [for (final type in requested) type.wire],
        'from': from?.toUtc().toIso8601String(),
        'to': to?.toUtc().toIso8601String(),
        'dryRun': result.dryRun,
        'enqueued': result.enqueued,
        'processed': result.processed,
        'confirmed': result.confirmed,
        'failed': result.failed,
        'errors': result.errors,
      },
    );
    await _auditService.record(
      session: await _database.connection,
      tableName: 'integration_1c_settings',
      rowPk: settings.id,
      action: 'SYNC',
      context: audit,
      newValues: {
        'dry_run': result.dryRun,
        'entity_types': [for (final type in requested) type.wire],
        'from': from?.toUtc().toIso8601String(),
        'to': to?.toUtc().toIso8601String(),
        'enqueued': result.enqueued,
        'processed': result.processed,
        'confirmed': result.confirmed,
        'failed': result.failed,
      },
    );
    return result;
  }

  Set<Integration1CEntityType> _enabledTypes(Integration1CSettings s) {
    return {
      if (s.syncClients) Integration1CEntityType.client,
      if (s.syncPayments) Integration1CEntityType.payment,
      if (s.syncPayments) Integration1CEntityType.refund,
      if (s.syncSubscriptions) Integration1CEntityType.subscription,
      if (s.syncServices) Integration1CEntityType.serviceRendered,
      if (s.syncCorporateClients) Integration1CEntityType.corporateClient,
      if (s.syncEmployees) Integration1CEntityType.employee,
      if (s.syncEquipment) Integration1CEntityType.equipment,
    };
  }

  // -------------------------------------------------------------------------
  // Входящие события 1С
  // -------------------------------------------------------------------------

  Future<Integration1CSettings> authenticateInbound({
    required String profileId,
    String? apiKey,
    String? basicLogin,
    String? basicPassword,
  }) async {
    final resolved = await resolveProfile(profileId);
    final settings = resolved.settings;
    if (!settings.isActive) {
      throw const UnauthorizedException('Интеграция неактивна');
    }
    if (resolved.credentialError != null) {
      throw UnauthorizedException(resolved.credentialError!);
    }
    switch (settings.authType) {
      case Integration1CAuthType.none:
        break;
      case Integration1CAuthType.apiKey:
        if (!Integration1CSecretStore.secureEquals(
          resolved.credentials.apiKey,
          apiKey,
        )) {
          throw const UnauthorizedException('Неверный API-ключ интеграции');
        }
      case Integration1CAuthType.basic:
        if (!Integration1CSecretStore.secureEquals(
              resolved.credentials.username,
              basicLogin,
            ) ||
            !Integration1CSecretStore.secureEquals(
              resolved.credentials.password,
              basicPassword,
            )) {
          throw const UnauthorizedException('Неверные логин или пароль 1С');
        }
    }
    return settings;
  }

  Future<List<Integration1CInboundAck>> receiveInbound({
    required String profileId,
    required List<Map<String, dynamic>> events,
  }) async {
    if (events.isEmpty) {
      throw const ValidationException('Список событий пуст');
    }
    if (events.length > 500) {
      throw const ValidationException(
        'За один запрос принимается не более 500 событий',
      );
    }
    final settings = (await _repository.getStoredSettings(profileId))?.settings;
    if (settings == null || !settings.isActive) {
      throw const UnauthorizedException('Интеграция неактивна');
    }
    final acknowledgements = <Integration1CInboundAck>[];
    for (final event in events) {
      final eventId = event['eventId']?.toString().trim() ?? '';
      if (!RegExp(r'^[A-Za-z0-9_.:-]{1,200}$').hasMatch(eventId)) {
        throw const ValidationException(
          'eventId обязателен и должен содержать до 200 латинских символов, цифр, . _ : -',
        );
      }
      final entityType = _parseEntityType(_string(event, 'entityType', 'entity_type'));
      if (entityType == null) {
        throw const ValidationException('Неизвестный entityType входящего события');
      }
      final operationName = _string(event, 'operation');
      final operation = _operationFromWire(operationName);
      if (operation == null) {
        throw const ValidationException('Неизвестная operation входящего события');
      }
      final externalId = _string(event, 'externalId', 'external_id');
      if (externalId == null || externalId.trim().isEmpty) {
        throw const ValidationException('externalId обязателен');
      }
      final rawData = event['data'];
      if (rawData is! Map) {
        throw const ValidationException('Поле data должно быть объектом');
      }
      final data = rawData.map((key, value) => MapEntry(key.toString(), value));
      final normalized = <String, dynamic>{
        'eventId': eventId,
        'entityType': entityType.wire,
        'operation': operation.name,
        'externalId': externalId.trim(),
        'externalVersion': _string(event, 'externalVersion', 'external_version'),
        'occurredAt': _string(event, 'occurredAt', 'occurred_at'),
        'data': data,
      };
      final encoded = jsonEncode(normalized);
      if (encoded.length > 512 * 1024) {
        throw const ValidationException('Событие слишком большое (более 512 КБ)');
      }
      final hash = sha256.convert(utf8.encode(_canonicalJson(normalized))).toString();
      final saved = await _repository.insertInbound(
        profileId: profileId,
        eventId: eventId,
        entityType: entityType.wire,
        operation: operation.name,
        externalId: externalId.trim(),
        payloadHash: hash,
        payload: normalized,
      );
      acknowledgements.add(
        Integration1CInboundAck(
          eventId: eventId,
          queueId: saved.queueId,
          duplicate: saved.duplicate,
          status: saved.status,
        ),
      );
    }
    await _repository.addLog(
      profileId: profileId,
      level: 'info',
      event: 'inbound_received',
      message: 'Принята пачка входящих событий 1С',
      details: {
        'events': events.length,
        'duplicates':
            acknowledgements.where((item) => item.duplicate).length,
      },
    );
    return acknowledgements;
  }

  /// CSV для экспорта журнала; формула-инъекции нейтрализуются.
  Future<String> exportLogsCsv(Integration1CLogFilter filter) async {
    final page = await _repository.listLogs(
      Integration1CLogFilter(
        profileId: filter.profileId,
        level: filter.level,
        event: filter.event,
        entityType: filter.entityType,
        from: filter.from,
        to: filter.to,
        limit: 5000,
        offset: 0,
      ),
    );
    final buffer = StringBuffer('\uFEFF');
    buffer.writeln(
      'Дата;Уровень;Событие;Тип сущности;ID сущности;Сообщение;Детали',
    );
    for (final log in page.items) {
      final details = log.details == null
          ? ''
          : Integration1CDataMasker.jsonPreview(log.details, maxLength: 2000);
      buffer.writeln([
        _csv(log.createdAt?.toUtc().toIso8601String() ?? ''),
        _csv(log.level),
        _csv(log.event),
        _csv(log.entityType ?? ''),
        _csv(log.entityId ?? ''),
        _csv(Integration1CDataMasker.maskText(log.message) ?? ''),
        _csv(details),
      ].join(';'));
    }
    if (page.total > page.items.length) {
      buffer.writeln(
        '; ; ; ; ;"Показаны последние ${page.items.length} из ${page.total} записей — уточните фильтр";',
      );
    }
    return buffer.toString();
  }

  static String _csv(String value) {
    var text = value.replaceAll('\r', ' ').replaceAll('\n', ' ');
    if (text.isNotEmpty && '=+-@'.contains(text[0])) {
      text = "'$text";
    }
    return '"${text.replaceAll('"', '""')}"';
  }

  static String _canonicalJson(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((key) => key.toString()).toList()..sort();
      return '{${keys.map((key) => '${jsonEncode(key)}:${_canonicalJson(value[key])}').join(',')}}';
    }
    if (value is List) {
      return '[${value.map(_canonicalJson).join(',')}]';
    }
    return jsonEncode(value);
  }

  // -------------------------------------------------------------------------
  // Разбор параметров
  // -------------------------------------------------------------------------

  static String? _string(Map<String, dynamic> data, String key, [String? alt]) {
    final value = data[key] ?? (alt == null ? null : data[alt]);
    if (value == null) return null;
    return value.toString();
  }

  static bool? _bool(Map<String, dynamic> data, String key, [String? alt]) {
    final value = data[key] ?? (alt == null ? null : data[alt]);
    if (value == null) return null;
    if (value is bool) return value;
    if (value is num) return value != 0;
    final text = value.toString().toLowerCase();
    return text == 'true' || text == '1' || text == 'да';
  }

  static int? _int(Map<String, dynamic> data, String key, [String? alt]) {
    final value = data[key] ?? (alt == null ? null : data[alt]);
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static Map<String, dynamic>? _map(Object? value) {
    if (value is! Map) return null;
    return value.map((key, value) => MapEntry(key.toString(), value));
  }

  static Integration1CAuthType _parseAuthType(
    String? value,
    Integration1CAuthType fallback,
  ) {
    return switch (value) {
      'api_key' || 'apiKey' => Integration1CAuthType.apiKey,
      'basic' => Integration1CAuthType.basic,
      'none' => Integration1CAuthType.none,
      null => fallback,
      _ => throw const ValidationException('Неизвестный тип авторизации 1С'),
    };
  }

  static Integration1CMappingEntityType? _parseMappingType(String? value) {
    for (final type in Integration1CMappingEntityType.values) {
      if (type.wire == value) return type;
    }
    return null;
  }

  static Integration1CEntityType? _parseEntityType(String? value) {
    for (final type in Integration1CEntityType.values) {
      if (type.wire == value) return type;
    }
    return null;
  }

  static Integration1COperation? _operationFromWire(String? value) {
    for (final operation in Integration1COperation.values) {
      if (operation.name == value) return operation;
    }
    return null;
  }
}
