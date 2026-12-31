// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'integration_1c_models.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

T _$identity<T>(T value) => value;

final _privateConstructorUsedError = UnsupportedError(
  'It seems like you constructed your class using `MyClass._()`. This constructor is only meant to be used by freezed and you are not supposed to need it nor use it.\nPlease check the documentation here for more information: https://github.com/rrousselGit/freezed#adding-getters-and-methods-to-our-models',
);

Integration1CSettings _$Integration1CSettingsFromJson(
  Map<String, dynamic> json,
) {
  return _Integration1CSettings.fromJson(json);
}

/// @nodoc
mixin _$Integration1CSettings {
  String get id => throw _privateConstructorUsedError;
  String get name => throw _privateConstructorUsedError;
  String get baseUrl => throw _privateConstructorUsedError;
  Integration1CAuthType get authType => throw _privateConstructorUsedError;
  String? get username => throw _privateConstructorUsedError;
  String? get credentialEnvVar => throw _privateConstructorUsedError;
  bool get hasCredentials => throw _privateConstructorUsedError;
  bool get verifyTls => throw _privateConstructorUsedError;
  int get timeoutSeconds => throw _privateConstructorUsedError;
  bool get isActive => throw _privateConstructorUsedError;
  bool get autoSyncEnabled => throw _privateConstructorUsedError;
  int get syncIntervalMinutes => throw _privateConstructorUsedError;
  int get batchSize => throw _privateConstructorUsedError;
  int get maxAttempts => throw _privateConstructorUsedError;
  int get retryBaseDelaySeconds => throw _privateConstructorUsedError;
  int get retryMaxDelaySeconds => throw _privateConstructorUsedError;
  bool get dryRun => throw _privateConstructorUsedError;
  bool get syncClients => throw _privateConstructorUsedError;
  bool get syncPayments => throw _privateConstructorUsedError;
  bool get syncSubscriptions => throw _privateConstructorUsedError;
  bool get syncServices => throw _privateConstructorUsedError;
  bool get syncCorporateClients => throw _privateConstructorUsedError;
  bool get syncEmployees => throw _privateConstructorUsedError;
  bool get syncEquipment => throw _privateConstructorUsedError;
  bool get allowClientUpdatesFrom1c => throw _privateConstructorUsedError;
  bool get allowSubscriptionUpdatesFrom1c => throw _privateConstructorUsedError;
  bool get allowEmployeeUpdatesFrom1c => throw _privateConstructorUsedError;
  bool get allowEquipmentUpdatesFrom1c => throw _privateConstructorUsedError;
  String get servicePayloadMode => throw _privateConstructorUsedError;
  String get paymentDocumentType => throw _privateConstructorUsedError;
  String get paymentIncomingDocumentType => throw _privateConstructorUsedError;
  String get subscriptionDocumentType => throw _privateConstructorUsedError;
  String get serviceDocumentType => throw _privateConstructorUsedError;
  int get queueRetentionDays => throw _privateConstructorUsedError;
  int get logRetentionDays => throw _privateConstructorUsedError;
  bool get asyncPollEnabled => throw _privateConstructorUsedError;
  int get pollIntervalSeconds => throw _privateConstructorUsedError;
  int get maxPollAttempts => throw _privateConstructorUsedError;
  Map<String, dynamic> get config => throw _privateConstructorUsedError;
  DateTime? get lastAutoRunAt => throw _privateConstructorUsedError;
  DateTime? get lastAttemptAt => throw _privateConstructorUsedError;
  DateTime? get lastSuccessAt => throw _privateConstructorUsedError;
  String? get lastError => throw _privateConstructorUsedError;
  DateTime? get lastTestAt => throw _privateConstructorUsedError;
  bool? get lastTestOk => throw _privateConstructorUsedError;
  String? get lastTestMessage => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this Integration1CSettings to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Integration1CSettings
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $Integration1CSettingsCopyWith<Integration1CSettings> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $Integration1CSettingsCopyWith<$Res> {
  factory $Integration1CSettingsCopyWith(
    Integration1CSettings value,
    $Res Function(Integration1CSettings) then,
  ) = _$Integration1CSettingsCopyWithImpl<$Res, Integration1CSettings>;
  @useResult
  $Res call({
    String id,
    String name,
    String baseUrl,
    Integration1CAuthType authType,
    String? username,
    String? credentialEnvVar,
    bool hasCredentials,
    bool verifyTls,
    int timeoutSeconds,
    bool isActive,
    bool autoSyncEnabled,
    int syncIntervalMinutes,
    int batchSize,
    int maxAttempts,
    int retryBaseDelaySeconds,
    int retryMaxDelaySeconds,
    bool dryRun,
    bool syncClients,
    bool syncPayments,
    bool syncSubscriptions,
    bool syncServices,
    bool syncCorporateClients,
    bool syncEmployees,
    bool syncEquipment,
    bool allowClientUpdatesFrom1c,
    bool allowSubscriptionUpdatesFrom1c,
    bool allowEmployeeUpdatesFrom1c,
    bool allowEquipmentUpdatesFrom1c,
    String servicePayloadMode,
    String paymentDocumentType,
    String paymentIncomingDocumentType,
    String subscriptionDocumentType,
    String serviceDocumentType,
    int queueRetentionDays,
    int logRetentionDays,
    bool asyncPollEnabled,
    int pollIntervalSeconds,
    int maxPollAttempts,
    Map<String, dynamic> config,
    DateTime? lastAutoRunAt,
    DateTime? lastAttemptAt,
    DateTime? lastSuccessAt,
    String? lastError,
    DateTime? lastTestAt,
    bool? lastTestOk,
    String? lastTestMessage,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class _$Integration1CSettingsCopyWithImpl<
  $Res,
  $Val extends Integration1CSettings
>
    implements $Integration1CSettingsCopyWith<$Res> {
  _$Integration1CSettingsCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Integration1CSettings
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? baseUrl = null,
    Object? authType = null,
    Object? username = freezed,
    Object? credentialEnvVar = freezed,
    Object? hasCredentials = null,
    Object? verifyTls = null,
    Object? timeoutSeconds = null,
    Object? isActive = null,
    Object? autoSyncEnabled = null,
    Object? syncIntervalMinutes = null,
    Object? batchSize = null,
    Object? maxAttempts = null,
    Object? retryBaseDelaySeconds = null,
    Object? retryMaxDelaySeconds = null,
    Object? dryRun = null,
    Object? syncClients = null,
    Object? syncPayments = null,
    Object? syncSubscriptions = null,
    Object? syncServices = null,
    Object? syncCorporateClients = null,
    Object? syncEmployees = null,
    Object? syncEquipment = null,
    Object? allowClientUpdatesFrom1c = null,
    Object? allowSubscriptionUpdatesFrom1c = null,
    Object? allowEmployeeUpdatesFrom1c = null,
    Object? allowEquipmentUpdatesFrom1c = null,
    Object? servicePayloadMode = null,
    Object? paymentDocumentType = null,
    Object? paymentIncomingDocumentType = null,
    Object? subscriptionDocumentType = null,
    Object? serviceDocumentType = null,
    Object? queueRetentionDays = null,
    Object? logRetentionDays = null,
    Object? asyncPollEnabled = null,
    Object? pollIntervalSeconds = null,
    Object? maxPollAttempts = null,
    Object? config = null,
    Object? lastAutoRunAt = freezed,
    Object? lastAttemptAt = freezed,
    Object? lastSuccessAt = freezed,
    Object? lastError = freezed,
    Object? lastTestAt = freezed,
    Object? lastTestOk = freezed,
    Object? lastTestMessage = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            name: null == name
                ? _value.name
                : name // ignore: cast_nullable_to_non_nullable
                      as String,
            baseUrl: null == baseUrl
                ? _value.baseUrl
                : baseUrl // ignore: cast_nullable_to_non_nullable
                      as String,
            authType: null == authType
                ? _value.authType
                : authType // ignore: cast_nullable_to_non_nullable
                      as Integration1CAuthType,
            username: freezed == username
                ? _value.username
                : username // ignore: cast_nullable_to_non_nullable
                      as String?,
            credentialEnvVar: freezed == credentialEnvVar
                ? _value.credentialEnvVar
                : credentialEnvVar // ignore: cast_nullable_to_non_nullable
                      as String?,
            hasCredentials: null == hasCredentials
                ? _value.hasCredentials
                : hasCredentials // ignore: cast_nullable_to_non_nullable
                      as bool,
            verifyTls: null == verifyTls
                ? _value.verifyTls
                : verifyTls // ignore: cast_nullable_to_non_nullable
                      as bool,
            timeoutSeconds: null == timeoutSeconds
                ? _value.timeoutSeconds
                : timeoutSeconds // ignore: cast_nullable_to_non_nullable
                      as int,
            isActive: null == isActive
                ? _value.isActive
                : isActive // ignore: cast_nullable_to_non_nullable
                      as bool,
            autoSyncEnabled: null == autoSyncEnabled
                ? _value.autoSyncEnabled
                : autoSyncEnabled // ignore: cast_nullable_to_non_nullable
                      as bool,
            syncIntervalMinutes: null == syncIntervalMinutes
                ? _value.syncIntervalMinutes
                : syncIntervalMinutes // ignore: cast_nullable_to_non_nullable
                      as int,
            batchSize: null == batchSize
                ? _value.batchSize
                : batchSize // ignore: cast_nullable_to_non_nullable
                      as int,
            maxAttempts: null == maxAttempts
                ? _value.maxAttempts
                : maxAttempts // ignore: cast_nullable_to_non_nullable
                      as int,
            retryBaseDelaySeconds: null == retryBaseDelaySeconds
                ? _value.retryBaseDelaySeconds
                : retryBaseDelaySeconds // ignore: cast_nullable_to_non_nullable
                      as int,
            retryMaxDelaySeconds: null == retryMaxDelaySeconds
                ? _value.retryMaxDelaySeconds
                : retryMaxDelaySeconds // ignore: cast_nullable_to_non_nullable
                      as int,
            dryRun: null == dryRun
                ? _value.dryRun
                : dryRun // ignore: cast_nullable_to_non_nullable
                      as bool,
            syncClients: null == syncClients
                ? _value.syncClients
                : syncClients // ignore: cast_nullable_to_non_nullable
                      as bool,
            syncPayments: null == syncPayments
                ? _value.syncPayments
                : syncPayments // ignore: cast_nullable_to_non_nullable
                      as bool,
            syncSubscriptions: null == syncSubscriptions
                ? _value.syncSubscriptions
                : syncSubscriptions // ignore: cast_nullable_to_non_nullable
                      as bool,
            syncServices: null == syncServices
                ? _value.syncServices
                : syncServices // ignore: cast_nullable_to_non_nullable
                      as bool,
            syncCorporateClients: null == syncCorporateClients
                ? _value.syncCorporateClients
                : syncCorporateClients // ignore: cast_nullable_to_non_nullable
                      as bool,
            syncEmployees: null == syncEmployees
                ? _value.syncEmployees
                : syncEmployees // ignore: cast_nullable_to_non_nullable
                      as bool,
            syncEquipment: null == syncEquipment
                ? _value.syncEquipment
                : syncEquipment // ignore: cast_nullable_to_non_nullable
                      as bool,
            allowClientUpdatesFrom1c: null == allowClientUpdatesFrom1c
                ? _value.allowClientUpdatesFrom1c
                : allowClientUpdatesFrom1c // ignore: cast_nullable_to_non_nullable
                      as bool,
            allowSubscriptionUpdatesFrom1c:
                null == allowSubscriptionUpdatesFrom1c
                ? _value.allowSubscriptionUpdatesFrom1c
                : allowSubscriptionUpdatesFrom1c // ignore: cast_nullable_to_non_nullable
                      as bool,
            allowEmployeeUpdatesFrom1c: null == allowEmployeeUpdatesFrom1c
                ? _value.allowEmployeeUpdatesFrom1c
                : allowEmployeeUpdatesFrom1c // ignore: cast_nullable_to_non_nullable
                      as bool,
            allowEquipmentUpdatesFrom1c: null == allowEquipmentUpdatesFrom1c
                ? _value.allowEquipmentUpdatesFrom1c
                : allowEquipmentUpdatesFrom1c // ignore: cast_nullable_to_non_nullable
                      as bool,
            servicePayloadMode: null == servicePayloadMode
                ? _value.servicePayloadMode
                : servicePayloadMode // ignore: cast_nullable_to_non_nullable
                      as String,
            paymentDocumentType: null == paymentDocumentType
                ? _value.paymentDocumentType
                : paymentDocumentType // ignore: cast_nullable_to_non_nullable
                      as String,
            paymentIncomingDocumentType: null == paymentIncomingDocumentType
                ? _value.paymentIncomingDocumentType
                : paymentIncomingDocumentType // ignore: cast_nullable_to_non_nullable
                      as String,
            subscriptionDocumentType: null == subscriptionDocumentType
                ? _value.subscriptionDocumentType
                : subscriptionDocumentType // ignore: cast_nullable_to_non_nullable
                      as String,
            serviceDocumentType: null == serviceDocumentType
                ? _value.serviceDocumentType
                : serviceDocumentType // ignore: cast_nullable_to_non_nullable
                      as String,
            queueRetentionDays: null == queueRetentionDays
                ? _value.queueRetentionDays
                : queueRetentionDays // ignore: cast_nullable_to_non_nullable
                      as int,
            logRetentionDays: null == logRetentionDays
                ? _value.logRetentionDays
                : logRetentionDays // ignore: cast_nullable_to_non_nullable
                      as int,
            asyncPollEnabled: null == asyncPollEnabled
                ? _value.asyncPollEnabled
                : asyncPollEnabled // ignore: cast_nullable_to_non_nullable
                      as bool,
            pollIntervalSeconds: null == pollIntervalSeconds
                ? _value.pollIntervalSeconds
                : pollIntervalSeconds // ignore: cast_nullable_to_non_nullable
                      as int,
            maxPollAttempts: null == maxPollAttempts
                ? _value.maxPollAttempts
                : maxPollAttempts // ignore: cast_nullable_to_non_nullable
                      as int,
            config: null == config
                ? _value.config
                : config // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>,
            lastAutoRunAt: freezed == lastAutoRunAt
                ? _value.lastAutoRunAt
                : lastAutoRunAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            lastAttemptAt: freezed == lastAttemptAt
                ? _value.lastAttemptAt
                : lastAttemptAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            lastSuccessAt: freezed == lastSuccessAt
                ? _value.lastSuccessAt
                : lastSuccessAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            lastError: freezed == lastError
                ? _value.lastError
                : lastError // ignore: cast_nullable_to_non_nullable
                      as String?,
            lastTestAt: freezed == lastTestAt
                ? _value.lastTestAt
                : lastTestAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            lastTestOk: freezed == lastTestOk
                ? _value.lastTestOk
                : lastTestOk // ignore: cast_nullable_to_non_nullable
                      as bool?,
            lastTestMessage: freezed == lastTestMessage
                ? _value.lastTestMessage
                : lastTestMessage // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$Integration1CSettingsImplCopyWith<$Res>
    implements $Integration1CSettingsCopyWith<$Res> {
  factory _$$Integration1CSettingsImplCopyWith(
    _$Integration1CSettingsImpl value,
    $Res Function(_$Integration1CSettingsImpl) then,
  ) = __$$Integration1CSettingsImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String name,
    String baseUrl,
    Integration1CAuthType authType,
    String? username,
    String? credentialEnvVar,
    bool hasCredentials,
    bool verifyTls,
    int timeoutSeconds,
    bool isActive,
    bool autoSyncEnabled,
    int syncIntervalMinutes,
    int batchSize,
    int maxAttempts,
    int retryBaseDelaySeconds,
    int retryMaxDelaySeconds,
    bool dryRun,
    bool syncClients,
    bool syncPayments,
    bool syncSubscriptions,
    bool syncServices,
    bool syncCorporateClients,
    bool syncEmployees,
    bool syncEquipment,
    bool allowClientUpdatesFrom1c,
    bool allowSubscriptionUpdatesFrom1c,
    bool allowEmployeeUpdatesFrom1c,
    bool allowEquipmentUpdatesFrom1c,
    String servicePayloadMode,
    String paymentDocumentType,
    String paymentIncomingDocumentType,
    String subscriptionDocumentType,
    String serviceDocumentType,
    int queueRetentionDays,
    int logRetentionDays,
    bool asyncPollEnabled,
    int pollIntervalSeconds,
    int maxPollAttempts,
    Map<String, dynamic> config,
    DateTime? lastAutoRunAt,
    DateTime? lastAttemptAt,
    DateTime? lastSuccessAt,
    String? lastError,
    DateTime? lastTestAt,
    bool? lastTestOk,
    String? lastTestMessage,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class __$$Integration1CSettingsImplCopyWithImpl<$Res>
    extends
        _$Integration1CSettingsCopyWithImpl<$Res, _$Integration1CSettingsImpl>
    implements _$$Integration1CSettingsImplCopyWith<$Res> {
  __$$Integration1CSettingsImplCopyWithImpl(
    _$Integration1CSettingsImpl _value,
    $Res Function(_$Integration1CSettingsImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Integration1CSettings
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? name = null,
    Object? baseUrl = null,
    Object? authType = null,
    Object? username = freezed,
    Object? credentialEnvVar = freezed,
    Object? hasCredentials = null,
    Object? verifyTls = null,
    Object? timeoutSeconds = null,
    Object? isActive = null,
    Object? autoSyncEnabled = null,
    Object? syncIntervalMinutes = null,
    Object? batchSize = null,
    Object? maxAttempts = null,
    Object? retryBaseDelaySeconds = null,
    Object? retryMaxDelaySeconds = null,
    Object? dryRun = null,
    Object? syncClients = null,
    Object? syncPayments = null,
    Object? syncSubscriptions = null,
    Object? syncServices = null,
    Object? syncCorporateClients = null,
    Object? syncEmployees = null,
    Object? syncEquipment = null,
    Object? allowClientUpdatesFrom1c = null,
    Object? allowSubscriptionUpdatesFrom1c = null,
    Object? allowEmployeeUpdatesFrom1c = null,
    Object? allowEquipmentUpdatesFrom1c = null,
    Object? servicePayloadMode = null,
    Object? paymentDocumentType = null,
    Object? paymentIncomingDocumentType = null,
    Object? subscriptionDocumentType = null,
    Object? serviceDocumentType = null,
    Object? queueRetentionDays = null,
    Object? logRetentionDays = null,
    Object? asyncPollEnabled = null,
    Object? pollIntervalSeconds = null,
    Object? maxPollAttempts = null,
    Object? config = null,
    Object? lastAutoRunAt = freezed,
    Object? lastAttemptAt = freezed,
    Object? lastSuccessAt = freezed,
    Object? lastError = freezed,
    Object? lastTestAt = freezed,
    Object? lastTestOk = freezed,
    Object? lastTestMessage = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$Integration1CSettingsImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        name: null == name
            ? _value.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        baseUrl: null == baseUrl
            ? _value.baseUrl
            : baseUrl // ignore: cast_nullable_to_non_nullable
                  as String,
        authType: null == authType
            ? _value.authType
            : authType // ignore: cast_nullable_to_non_nullable
                  as Integration1CAuthType,
        username: freezed == username
            ? _value.username
            : username // ignore: cast_nullable_to_non_nullable
                  as String?,
        credentialEnvVar: freezed == credentialEnvVar
            ? _value.credentialEnvVar
            : credentialEnvVar // ignore: cast_nullable_to_non_nullable
                  as String?,
        hasCredentials: null == hasCredentials
            ? _value.hasCredentials
            : hasCredentials // ignore: cast_nullable_to_non_nullable
                  as bool,
        verifyTls: null == verifyTls
            ? _value.verifyTls
            : verifyTls // ignore: cast_nullable_to_non_nullable
                  as bool,
        timeoutSeconds: null == timeoutSeconds
            ? _value.timeoutSeconds
            : timeoutSeconds // ignore: cast_nullable_to_non_nullable
                  as int,
        isActive: null == isActive
            ? _value.isActive
            : isActive // ignore: cast_nullable_to_non_nullable
                  as bool,
        autoSyncEnabled: null == autoSyncEnabled
            ? _value.autoSyncEnabled
            : autoSyncEnabled // ignore: cast_nullable_to_non_nullable
                  as bool,
        syncIntervalMinutes: null == syncIntervalMinutes
            ? _value.syncIntervalMinutes
            : syncIntervalMinutes // ignore: cast_nullable_to_non_nullable
                  as int,
        batchSize: null == batchSize
            ? _value.batchSize
            : batchSize // ignore: cast_nullable_to_non_nullable
                  as int,
        maxAttempts: null == maxAttempts
            ? _value.maxAttempts
            : maxAttempts // ignore: cast_nullable_to_non_nullable
                  as int,
        retryBaseDelaySeconds: null == retryBaseDelaySeconds
            ? _value.retryBaseDelaySeconds
            : retryBaseDelaySeconds // ignore: cast_nullable_to_non_nullable
                  as int,
        retryMaxDelaySeconds: null == retryMaxDelaySeconds
            ? _value.retryMaxDelaySeconds
            : retryMaxDelaySeconds // ignore: cast_nullable_to_non_nullable
                  as int,
        dryRun: null == dryRun
            ? _value.dryRun
            : dryRun // ignore: cast_nullable_to_non_nullable
                  as bool,
        syncClients: null == syncClients
            ? _value.syncClients
            : syncClients // ignore: cast_nullable_to_non_nullable
                  as bool,
        syncPayments: null == syncPayments
            ? _value.syncPayments
            : syncPayments // ignore: cast_nullable_to_non_nullable
                  as bool,
        syncSubscriptions: null == syncSubscriptions
            ? _value.syncSubscriptions
            : syncSubscriptions // ignore: cast_nullable_to_non_nullable
                  as bool,
        syncServices: null == syncServices
            ? _value.syncServices
            : syncServices // ignore: cast_nullable_to_non_nullable
                  as bool,
        syncCorporateClients: null == syncCorporateClients
            ? _value.syncCorporateClients
            : syncCorporateClients // ignore: cast_nullable_to_non_nullable
                  as bool,
        syncEmployees: null == syncEmployees
            ? _value.syncEmployees
            : syncEmployees // ignore: cast_nullable_to_non_nullable
                  as bool,
        syncEquipment: null == syncEquipment
            ? _value.syncEquipment
            : syncEquipment // ignore: cast_nullable_to_non_nullable
                  as bool,
        allowClientUpdatesFrom1c: null == allowClientUpdatesFrom1c
            ? _value.allowClientUpdatesFrom1c
            : allowClientUpdatesFrom1c // ignore: cast_nullable_to_non_nullable
                  as bool,
        allowSubscriptionUpdatesFrom1c: null == allowSubscriptionUpdatesFrom1c
            ? _value.allowSubscriptionUpdatesFrom1c
            : allowSubscriptionUpdatesFrom1c // ignore: cast_nullable_to_non_nullable
                  as bool,
        allowEmployeeUpdatesFrom1c: null == allowEmployeeUpdatesFrom1c
            ? _value.allowEmployeeUpdatesFrom1c
            : allowEmployeeUpdatesFrom1c // ignore: cast_nullable_to_non_nullable
                  as bool,
        allowEquipmentUpdatesFrom1c: null == allowEquipmentUpdatesFrom1c
            ? _value.allowEquipmentUpdatesFrom1c
            : allowEquipmentUpdatesFrom1c // ignore: cast_nullable_to_non_nullable
                  as bool,
        servicePayloadMode: null == servicePayloadMode
            ? _value.servicePayloadMode
            : servicePayloadMode // ignore: cast_nullable_to_non_nullable
                  as String,
        paymentDocumentType: null == paymentDocumentType
            ? _value.paymentDocumentType
            : paymentDocumentType // ignore: cast_nullable_to_non_nullable
                  as String,
        paymentIncomingDocumentType: null == paymentIncomingDocumentType
            ? _value.paymentIncomingDocumentType
            : paymentIncomingDocumentType // ignore: cast_nullable_to_non_nullable
                  as String,
        subscriptionDocumentType: null == subscriptionDocumentType
            ? _value.subscriptionDocumentType
            : subscriptionDocumentType // ignore: cast_nullable_to_non_nullable
                  as String,
        serviceDocumentType: null == serviceDocumentType
            ? _value.serviceDocumentType
            : serviceDocumentType // ignore: cast_nullable_to_non_nullable
                  as String,
        queueRetentionDays: null == queueRetentionDays
            ? _value.queueRetentionDays
            : queueRetentionDays // ignore: cast_nullable_to_non_nullable
                  as int,
        logRetentionDays: null == logRetentionDays
            ? _value.logRetentionDays
            : logRetentionDays // ignore: cast_nullable_to_non_nullable
                  as int,
        asyncPollEnabled: null == asyncPollEnabled
            ? _value.asyncPollEnabled
            : asyncPollEnabled // ignore: cast_nullable_to_non_nullable
                  as bool,
        pollIntervalSeconds: null == pollIntervalSeconds
            ? _value.pollIntervalSeconds
            : pollIntervalSeconds // ignore: cast_nullable_to_non_nullable
                  as int,
        maxPollAttempts: null == maxPollAttempts
            ? _value.maxPollAttempts
            : maxPollAttempts // ignore: cast_nullable_to_non_nullable
                  as int,
        config: null == config
            ? _value._config
            : config // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
        lastAutoRunAt: freezed == lastAutoRunAt
            ? _value.lastAutoRunAt
            : lastAutoRunAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        lastAttemptAt: freezed == lastAttemptAt
            ? _value.lastAttemptAt
            : lastAttemptAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        lastSuccessAt: freezed == lastSuccessAt
            ? _value.lastSuccessAt
            : lastSuccessAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        lastError: freezed == lastError
            ? _value.lastError
            : lastError // ignore: cast_nullable_to_non_nullable
                  as String?,
        lastTestAt: freezed == lastTestAt
            ? _value.lastTestAt
            : lastTestAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        lastTestOk: freezed == lastTestOk
            ? _value.lastTestOk
            : lastTestOk // ignore: cast_nullable_to_non_nullable
                  as bool?,
        lastTestMessage: freezed == lastTestMessage
            ? _value.lastTestMessage
            : lastTestMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$Integration1CSettingsImpl implements _Integration1CSettings {
  const _$Integration1CSettingsImpl({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.authType,
    this.username,
    this.credentialEnvVar,
    this.hasCredentials = false,
    this.verifyTls = true,
    this.timeoutSeconds = 30,
    this.isActive = false,
    this.autoSyncEnabled = false,
    this.syncIntervalMinutes = 5,
    this.batchSize = 20,
    this.maxAttempts = 5,
    this.retryBaseDelaySeconds = 60,
    this.retryMaxDelaySeconds = 3600,
    this.dryRun = false,
    this.syncClients = true,
    this.syncPayments = true,
    this.syncSubscriptions = true,
    this.syncServices = true,
    this.syncCorporateClients = false,
    this.syncEmployees = false,
    this.syncEquipment = false,
    this.allowClientUpdatesFrom1c = false,
    this.allowSubscriptionUpdatesFrom1c = false,
    this.allowEmployeeUpdatesFrom1c = false,
    this.allowEquipmentUpdatesFrom1c = false,
    this.servicePayloadMode = 'visit',
    this.paymentDocumentType = 'ПоступлениеНаличных',
    this.paymentIncomingDocumentType = 'ПоступлениеНаРасчетныйСчет',
    this.subscriptionDocumentType = 'РеализацияТоваровУслуг',
    this.serviceDocumentType = 'РеализацияТоваровУслуг',
    this.queueRetentionDays = 180,
    this.logRetentionDays = 180,
    this.asyncPollEnabled = true,
    this.pollIntervalSeconds = 30,
    this.maxPollAttempts = 40,
    final Map<String, dynamic> config = const <String, dynamic>{},
    this.lastAutoRunAt,
    this.lastAttemptAt,
    this.lastSuccessAt,
    this.lastError,
    this.lastTestAt,
    this.lastTestOk,
    this.lastTestMessage,
    this.createdAt,
    this.updatedAt,
  }) : _config = config;

  factory _$Integration1CSettingsImpl.fromJson(Map<String, dynamic> json) =>
      _$$Integration1CSettingsImplFromJson(json);

  @override
  final String id;
  @override
  final String name;
  @override
  final String baseUrl;
  @override
  final Integration1CAuthType authType;
  @override
  final String? username;
  @override
  final String? credentialEnvVar;
  @override
  @JsonKey()
  final bool hasCredentials;
  @override
  @JsonKey()
  final bool verifyTls;
  @override
  @JsonKey()
  final int timeoutSeconds;
  @override
  @JsonKey()
  final bool isActive;
  @override
  @JsonKey()
  final bool autoSyncEnabled;
  @override
  @JsonKey()
  final int syncIntervalMinutes;
  @override
  @JsonKey()
  final int batchSize;
  @override
  @JsonKey()
  final int maxAttempts;
  @override
  @JsonKey()
  final int retryBaseDelaySeconds;
  @override
  @JsonKey()
  final int retryMaxDelaySeconds;
  @override
  @JsonKey()
  final bool dryRun;
  @override
  @JsonKey()
  final bool syncClients;
  @override
  @JsonKey()
  final bool syncPayments;
  @override
  @JsonKey()
  final bool syncSubscriptions;
  @override
  @JsonKey()
  final bool syncServices;
  @override
  @JsonKey()
  final bool syncCorporateClients;
  @override
  @JsonKey()
  final bool syncEmployees;
  @override
  @JsonKey()
  final bool syncEquipment;
  @override
  @JsonKey()
  final bool allowClientUpdatesFrom1c;
  @override
  @JsonKey()
  final bool allowSubscriptionUpdatesFrom1c;
  @override
  @JsonKey()
  final bool allowEmployeeUpdatesFrom1c;
  @override
  @JsonKey()
  final bool allowEquipmentUpdatesFrom1c;
  @override
  @JsonKey()
  final String servicePayloadMode;
  @override
  @JsonKey()
  final String paymentDocumentType;
  @override
  @JsonKey()
  final String paymentIncomingDocumentType;
  @override
  @JsonKey()
  final String subscriptionDocumentType;
  @override
  @JsonKey()
  final String serviceDocumentType;
  @override
  @JsonKey()
  final int queueRetentionDays;
  @override
  @JsonKey()
  final int logRetentionDays;
  @override
  @JsonKey()
  final bool asyncPollEnabled;
  @override
  @JsonKey()
  final int pollIntervalSeconds;
  @override
  @JsonKey()
  final int maxPollAttempts;
  final Map<String, dynamic> _config;
  @override
  @JsonKey()
  Map<String, dynamic> get config {
    if (_config is EqualUnmodifiableMapView) return _config;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_config);
  }

  @override
  final DateTime? lastAutoRunAt;
  @override
  final DateTime? lastAttemptAt;
  @override
  final DateTime? lastSuccessAt;
  @override
  final String? lastError;
  @override
  final DateTime? lastTestAt;
  @override
  final bool? lastTestOk;
  @override
  final String? lastTestMessage;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'Integration1CSettings(id: $id, name: $name, baseUrl: $baseUrl, authType: $authType, username: $username, credentialEnvVar: $credentialEnvVar, hasCredentials: $hasCredentials, verifyTls: $verifyTls, timeoutSeconds: $timeoutSeconds, isActive: $isActive, autoSyncEnabled: $autoSyncEnabled, syncIntervalMinutes: $syncIntervalMinutes, batchSize: $batchSize, maxAttempts: $maxAttempts, retryBaseDelaySeconds: $retryBaseDelaySeconds, retryMaxDelaySeconds: $retryMaxDelaySeconds, dryRun: $dryRun, syncClients: $syncClients, syncPayments: $syncPayments, syncSubscriptions: $syncSubscriptions, syncServices: $syncServices, syncCorporateClients: $syncCorporateClients, syncEmployees: $syncEmployees, syncEquipment: $syncEquipment, allowClientUpdatesFrom1c: $allowClientUpdatesFrom1c, allowSubscriptionUpdatesFrom1c: $allowSubscriptionUpdatesFrom1c, allowEmployeeUpdatesFrom1c: $allowEmployeeUpdatesFrom1c, allowEquipmentUpdatesFrom1c: $allowEquipmentUpdatesFrom1c, servicePayloadMode: $servicePayloadMode, paymentDocumentType: $paymentDocumentType, paymentIncomingDocumentType: $paymentIncomingDocumentType, subscriptionDocumentType: $subscriptionDocumentType, serviceDocumentType: $serviceDocumentType, queueRetentionDays: $queueRetentionDays, logRetentionDays: $logRetentionDays, asyncPollEnabled: $asyncPollEnabled, pollIntervalSeconds: $pollIntervalSeconds, maxPollAttempts: $maxPollAttempts, config: $config, lastAutoRunAt: $lastAutoRunAt, lastAttemptAt: $lastAttemptAt, lastSuccessAt: $lastSuccessAt, lastError: $lastError, lastTestAt: $lastTestAt, lastTestOk: $lastTestOk, lastTestMessage: $lastTestMessage, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$Integration1CSettingsImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.baseUrl, baseUrl) || other.baseUrl == baseUrl) &&
            (identical(other.authType, authType) ||
                other.authType == authType) &&
            (identical(other.username, username) ||
                other.username == username) &&
            (identical(other.credentialEnvVar, credentialEnvVar) ||
                other.credentialEnvVar == credentialEnvVar) &&
            (identical(other.hasCredentials, hasCredentials) ||
                other.hasCredentials == hasCredentials) &&
            (identical(other.verifyTls, verifyTls) ||
                other.verifyTls == verifyTls) &&
            (identical(other.timeoutSeconds, timeoutSeconds) ||
                other.timeoutSeconds == timeoutSeconds) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
            (identical(other.autoSyncEnabled, autoSyncEnabled) ||
                other.autoSyncEnabled == autoSyncEnabled) &&
            (identical(other.syncIntervalMinutes, syncIntervalMinutes) ||
                other.syncIntervalMinutes == syncIntervalMinutes) &&
            (identical(other.batchSize, batchSize) ||
                other.batchSize == batchSize) &&
            (identical(other.maxAttempts, maxAttempts) ||
                other.maxAttempts == maxAttempts) &&
            (identical(other.retryBaseDelaySeconds, retryBaseDelaySeconds) ||
                other.retryBaseDelaySeconds == retryBaseDelaySeconds) &&
            (identical(other.retryMaxDelaySeconds, retryMaxDelaySeconds) ||
                other.retryMaxDelaySeconds == retryMaxDelaySeconds) &&
            (identical(other.dryRun, dryRun) || other.dryRun == dryRun) &&
            (identical(other.syncClients, syncClients) ||
                other.syncClients == syncClients) &&
            (identical(other.syncPayments, syncPayments) ||
                other.syncPayments == syncPayments) &&
            (identical(other.syncSubscriptions, syncSubscriptions) ||
                other.syncSubscriptions == syncSubscriptions) &&
            (identical(other.syncServices, syncServices) ||
                other.syncServices == syncServices) &&
            (identical(other.syncCorporateClients, syncCorporateClients) ||
                other.syncCorporateClients == syncCorporateClients) &&
            (identical(other.syncEmployees, syncEmployees) ||
                other.syncEmployees == syncEmployees) &&
            (identical(other.syncEquipment, syncEquipment) ||
                other.syncEquipment == syncEquipment) &&
            (identical(
                  other.allowClientUpdatesFrom1c,
                  allowClientUpdatesFrom1c,
                ) ||
                other.allowClientUpdatesFrom1c == allowClientUpdatesFrom1c) &&
            (identical(
                  other.allowSubscriptionUpdatesFrom1c,
                  allowSubscriptionUpdatesFrom1c,
                ) ||
                other.allowSubscriptionUpdatesFrom1c ==
                    allowSubscriptionUpdatesFrom1c) &&
            (identical(
                  other.allowEmployeeUpdatesFrom1c,
                  allowEmployeeUpdatesFrom1c,
                ) ||
                other.allowEmployeeUpdatesFrom1c ==
                    allowEmployeeUpdatesFrom1c) &&
            (identical(
                  other.allowEquipmentUpdatesFrom1c,
                  allowEquipmentUpdatesFrom1c,
                ) ||
                other.allowEquipmentUpdatesFrom1c ==
                    allowEquipmentUpdatesFrom1c) &&
            (identical(other.servicePayloadMode, servicePayloadMode) ||
                other.servicePayloadMode == servicePayloadMode) &&
            (identical(other.paymentDocumentType, paymentDocumentType) ||
                other.paymentDocumentType == paymentDocumentType) &&
            (identical(
                  other.paymentIncomingDocumentType,
                  paymentIncomingDocumentType,
                ) ||
                other.paymentIncomingDocumentType ==
                    paymentIncomingDocumentType) &&
            (identical(
                  other.subscriptionDocumentType,
                  subscriptionDocumentType,
                ) ||
                other.subscriptionDocumentType == subscriptionDocumentType) &&
            (identical(other.serviceDocumentType, serviceDocumentType) ||
                other.serviceDocumentType == serviceDocumentType) &&
            (identical(other.queueRetentionDays, queueRetentionDays) ||
                other.queueRetentionDays == queueRetentionDays) &&
            (identical(other.logRetentionDays, logRetentionDays) ||
                other.logRetentionDays == logRetentionDays) &&
            (identical(other.asyncPollEnabled, asyncPollEnabled) ||
                other.asyncPollEnabled == asyncPollEnabled) &&
            (identical(other.pollIntervalSeconds, pollIntervalSeconds) ||
                other.pollIntervalSeconds == pollIntervalSeconds) &&
            (identical(other.maxPollAttempts, maxPollAttempts) ||
                other.maxPollAttempts == maxPollAttempts) &&
            const DeepCollectionEquality().equals(other._config, _config) &&
            (identical(other.lastAutoRunAt, lastAutoRunAt) ||
                other.lastAutoRunAt == lastAutoRunAt) &&
            (identical(other.lastAttemptAt, lastAttemptAt) ||
                other.lastAttemptAt == lastAttemptAt) &&
            (identical(other.lastSuccessAt, lastSuccessAt) ||
                other.lastSuccessAt == lastSuccessAt) &&
            (identical(other.lastError, lastError) ||
                other.lastError == lastError) &&
            (identical(other.lastTestAt, lastTestAt) ||
                other.lastTestAt == lastTestAt) &&
            (identical(other.lastTestOk, lastTestOk) ||
                other.lastTestOk == lastTestOk) &&
            (identical(other.lastTestMessage, lastTestMessage) ||
                other.lastTestMessage == lastTestMessage) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    id,
    name,
    baseUrl,
    authType,
    username,
    credentialEnvVar,
    hasCredentials,
    verifyTls,
    timeoutSeconds,
    isActive,
    autoSyncEnabled,
    syncIntervalMinutes,
    batchSize,
    maxAttempts,
    retryBaseDelaySeconds,
    retryMaxDelaySeconds,
    dryRun,
    syncClients,
    syncPayments,
    syncSubscriptions,
    syncServices,
    syncCorporateClients,
    syncEmployees,
    syncEquipment,
    allowClientUpdatesFrom1c,
    allowSubscriptionUpdatesFrom1c,
    allowEmployeeUpdatesFrom1c,
    allowEquipmentUpdatesFrom1c,
    servicePayloadMode,
    paymentDocumentType,
    paymentIncomingDocumentType,
    subscriptionDocumentType,
    serviceDocumentType,
    queueRetentionDays,
    logRetentionDays,
    asyncPollEnabled,
    pollIntervalSeconds,
    maxPollAttempts,
    const DeepCollectionEquality().hash(_config),
    lastAutoRunAt,
    lastAttemptAt,
    lastSuccessAt,
    lastError,
    lastTestAt,
    lastTestOk,
    lastTestMessage,
    createdAt,
    updatedAt,
  ]);

  /// Create a copy of Integration1CSettings
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$Integration1CSettingsImplCopyWith<_$Integration1CSettingsImpl>
  get copyWith =>
      __$$Integration1CSettingsImplCopyWithImpl<_$Integration1CSettingsImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$Integration1CSettingsImplToJson(this);
  }
}

abstract class _Integration1CSettings implements Integration1CSettings {
  const factory _Integration1CSettings({
    required final String id,
    required final String name,
    required final String baseUrl,
    required final Integration1CAuthType authType,
    final String? username,
    final String? credentialEnvVar,
    final bool hasCredentials,
    final bool verifyTls,
    final int timeoutSeconds,
    final bool isActive,
    final bool autoSyncEnabled,
    final int syncIntervalMinutes,
    final int batchSize,
    final int maxAttempts,
    final int retryBaseDelaySeconds,
    final int retryMaxDelaySeconds,
    final bool dryRun,
    final bool syncClients,
    final bool syncPayments,
    final bool syncSubscriptions,
    final bool syncServices,
    final bool syncCorporateClients,
    final bool syncEmployees,
    final bool syncEquipment,
    final bool allowClientUpdatesFrom1c,
    final bool allowSubscriptionUpdatesFrom1c,
    final bool allowEmployeeUpdatesFrom1c,
    final bool allowEquipmentUpdatesFrom1c,
    final String servicePayloadMode,
    final String paymentDocumentType,
    final String paymentIncomingDocumentType,
    final String subscriptionDocumentType,
    final String serviceDocumentType,
    final int queueRetentionDays,
    final int logRetentionDays,
    final bool asyncPollEnabled,
    final int pollIntervalSeconds,
    final int maxPollAttempts,
    final Map<String, dynamic> config,
    final DateTime? lastAutoRunAt,
    final DateTime? lastAttemptAt,
    final DateTime? lastSuccessAt,
    final String? lastError,
    final DateTime? lastTestAt,
    final bool? lastTestOk,
    final String? lastTestMessage,
    final DateTime? createdAt,
    final DateTime? updatedAt,
  }) = _$Integration1CSettingsImpl;

  factory _Integration1CSettings.fromJson(Map<String, dynamic> json) =
      _$Integration1CSettingsImpl.fromJson;

  @override
  String get id;
  @override
  String get name;
  @override
  String get baseUrl;
  @override
  Integration1CAuthType get authType;
  @override
  String? get username;
  @override
  String? get credentialEnvVar;
  @override
  bool get hasCredentials;
  @override
  bool get verifyTls;
  @override
  int get timeoutSeconds;
  @override
  bool get isActive;
  @override
  bool get autoSyncEnabled;
  @override
  int get syncIntervalMinutes;
  @override
  int get batchSize;
  @override
  int get maxAttempts;
  @override
  int get retryBaseDelaySeconds;
  @override
  int get retryMaxDelaySeconds;
  @override
  bool get dryRun;
  @override
  bool get syncClients;
  @override
  bool get syncPayments;
  @override
  bool get syncSubscriptions;
  @override
  bool get syncServices;
  @override
  bool get syncCorporateClients;
  @override
  bool get syncEmployees;
  @override
  bool get syncEquipment;
  @override
  bool get allowClientUpdatesFrom1c;
  @override
  bool get allowSubscriptionUpdatesFrom1c;
  @override
  bool get allowEmployeeUpdatesFrom1c;
  @override
  bool get allowEquipmentUpdatesFrom1c;
  @override
  String get servicePayloadMode;
  @override
  String get paymentDocumentType;
  @override
  String get paymentIncomingDocumentType;
  @override
  String get subscriptionDocumentType;
  @override
  String get serviceDocumentType;
  @override
  int get queueRetentionDays;
  @override
  int get logRetentionDays;
  @override
  bool get asyncPollEnabled;
  @override
  int get pollIntervalSeconds;
  @override
  int get maxPollAttempts;
  @override
  Map<String, dynamic> get config;
  @override
  DateTime? get lastAutoRunAt;
  @override
  DateTime? get lastAttemptAt;
  @override
  DateTime? get lastSuccessAt;
  @override
  String? get lastError;
  @override
  DateTime? get lastTestAt;
  @override
  bool? get lastTestOk;
  @override
  String? get lastTestMessage;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;

  /// Create a copy of Integration1CSettings
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$Integration1CSettingsImplCopyWith<_$Integration1CSettingsImpl>
  get copyWith => throw _privateConstructorUsedError;
}

Integration1CQueueItem _$Integration1CQueueItemFromJson(
  Map<String, dynamic> json,
) {
  return _Integration1CQueueItem.fromJson(json);
}

/// @nodoc
mixin _$Integration1CQueueItem {
  String get id => throw _privateConstructorUsedError;
  String get profileId => throw _privateConstructorUsedError;
  Integration1CDirection get direction => throw _privateConstructorUsedError;
  Integration1CEntityType get entityType => throw _privateConstructorUsedError;
  String? get entityId => throw _privateConstructorUsedError;
  String? get externalId => throw _privateConstructorUsedError;
  Integration1COperation get operation => throw _privateConstructorUsedError;
  int get entityVersion => throw _privateConstructorUsedError;
  String get idempotencyKey => throw _privateConstructorUsedError;
  Map<String, dynamic> get payload => throw _privateConstructorUsedError;
  Integration1CQueueStatus get status => throw _privateConstructorUsedError;
  int get attemptCount => throw _privateConstructorUsedError;
  int get pollAttemptCount => throw _privateConstructorUsedError;
  DateTime? get nextRetryAt => throw _privateConstructorUsedError;
  String? get lastError => throw _privateConstructorUsedError;
  int? get lastHttpStatus => throw _privateConstructorUsedError;
  Map<String, dynamic>? get response => throw _privateConstructorUsedError;
  String? get correlationId => throw _privateConstructorUsedError;
  String? get externalOperationId => throw _privateConstructorUsedError;
  String get origin => throw _privateConstructorUsedError;
  DateTime? get leaseUntil => throw _privateConstructorUsedError;
  DateTime? get processingStartedAt => throw _privateConstructorUsedError;
  DateTime? get sentAt => throw _privateConstructorUsedError;
  DateTime? get confirmedAt => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;
  DateTime? get archivedAt => throw _privateConstructorUsedError;

  /// Serializes this Integration1CQueueItem to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Integration1CQueueItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $Integration1CQueueItemCopyWith<Integration1CQueueItem> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $Integration1CQueueItemCopyWith<$Res> {
  factory $Integration1CQueueItemCopyWith(
    Integration1CQueueItem value,
    $Res Function(Integration1CQueueItem) then,
  ) = _$Integration1CQueueItemCopyWithImpl<$Res, Integration1CQueueItem>;
  @useResult
  $Res call({
    String id,
    String profileId,
    Integration1CDirection direction,
    Integration1CEntityType entityType,
    String? entityId,
    String? externalId,
    Integration1COperation operation,
    int entityVersion,
    String idempotencyKey,
    Map<String, dynamic> payload,
    Integration1CQueueStatus status,
    int attemptCount,
    int pollAttemptCount,
    DateTime? nextRetryAt,
    String? lastError,
    int? lastHttpStatus,
    Map<String, dynamic>? response,
    String? correlationId,
    String? externalOperationId,
    String origin,
    DateTime? leaseUntil,
    DateTime? processingStartedAt,
    DateTime? sentAt,
    DateTime? confirmedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? archivedAt,
  });
}

/// @nodoc
class _$Integration1CQueueItemCopyWithImpl<
  $Res,
  $Val extends Integration1CQueueItem
>
    implements $Integration1CQueueItemCopyWith<$Res> {
  _$Integration1CQueueItemCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Integration1CQueueItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? profileId = null,
    Object? direction = null,
    Object? entityType = null,
    Object? entityId = freezed,
    Object? externalId = freezed,
    Object? operation = null,
    Object? entityVersion = null,
    Object? idempotencyKey = null,
    Object? payload = null,
    Object? status = null,
    Object? attemptCount = null,
    Object? pollAttemptCount = null,
    Object? nextRetryAt = freezed,
    Object? lastError = freezed,
    Object? lastHttpStatus = freezed,
    Object? response = freezed,
    Object? correlationId = freezed,
    Object? externalOperationId = freezed,
    Object? origin = null,
    Object? leaseUntil = freezed,
    Object? processingStartedAt = freezed,
    Object? sentAt = freezed,
    Object? confirmedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? archivedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            profileId: null == profileId
                ? _value.profileId
                : profileId // ignore: cast_nullable_to_non_nullable
                      as String,
            direction: null == direction
                ? _value.direction
                : direction // ignore: cast_nullable_to_non_nullable
                      as Integration1CDirection,
            entityType: null == entityType
                ? _value.entityType
                : entityType // ignore: cast_nullable_to_non_nullable
                      as Integration1CEntityType,
            entityId: freezed == entityId
                ? _value.entityId
                : entityId // ignore: cast_nullable_to_non_nullable
                      as String?,
            externalId: freezed == externalId
                ? _value.externalId
                : externalId // ignore: cast_nullable_to_non_nullable
                      as String?,
            operation: null == operation
                ? _value.operation
                : operation // ignore: cast_nullable_to_non_nullable
                      as Integration1COperation,
            entityVersion: null == entityVersion
                ? _value.entityVersion
                : entityVersion // ignore: cast_nullable_to_non_nullable
                      as int,
            idempotencyKey: null == idempotencyKey
                ? _value.idempotencyKey
                : idempotencyKey // ignore: cast_nullable_to_non_nullable
                      as String,
            payload: null == payload
                ? _value.payload
                : payload // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as Integration1CQueueStatus,
            attemptCount: null == attemptCount
                ? _value.attemptCount
                : attemptCount // ignore: cast_nullable_to_non_nullable
                      as int,
            pollAttemptCount: null == pollAttemptCount
                ? _value.pollAttemptCount
                : pollAttemptCount // ignore: cast_nullable_to_non_nullable
                      as int,
            nextRetryAt: freezed == nextRetryAt
                ? _value.nextRetryAt
                : nextRetryAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            lastError: freezed == lastError
                ? _value.lastError
                : lastError // ignore: cast_nullable_to_non_nullable
                      as String?,
            lastHttpStatus: freezed == lastHttpStatus
                ? _value.lastHttpStatus
                : lastHttpStatus // ignore: cast_nullable_to_non_nullable
                      as int?,
            response: freezed == response
                ? _value.response
                : response // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>?,
            correlationId: freezed == correlationId
                ? _value.correlationId
                : correlationId // ignore: cast_nullable_to_non_nullable
                      as String?,
            externalOperationId: freezed == externalOperationId
                ? _value.externalOperationId
                : externalOperationId // ignore: cast_nullable_to_non_nullable
                      as String?,
            origin: null == origin
                ? _value.origin
                : origin // ignore: cast_nullable_to_non_nullable
                      as String,
            leaseUntil: freezed == leaseUntil
                ? _value.leaseUntil
                : leaseUntil // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            processingStartedAt: freezed == processingStartedAt
                ? _value.processingStartedAt
                : processingStartedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            sentAt: freezed == sentAt
                ? _value.sentAt
                : sentAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            confirmedAt: freezed == confirmedAt
                ? _value.confirmedAt
                : confirmedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            archivedAt: freezed == archivedAt
                ? _value.archivedAt
                : archivedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$Integration1CQueueItemImplCopyWith<$Res>
    implements $Integration1CQueueItemCopyWith<$Res> {
  factory _$$Integration1CQueueItemImplCopyWith(
    _$Integration1CQueueItemImpl value,
    $Res Function(_$Integration1CQueueItemImpl) then,
  ) = __$$Integration1CQueueItemImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String profileId,
    Integration1CDirection direction,
    Integration1CEntityType entityType,
    String? entityId,
    String? externalId,
    Integration1COperation operation,
    int entityVersion,
    String idempotencyKey,
    Map<String, dynamic> payload,
    Integration1CQueueStatus status,
    int attemptCount,
    int pollAttemptCount,
    DateTime? nextRetryAt,
    String? lastError,
    int? lastHttpStatus,
    Map<String, dynamic>? response,
    String? correlationId,
    String? externalOperationId,
    String origin,
    DateTime? leaseUntil,
    DateTime? processingStartedAt,
    DateTime? sentAt,
    DateTime? confirmedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? archivedAt,
  });
}

/// @nodoc
class __$$Integration1CQueueItemImplCopyWithImpl<$Res>
    extends
        _$Integration1CQueueItemCopyWithImpl<$Res, _$Integration1CQueueItemImpl>
    implements _$$Integration1CQueueItemImplCopyWith<$Res> {
  __$$Integration1CQueueItemImplCopyWithImpl(
    _$Integration1CQueueItemImpl _value,
    $Res Function(_$Integration1CQueueItemImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Integration1CQueueItem
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? profileId = null,
    Object? direction = null,
    Object? entityType = null,
    Object? entityId = freezed,
    Object? externalId = freezed,
    Object? operation = null,
    Object? entityVersion = null,
    Object? idempotencyKey = null,
    Object? payload = null,
    Object? status = null,
    Object? attemptCount = null,
    Object? pollAttemptCount = null,
    Object? nextRetryAt = freezed,
    Object? lastError = freezed,
    Object? lastHttpStatus = freezed,
    Object? response = freezed,
    Object? correlationId = freezed,
    Object? externalOperationId = freezed,
    Object? origin = null,
    Object? leaseUntil = freezed,
    Object? processingStartedAt = freezed,
    Object? sentAt = freezed,
    Object? confirmedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
    Object? archivedAt = freezed,
  }) {
    return _then(
      _$Integration1CQueueItemImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        profileId: null == profileId
            ? _value.profileId
            : profileId // ignore: cast_nullable_to_non_nullable
                  as String,
        direction: null == direction
            ? _value.direction
            : direction // ignore: cast_nullable_to_non_nullable
                  as Integration1CDirection,
        entityType: null == entityType
            ? _value.entityType
            : entityType // ignore: cast_nullable_to_non_nullable
                  as Integration1CEntityType,
        entityId: freezed == entityId
            ? _value.entityId
            : entityId // ignore: cast_nullable_to_non_nullable
                  as String?,
        externalId: freezed == externalId
            ? _value.externalId
            : externalId // ignore: cast_nullable_to_non_nullable
                  as String?,
        operation: null == operation
            ? _value.operation
            : operation // ignore: cast_nullable_to_non_nullable
                  as Integration1COperation,
        entityVersion: null == entityVersion
            ? _value.entityVersion
            : entityVersion // ignore: cast_nullable_to_non_nullable
                  as int,
        idempotencyKey: null == idempotencyKey
            ? _value.idempotencyKey
            : idempotencyKey // ignore: cast_nullable_to_non_nullable
                  as String,
        payload: null == payload
            ? _value._payload
            : payload // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as Integration1CQueueStatus,
        attemptCount: null == attemptCount
            ? _value.attemptCount
            : attemptCount // ignore: cast_nullable_to_non_nullable
                  as int,
        pollAttemptCount: null == pollAttemptCount
            ? _value.pollAttemptCount
            : pollAttemptCount // ignore: cast_nullable_to_non_nullable
                  as int,
        nextRetryAt: freezed == nextRetryAt
            ? _value.nextRetryAt
            : nextRetryAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        lastError: freezed == lastError
            ? _value.lastError
            : lastError // ignore: cast_nullable_to_non_nullable
                  as String?,
        lastHttpStatus: freezed == lastHttpStatus
            ? _value.lastHttpStatus
            : lastHttpStatus // ignore: cast_nullable_to_non_nullable
                  as int?,
        response: freezed == response
            ? _value._response
            : response // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>?,
        correlationId: freezed == correlationId
            ? _value.correlationId
            : correlationId // ignore: cast_nullable_to_non_nullable
                  as String?,
        externalOperationId: freezed == externalOperationId
            ? _value.externalOperationId
            : externalOperationId // ignore: cast_nullable_to_non_nullable
                  as String?,
        origin: null == origin
            ? _value.origin
            : origin // ignore: cast_nullable_to_non_nullable
                  as String,
        leaseUntil: freezed == leaseUntil
            ? _value.leaseUntil
            : leaseUntil // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        processingStartedAt: freezed == processingStartedAt
            ? _value.processingStartedAt
            : processingStartedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        sentAt: freezed == sentAt
            ? _value.sentAt
            : sentAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        confirmedAt: freezed == confirmedAt
            ? _value.confirmedAt
            : confirmedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        archivedAt: freezed == archivedAt
            ? _value.archivedAt
            : archivedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$Integration1CQueueItemImpl implements _Integration1CQueueItem {
  const _$Integration1CQueueItemImpl({
    required this.id,
    required this.profileId,
    required this.direction,
    required this.entityType,
    this.entityId,
    this.externalId,
    required this.operation,
    required this.entityVersion,
    required this.idempotencyKey,
    required final Map<String, dynamic> payload,
    required this.status,
    this.attemptCount = 0,
    this.pollAttemptCount = 0,
    this.nextRetryAt,
    this.lastError,
    this.lastHttpStatus,
    final Map<String, dynamic>? response,
    this.correlationId,
    this.externalOperationId,
    this.origin = 'fitman',
    this.leaseUntil,
    this.processingStartedAt,
    this.sentAt,
    this.confirmedAt,
    this.createdAt,
    this.updatedAt,
    this.archivedAt,
  }) : _payload = payload,
       _response = response;

  factory _$Integration1CQueueItemImpl.fromJson(Map<String, dynamic> json) =>
      _$$Integration1CQueueItemImplFromJson(json);

  @override
  final String id;
  @override
  final String profileId;
  @override
  final Integration1CDirection direction;
  @override
  final Integration1CEntityType entityType;
  @override
  final String? entityId;
  @override
  final String? externalId;
  @override
  final Integration1COperation operation;
  @override
  final int entityVersion;
  @override
  final String idempotencyKey;
  final Map<String, dynamic> _payload;
  @override
  Map<String, dynamic> get payload {
    if (_payload is EqualUnmodifiableMapView) return _payload;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(_payload);
  }

  @override
  final Integration1CQueueStatus status;
  @override
  @JsonKey()
  final int attemptCount;
  @override
  @JsonKey()
  final int pollAttemptCount;
  @override
  final DateTime? nextRetryAt;
  @override
  final String? lastError;
  @override
  final int? lastHttpStatus;
  final Map<String, dynamic>? _response;
  @override
  Map<String, dynamic>? get response {
    final value = _response;
    if (value == null) return null;
    if (_response is EqualUnmodifiableMapView) return _response;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  final String? correlationId;
  @override
  final String? externalOperationId;
  @override
  @JsonKey()
  final String origin;
  @override
  final DateTime? leaseUntil;
  @override
  final DateTime? processingStartedAt;
  @override
  final DateTime? sentAt;
  @override
  final DateTime? confirmedAt;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;
  @override
  final DateTime? archivedAt;

  @override
  String toString() {
    return 'Integration1CQueueItem(id: $id, profileId: $profileId, direction: $direction, entityType: $entityType, entityId: $entityId, externalId: $externalId, operation: $operation, entityVersion: $entityVersion, idempotencyKey: $idempotencyKey, payload: $payload, status: $status, attemptCount: $attemptCount, pollAttemptCount: $pollAttemptCount, nextRetryAt: $nextRetryAt, lastError: $lastError, lastHttpStatus: $lastHttpStatus, response: $response, correlationId: $correlationId, externalOperationId: $externalOperationId, origin: $origin, leaseUntil: $leaseUntil, processingStartedAt: $processingStartedAt, sentAt: $sentAt, confirmedAt: $confirmedAt, createdAt: $createdAt, updatedAt: $updatedAt, archivedAt: $archivedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$Integration1CQueueItemImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.profileId, profileId) ||
                other.profileId == profileId) &&
            (identical(other.direction, direction) ||
                other.direction == direction) &&
            (identical(other.entityType, entityType) ||
                other.entityType == entityType) &&
            (identical(other.entityId, entityId) ||
                other.entityId == entityId) &&
            (identical(other.externalId, externalId) ||
                other.externalId == externalId) &&
            (identical(other.operation, operation) ||
                other.operation == operation) &&
            (identical(other.entityVersion, entityVersion) ||
                other.entityVersion == entityVersion) &&
            (identical(other.idempotencyKey, idempotencyKey) ||
                other.idempotencyKey == idempotencyKey) &&
            const DeepCollectionEquality().equals(other._payload, _payload) &&
            (identical(other.status, status) || other.status == status) &&
            (identical(other.attemptCount, attemptCount) ||
                other.attemptCount == attemptCount) &&
            (identical(other.pollAttemptCount, pollAttemptCount) ||
                other.pollAttemptCount == pollAttemptCount) &&
            (identical(other.nextRetryAt, nextRetryAt) ||
                other.nextRetryAt == nextRetryAt) &&
            (identical(other.lastError, lastError) ||
                other.lastError == lastError) &&
            (identical(other.lastHttpStatus, lastHttpStatus) ||
                other.lastHttpStatus == lastHttpStatus) &&
            const DeepCollectionEquality().equals(other._response, _response) &&
            (identical(other.correlationId, correlationId) ||
                other.correlationId == correlationId) &&
            (identical(other.externalOperationId, externalOperationId) ||
                other.externalOperationId == externalOperationId) &&
            (identical(other.origin, origin) || other.origin == origin) &&
            (identical(other.leaseUntil, leaseUntil) ||
                other.leaseUntil == leaseUntil) &&
            (identical(other.processingStartedAt, processingStartedAt) ||
                other.processingStartedAt == processingStartedAt) &&
            (identical(other.sentAt, sentAt) || other.sentAt == sentAt) &&
            (identical(other.confirmedAt, confirmedAt) ||
                other.confirmedAt == confirmedAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt) &&
            (identical(other.archivedAt, archivedAt) ||
                other.archivedAt == archivedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    id,
    profileId,
    direction,
    entityType,
    entityId,
    externalId,
    operation,
    entityVersion,
    idempotencyKey,
    const DeepCollectionEquality().hash(_payload),
    status,
    attemptCount,
    pollAttemptCount,
    nextRetryAt,
    lastError,
    lastHttpStatus,
    const DeepCollectionEquality().hash(_response),
    correlationId,
    externalOperationId,
    origin,
    leaseUntil,
    processingStartedAt,
    sentAt,
    confirmedAt,
    createdAt,
    updatedAt,
    archivedAt,
  ]);

  /// Create a copy of Integration1CQueueItem
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$Integration1CQueueItemImplCopyWith<_$Integration1CQueueItemImpl>
  get copyWith =>
      __$$Integration1CQueueItemImplCopyWithImpl<_$Integration1CQueueItemImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$Integration1CQueueItemImplToJson(this);
  }
}

abstract class _Integration1CQueueItem implements Integration1CQueueItem {
  const factory _Integration1CQueueItem({
    required final String id,
    required final String profileId,
    required final Integration1CDirection direction,
    required final Integration1CEntityType entityType,
    final String? entityId,
    final String? externalId,
    required final Integration1COperation operation,
    required final int entityVersion,
    required final String idempotencyKey,
    required final Map<String, dynamic> payload,
    required final Integration1CQueueStatus status,
    final int attemptCount,
    final int pollAttemptCount,
    final DateTime? nextRetryAt,
    final String? lastError,
    final int? lastHttpStatus,
    final Map<String, dynamic>? response,
    final String? correlationId,
    final String? externalOperationId,
    final String origin,
    final DateTime? leaseUntil,
    final DateTime? processingStartedAt,
    final DateTime? sentAt,
    final DateTime? confirmedAt,
    final DateTime? createdAt,
    final DateTime? updatedAt,
    final DateTime? archivedAt,
  }) = _$Integration1CQueueItemImpl;

  factory _Integration1CQueueItem.fromJson(Map<String, dynamic> json) =
      _$Integration1CQueueItemImpl.fromJson;

  @override
  String get id;
  @override
  String get profileId;
  @override
  Integration1CDirection get direction;
  @override
  Integration1CEntityType get entityType;
  @override
  String? get entityId;
  @override
  String? get externalId;
  @override
  Integration1COperation get operation;
  @override
  int get entityVersion;
  @override
  String get idempotencyKey;
  @override
  Map<String, dynamic> get payload;
  @override
  Integration1CQueueStatus get status;
  @override
  int get attemptCount;
  @override
  int get pollAttemptCount;
  @override
  DateTime? get nextRetryAt;
  @override
  String? get lastError;
  @override
  int? get lastHttpStatus;
  @override
  Map<String, dynamic>? get response;
  @override
  String? get correlationId;
  @override
  String? get externalOperationId;
  @override
  String get origin;
  @override
  DateTime? get leaseUntil;
  @override
  DateTime? get processingStartedAt;
  @override
  DateTime? get sentAt;
  @override
  DateTime? get confirmedAt;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;
  @override
  DateTime? get archivedAt;

  /// Create a copy of Integration1CQueueItem
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$Integration1CQueueItemImplCopyWith<_$Integration1CQueueItemImpl>
  get copyWith => throw _privateConstructorUsedError;
}

Integration1CLogRecord _$Integration1CLogRecordFromJson(
  Map<String, dynamic> json,
) {
  return _Integration1CLogRecord.fromJson(json);
}

/// @nodoc
mixin _$Integration1CLogRecord {
  String get id => throw _privateConstructorUsedError;
  String? get profileId => throw _privateConstructorUsedError;
  String? get queueId => throw _privateConstructorUsedError;
  String get level => throw _privateConstructorUsedError;
  String get event => throw _privateConstructorUsedError;
  String? get entityType => throw _privateConstructorUsedError;
  String? get entityId => throw _privateConstructorUsedError;
  String get message => throw _privateConstructorUsedError;
  Map<String, dynamic>? get details => throw _privateConstructorUsedError;
  String? get correlationId => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;

  /// Serializes this Integration1CLogRecord to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Integration1CLogRecord
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $Integration1CLogRecordCopyWith<Integration1CLogRecord> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $Integration1CLogRecordCopyWith<$Res> {
  factory $Integration1CLogRecordCopyWith(
    Integration1CLogRecord value,
    $Res Function(Integration1CLogRecord) then,
  ) = _$Integration1CLogRecordCopyWithImpl<$Res, Integration1CLogRecord>;
  @useResult
  $Res call({
    String id,
    String? profileId,
    String? queueId,
    String level,
    String event,
    String? entityType,
    String? entityId,
    String message,
    Map<String, dynamic>? details,
    String? correlationId,
    DateTime? createdAt,
  });
}

/// @nodoc
class _$Integration1CLogRecordCopyWithImpl<
  $Res,
  $Val extends Integration1CLogRecord
>
    implements $Integration1CLogRecordCopyWith<$Res> {
  _$Integration1CLogRecordCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Integration1CLogRecord
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? profileId = freezed,
    Object? queueId = freezed,
    Object? level = null,
    Object? event = null,
    Object? entityType = freezed,
    Object? entityId = freezed,
    Object? message = null,
    Object? details = freezed,
    Object? correlationId = freezed,
    Object? createdAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            profileId: freezed == profileId
                ? _value.profileId
                : profileId // ignore: cast_nullable_to_non_nullable
                      as String?,
            queueId: freezed == queueId
                ? _value.queueId
                : queueId // ignore: cast_nullable_to_non_nullable
                      as String?,
            level: null == level
                ? _value.level
                : level // ignore: cast_nullable_to_non_nullable
                      as String,
            event: null == event
                ? _value.event
                : event // ignore: cast_nullable_to_non_nullable
                      as String,
            entityType: freezed == entityType
                ? _value.entityType
                : entityType // ignore: cast_nullable_to_non_nullable
                      as String?,
            entityId: freezed == entityId
                ? _value.entityId
                : entityId // ignore: cast_nullable_to_non_nullable
                      as String?,
            message: null == message
                ? _value.message
                : message // ignore: cast_nullable_to_non_nullable
                      as String,
            details: freezed == details
                ? _value.details
                : details // ignore: cast_nullable_to_non_nullable
                      as Map<String, dynamic>?,
            correlationId: freezed == correlationId
                ? _value.correlationId
                : correlationId // ignore: cast_nullable_to_non_nullable
                      as String?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$Integration1CLogRecordImplCopyWith<$Res>
    implements $Integration1CLogRecordCopyWith<$Res> {
  factory _$$Integration1CLogRecordImplCopyWith(
    _$Integration1CLogRecordImpl value,
    $Res Function(_$Integration1CLogRecordImpl) then,
  ) = __$$Integration1CLogRecordImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String? profileId,
    String? queueId,
    String level,
    String event,
    String? entityType,
    String? entityId,
    String message,
    Map<String, dynamic>? details,
    String? correlationId,
    DateTime? createdAt,
  });
}

/// @nodoc
class __$$Integration1CLogRecordImplCopyWithImpl<$Res>
    extends
        _$Integration1CLogRecordCopyWithImpl<$Res, _$Integration1CLogRecordImpl>
    implements _$$Integration1CLogRecordImplCopyWith<$Res> {
  __$$Integration1CLogRecordImplCopyWithImpl(
    _$Integration1CLogRecordImpl _value,
    $Res Function(_$Integration1CLogRecordImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Integration1CLogRecord
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? profileId = freezed,
    Object? queueId = freezed,
    Object? level = null,
    Object? event = null,
    Object? entityType = freezed,
    Object? entityId = freezed,
    Object? message = null,
    Object? details = freezed,
    Object? correlationId = freezed,
    Object? createdAt = freezed,
  }) {
    return _then(
      _$Integration1CLogRecordImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        profileId: freezed == profileId
            ? _value.profileId
            : profileId // ignore: cast_nullable_to_non_nullable
                  as String?,
        queueId: freezed == queueId
            ? _value.queueId
            : queueId // ignore: cast_nullable_to_non_nullable
                  as String?,
        level: null == level
            ? _value.level
            : level // ignore: cast_nullable_to_non_nullable
                  as String,
        event: null == event
            ? _value.event
            : event // ignore: cast_nullable_to_non_nullable
                  as String,
        entityType: freezed == entityType
            ? _value.entityType
            : entityType // ignore: cast_nullable_to_non_nullable
                  as String?,
        entityId: freezed == entityId
            ? _value.entityId
            : entityId // ignore: cast_nullable_to_non_nullable
                  as String?,
        message: null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        details: freezed == details
            ? _value._details
            : details // ignore: cast_nullable_to_non_nullable
                  as Map<String, dynamic>?,
        correlationId: freezed == correlationId
            ? _value.correlationId
            : correlationId // ignore: cast_nullable_to_non_nullable
                  as String?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$Integration1CLogRecordImpl implements _Integration1CLogRecord {
  const _$Integration1CLogRecordImpl({
    required this.id,
    this.profileId,
    this.queueId,
    required this.level,
    required this.event,
    this.entityType,
    this.entityId,
    required this.message,
    final Map<String, dynamic>? details,
    this.correlationId,
    this.createdAt,
  }) : _details = details;

  factory _$Integration1CLogRecordImpl.fromJson(Map<String, dynamic> json) =>
      _$$Integration1CLogRecordImplFromJson(json);

  @override
  final String id;
  @override
  final String? profileId;
  @override
  final String? queueId;
  @override
  final String level;
  @override
  final String event;
  @override
  final String? entityType;
  @override
  final String? entityId;
  @override
  final String message;
  final Map<String, dynamic>? _details;
  @override
  Map<String, dynamic>? get details {
    final value = _details;
    if (value == null) return null;
    if (_details is EqualUnmodifiableMapView) return _details;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableMapView(value);
  }

  @override
  final String? correlationId;
  @override
  final DateTime? createdAt;

  @override
  String toString() {
    return 'Integration1CLogRecord(id: $id, profileId: $profileId, queueId: $queueId, level: $level, event: $event, entityType: $entityType, entityId: $entityId, message: $message, details: $details, correlationId: $correlationId, createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$Integration1CLogRecordImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.profileId, profileId) ||
                other.profileId == profileId) &&
            (identical(other.queueId, queueId) || other.queueId == queueId) &&
            (identical(other.level, level) || other.level == level) &&
            (identical(other.event, event) || other.event == event) &&
            (identical(other.entityType, entityType) ||
                other.entityType == entityType) &&
            (identical(other.entityId, entityId) ||
                other.entityId == entityId) &&
            (identical(other.message, message) || other.message == message) &&
            const DeepCollectionEquality().equals(other._details, _details) &&
            (identical(other.correlationId, correlationId) ||
                other.correlationId == correlationId) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    profileId,
    queueId,
    level,
    event,
    entityType,
    entityId,
    message,
    const DeepCollectionEquality().hash(_details),
    correlationId,
    createdAt,
  );

  /// Create a copy of Integration1CLogRecord
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$Integration1CLogRecordImplCopyWith<_$Integration1CLogRecordImpl>
  get copyWith =>
      __$$Integration1CLogRecordImplCopyWithImpl<_$Integration1CLogRecordImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$Integration1CLogRecordImplToJson(this);
  }
}

abstract class _Integration1CLogRecord implements Integration1CLogRecord {
  const factory _Integration1CLogRecord({
    required final String id,
    final String? profileId,
    final String? queueId,
    required final String level,
    required final String event,
    final String? entityType,
    final String? entityId,
    required final String message,
    final Map<String, dynamic>? details,
    final String? correlationId,
    final DateTime? createdAt,
  }) = _$Integration1CLogRecordImpl;

  factory _Integration1CLogRecord.fromJson(Map<String, dynamic> json) =
      _$Integration1CLogRecordImpl.fromJson;

  @override
  String get id;
  @override
  String? get profileId;
  @override
  String? get queueId;
  @override
  String get level;
  @override
  String get event;
  @override
  String? get entityType;
  @override
  String? get entityId;
  @override
  String get message;
  @override
  Map<String, dynamic>? get details;
  @override
  String? get correlationId;
  @override
  DateTime? get createdAt;

  /// Create a copy of Integration1CLogRecord
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$Integration1CLogRecordImplCopyWith<_$Integration1CLogRecordImpl>
  get copyWith => throw _privateConstructorUsedError;
}

Integration1CMapping _$Integration1CMappingFromJson(Map<String, dynamic> json) {
  return _Integration1CMapping.fromJson(json);
}

/// @nodoc
mixin _$Integration1CMapping {
  String get id => throw _privateConstructorUsedError;
  String get profileId => throw _privateConstructorUsedError;
  Integration1CMappingEntityType get entityType =>
      throw _privateConstructorUsedError;
  String get localId => throw _privateConstructorUsedError;
  String? get externalId => throw _privateConstructorUsedError;
  String? get externalCode => throw _privateConstructorUsedError;
  String? get externalTitle => throw _privateConstructorUsedError;
  String? get externalVersion => throw _privateConstructorUsedError;
  String get syncStatus => throw _privateConstructorUsedError;
  String? get lastSource => throw _privateConstructorUsedError;
  DateTime? get lastSyncedAt => throw _privateConstructorUsedError;
  DateTime? get createdAt => throw _privateConstructorUsedError;
  DateTime? get updatedAt => throw _privateConstructorUsedError;

  /// Serializes this Integration1CMapping to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Integration1CMapping
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $Integration1CMappingCopyWith<Integration1CMapping> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $Integration1CMappingCopyWith<$Res> {
  factory $Integration1CMappingCopyWith(
    Integration1CMapping value,
    $Res Function(Integration1CMapping) then,
  ) = _$Integration1CMappingCopyWithImpl<$Res, Integration1CMapping>;
  @useResult
  $Res call({
    String id,
    String profileId,
    Integration1CMappingEntityType entityType,
    String localId,
    String? externalId,
    String? externalCode,
    String? externalTitle,
    String? externalVersion,
    String syncStatus,
    String? lastSource,
    DateTime? lastSyncedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class _$Integration1CMappingCopyWithImpl<
  $Res,
  $Val extends Integration1CMapping
>
    implements $Integration1CMappingCopyWith<$Res> {
  _$Integration1CMappingCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Integration1CMapping
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? profileId = null,
    Object? entityType = null,
    Object? localId = null,
    Object? externalId = freezed,
    Object? externalCode = freezed,
    Object? externalTitle = freezed,
    Object? externalVersion = freezed,
    Object? syncStatus = null,
    Object? lastSource = freezed,
    Object? lastSyncedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            id: null == id
                ? _value.id
                : id // ignore: cast_nullable_to_non_nullable
                      as String,
            profileId: null == profileId
                ? _value.profileId
                : profileId // ignore: cast_nullable_to_non_nullable
                      as String,
            entityType: null == entityType
                ? _value.entityType
                : entityType // ignore: cast_nullable_to_non_nullable
                      as Integration1CMappingEntityType,
            localId: null == localId
                ? _value.localId
                : localId // ignore: cast_nullable_to_non_nullable
                      as String,
            externalId: freezed == externalId
                ? _value.externalId
                : externalId // ignore: cast_nullable_to_non_nullable
                      as String?,
            externalCode: freezed == externalCode
                ? _value.externalCode
                : externalCode // ignore: cast_nullable_to_non_nullable
                      as String?,
            externalTitle: freezed == externalTitle
                ? _value.externalTitle
                : externalTitle // ignore: cast_nullable_to_non_nullable
                      as String?,
            externalVersion: freezed == externalVersion
                ? _value.externalVersion
                : externalVersion // ignore: cast_nullable_to_non_nullable
                      as String?,
            syncStatus: null == syncStatus
                ? _value.syncStatus
                : syncStatus // ignore: cast_nullable_to_non_nullable
                      as String,
            lastSource: freezed == lastSource
                ? _value.lastSource
                : lastSource // ignore: cast_nullable_to_non_nullable
                      as String?,
            lastSyncedAt: freezed == lastSyncedAt
                ? _value.lastSyncedAt
                : lastSyncedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            createdAt: freezed == createdAt
                ? _value.createdAt
                : createdAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            updatedAt: freezed == updatedAt
                ? _value.updatedAt
                : updatedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$Integration1CMappingImplCopyWith<$Res>
    implements $Integration1CMappingCopyWith<$Res> {
  factory _$$Integration1CMappingImplCopyWith(
    _$Integration1CMappingImpl value,
    $Res Function(_$Integration1CMappingImpl) then,
  ) = __$$Integration1CMappingImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String id,
    String profileId,
    Integration1CMappingEntityType entityType,
    String localId,
    String? externalId,
    String? externalCode,
    String? externalTitle,
    String? externalVersion,
    String syncStatus,
    String? lastSource,
    DateTime? lastSyncedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  });
}

/// @nodoc
class __$$Integration1CMappingImplCopyWithImpl<$Res>
    extends _$Integration1CMappingCopyWithImpl<$Res, _$Integration1CMappingImpl>
    implements _$$Integration1CMappingImplCopyWith<$Res> {
  __$$Integration1CMappingImplCopyWithImpl(
    _$Integration1CMappingImpl _value,
    $Res Function(_$Integration1CMappingImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Integration1CMapping
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? id = null,
    Object? profileId = null,
    Object? entityType = null,
    Object? localId = null,
    Object? externalId = freezed,
    Object? externalCode = freezed,
    Object? externalTitle = freezed,
    Object? externalVersion = freezed,
    Object? syncStatus = null,
    Object? lastSource = freezed,
    Object? lastSyncedAt = freezed,
    Object? createdAt = freezed,
    Object? updatedAt = freezed,
  }) {
    return _then(
      _$Integration1CMappingImpl(
        id: null == id
            ? _value.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        profileId: null == profileId
            ? _value.profileId
            : profileId // ignore: cast_nullable_to_non_nullable
                  as String,
        entityType: null == entityType
            ? _value.entityType
            : entityType // ignore: cast_nullable_to_non_nullable
                  as Integration1CMappingEntityType,
        localId: null == localId
            ? _value.localId
            : localId // ignore: cast_nullable_to_non_nullable
                  as String,
        externalId: freezed == externalId
            ? _value.externalId
            : externalId // ignore: cast_nullable_to_non_nullable
                  as String?,
        externalCode: freezed == externalCode
            ? _value.externalCode
            : externalCode // ignore: cast_nullable_to_non_nullable
                  as String?,
        externalTitle: freezed == externalTitle
            ? _value.externalTitle
            : externalTitle // ignore: cast_nullable_to_non_nullable
                  as String?,
        externalVersion: freezed == externalVersion
            ? _value.externalVersion
            : externalVersion // ignore: cast_nullable_to_non_nullable
                  as String?,
        syncStatus: null == syncStatus
            ? _value.syncStatus
            : syncStatus // ignore: cast_nullable_to_non_nullable
                  as String,
        lastSource: freezed == lastSource
            ? _value.lastSource
            : lastSource // ignore: cast_nullable_to_non_nullable
                  as String?,
        lastSyncedAt: freezed == lastSyncedAt
            ? _value.lastSyncedAt
            : lastSyncedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        createdAt: freezed == createdAt
            ? _value.createdAt
            : createdAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        updatedAt: freezed == updatedAt
            ? _value.updatedAt
            : updatedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$Integration1CMappingImpl implements _Integration1CMapping {
  const _$Integration1CMappingImpl({
    required this.id,
    required this.profileId,
    required this.entityType,
    required this.localId,
    this.externalId,
    this.externalCode,
    this.externalTitle,
    this.externalVersion,
    this.syncStatus = 'synced',
    this.lastSource,
    this.lastSyncedAt,
    this.createdAt,
    this.updatedAt,
  });

  factory _$Integration1CMappingImpl.fromJson(Map<String, dynamic> json) =>
      _$$Integration1CMappingImplFromJson(json);

  @override
  final String id;
  @override
  final String profileId;
  @override
  final Integration1CMappingEntityType entityType;
  @override
  final String localId;
  @override
  final String? externalId;
  @override
  final String? externalCode;
  @override
  final String? externalTitle;
  @override
  final String? externalVersion;
  @override
  @JsonKey()
  final String syncStatus;
  @override
  final String? lastSource;
  @override
  final DateTime? lastSyncedAt;
  @override
  final DateTime? createdAt;
  @override
  final DateTime? updatedAt;

  @override
  String toString() {
    return 'Integration1CMapping(id: $id, profileId: $profileId, entityType: $entityType, localId: $localId, externalId: $externalId, externalCode: $externalCode, externalTitle: $externalTitle, externalVersion: $externalVersion, syncStatus: $syncStatus, lastSource: $lastSource, lastSyncedAt: $lastSyncedAt, createdAt: $createdAt, updatedAt: $updatedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$Integration1CMappingImpl &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.profileId, profileId) ||
                other.profileId == profileId) &&
            (identical(other.entityType, entityType) ||
                other.entityType == entityType) &&
            (identical(other.localId, localId) || other.localId == localId) &&
            (identical(other.externalId, externalId) ||
                other.externalId == externalId) &&
            (identical(other.externalCode, externalCode) ||
                other.externalCode == externalCode) &&
            (identical(other.externalTitle, externalTitle) ||
                other.externalTitle == externalTitle) &&
            (identical(other.externalVersion, externalVersion) ||
                other.externalVersion == externalVersion) &&
            (identical(other.syncStatus, syncStatus) ||
                other.syncStatus == syncStatus) &&
            (identical(other.lastSource, lastSource) ||
                other.lastSource == lastSource) &&
            (identical(other.lastSyncedAt, lastSyncedAt) ||
                other.lastSyncedAt == lastSyncedAt) &&
            (identical(other.createdAt, createdAt) ||
                other.createdAt == createdAt) &&
            (identical(other.updatedAt, updatedAt) ||
                other.updatedAt == updatedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    profileId,
    entityType,
    localId,
    externalId,
    externalCode,
    externalTitle,
    externalVersion,
    syncStatus,
    lastSource,
    lastSyncedAt,
    createdAt,
    updatedAt,
  );

  /// Create a copy of Integration1CMapping
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$Integration1CMappingImplCopyWith<_$Integration1CMappingImpl>
  get copyWith =>
      __$$Integration1CMappingImplCopyWithImpl<_$Integration1CMappingImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$Integration1CMappingImplToJson(this);
  }
}

abstract class _Integration1CMapping implements Integration1CMapping {
  const factory _Integration1CMapping({
    required final String id,
    required final String profileId,
    required final Integration1CMappingEntityType entityType,
    required final String localId,
    final String? externalId,
    final String? externalCode,
    final String? externalTitle,
    final String? externalVersion,
    final String syncStatus,
    final String? lastSource,
    final DateTime? lastSyncedAt,
    final DateTime? createdAt,
    final DateTime? updatedAt,
  }) = _$Integration1CMappingImpl;

  factory _Integration1CMapping.fromJson(Map<String, dynamic> json) =
      _$Integration1CMappingImpl.fromJson;

  @override
  String get id;
  @override
  String get profileId;
  @override
  Integration1CMappingEntityType get entityType;
  @override
  String get localId;
  @override
  String? get externalId;
  @override
  String? get externalCode;
  @override
  String? get externalTitle;
  @override
  String? get externalVersion;
  @override
  String get syncStatus;
  @override
  String? get lastSource;
  @override
  DateTime? get lastSyncedAt;
  @override
  DateTime? get createdAt;
  @override
  DateTime? get updatedAt;

  /// Create a copy of Integration1CMapping
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$Integration1CMappingImplCopyWith<_$Integration1CMappingImpl>
  get copyWith => throw _privateConstructorUsedError;
}

Integration1CStatus _$Integration1CStatusFromJson(Map<String, dynamic> json) {
  return _Integration1CStatus.fromJson(json);
}

/// @nodoc
mixin _$Integration1CStatus {
  String? get activeProfileId => throw _privateConstructorUsedError;
  String? get profileName => throw _privateConstructorUsedError;
  bool get isActive => throw _privateConstructorUsedError;
  bool get autoSyncEnabled => throw _privateConstructorUsedError;
  bool get dryRun => throw _privateConstructorUsedError;
  bool? get connectionOk => throw _privateConstructorUsedError;
  DateTime? get lastConnectionTestAt => throw _privateConstructorUsedError;
  String? get lastConnectionTestMessage => throw _privateConstructorUsedError;
  DateTime? get lastSuccessfulSyncAt => throw _privateConstructorUsedError;
  DateTime? get lastAttemptAt => throw _privateConstructorUsedError;
  String? get lastError => throw _privateConstructorUsedError;
  int get totalCount => throw _privateConstructorUsedError;
  int get pendingCount => throw _privateConstructorUsedError;
  int get processingCount => throw _privateConstructorUsedError;
  int get sentCount => throw _privateConstructorUsedError;
  int get confirmedCount => throw _privateConstructorUsedError;
  int get failedCount => throw _privateConstructorUsedError;
  int get deadLetterCount => throw _privateConstructorUsedError;
  int get cancelledCount => throw _privateConstructorUsedError;
  int get skippedCount => throw _privateConstructorUsedError;
  int get conflictCount => throw _privateConstructorUsedError;
  int get outgoingCount => throw _privateConstructorUsedError;
  int get incomingCount => throw _privateConstructorUsedError;
  DateTime? get oldestPendingAt => throw _privateConstructorUsedError;

  /// Serializes this Integration1CStatus to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Integration1CStatus
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $Integration1CStatusCopyWith<Integration1CStatus> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $Integration1CStatusCopyWith<$Res> {
  factory $Integration1CStatusCopyWith(
    Integration1CStatus value,
    $Res Function(Integration1CStatus) then,
  ) = _$Integration1CStatusCopyWithImpl<$Res, Integration1CStatus>;
  @useResult
  $Res call({
    String? activeProfileId,
    String? profileName,
    bool isActive,
    bool autoSyncEnabled,
    bool dryRun,
    bool? connectionOk,
    DateTime? lastConnectionTestAt,
    String? lastConnectionTestMessage,
    DateTime? lastSuccessfulSyncAt,
    DateTime? lastAttemptAt,
    String? lastError,
    int totalCount,
    int pendingCount,
    int processingCount,
    int sentCount,
    int confirmedCount,
    int failedCount,
    int deadLetterCount,
    int cancelledCount,
    int skippedCount,
    int conflictCount,
    int outgoingCount,
    int incomingCount,
    DateTime? oldestPendingAt,
  });
}

/// @nodoc
class _$Integration1CStatusCopyWithImpl<$Res, $Val extends Integration1CStatus>
    implements $Integration1CStatusCopyWith<$Res> {
  _$Integration1CStatusCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Integration1CStatus
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? activeProfileId = freezed,
    Object? profileName = freezed,
    Object? isActive = null,
    Object? autoSyncEnabled = null,
    Object? dryRun = null,
    Object? connectionOk = freezed,
    Object? lastConnectionTestAt = freezed,
    Object? lastConnectionTestMessage = freezed,
    Object? lastSuccessfulSyncAt = freezed,
    Object? lastAttemptAt = freezed,
    Object? lastError = freezed,
    Object? totalCount = null,
    Object? pendingCount = null,
    Object? processingCount = null,
    Object? sentCount = null,
    Object? confirmedCount = null,
    Object? failedCount = null,
    Object? deadLetterCount = null,
    Object? cancelledCount = null,
    Object? skippedCount = null,
    Object? conflictCount = null,
    Object? outgoingCount = null,
    Object? incomingCount = null,
    Object? oldestPendingAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            activeProfileId: freezed == activeProfileId
                ? _value.activeProfileId
                : activeProfileId // ignore: cast_nullable_to_non_nullable
                      as String?,
            profileName: freezed == profileName
                ? _value.profileName
                : profileName // ignore: cast_nullable_to_non_nullable
                      as String?,
            isActive: null == isActive
                ? _value.isActive
                : isActive // ignore: cast_nullable_to_non_nullable
                      as bool,
            autoSyncEnabled: null == autoSyncEnabled
                ? _value.autoSyncEnabled
                : autoSyncEnabled // ignore: cast_nullable_to_non_nullable
                      as bool,
            dryRun: null == dryRun
                ? _value.dryRun
                : dryRun // ignore: cast_nullable_to_non_nullable
                      as bool,
            connectionOk: freezed == connectionOk
                ? _value.connectionOk
                : connectionOk // ignore: cast_nullable_to_non_nullable
                      as bool?,
            lastConnectionTestAt: freezed == lastConnectionTestAt
                ? _value.lastConnectionTestAt
                : lastConnectionTestAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            lastConnectionTestMessage: freezed == lastConnectionTestMessage
                ? _value.lastConnectionTestMessage
                : lastConnectionTestMessage // ignore: cast_nullable_to_non_nullable
                      as String?,
            lastSuccessfulSyncAt: freezed == lastSuccessfulSyncAt
                ? _value.lastSuccessfulSyncAt
                : lastSuccessfulSyncAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            lastAttemptAt: freezed == lastAttemptAt
                ? _value.lastAttemptAt
                : lastAttemptAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
            lastError: freezed == lastError
                ? _value.lastError
                : lastError // ignore: cast_nullable_to_non_nullable
                      as String?,
            totalCount: null == totalCount
                ? _value.totalCount
                : totalCount // ignore: cast_nullable_to_non_nullable
                      as int,
            pendingCount: null == pendingCount
                ? _value.pendingCount
                : pendingCount // ignore: cast_nullable_to_non_nullable
                      as int,
            processingCount: null == processingCount
                ? _value.processingCount
                : processingCount // ignore: cast_nullable_to_non_nullable
                      as int,
            sentCount: null == sentCount
                ? _value.sentCount
                : sentCount // ignore: cast_nullable_to_non_nullable
                      as int,
            confirmedCount: null == confirmedCount
                ? _value.confirmedCount
                : confirmedCount // ignore: cast_nullable_to_non_nullable
                      as int,
            failedCount: null == failedCount
                ? _value.failedCount
                : failedCount // ignore: cast_nullable_to_non_nullable
                      as int,
            deadLetterCount: null == deadLetterCount
                ? _value.deadLetterCount
                : deadLetterCount // ignore: cast_nullable_to_non_nullable
                      as int,
            cancelledCount: null == cancelledCount
                ? _value.cancelledCount
                : cancelledCount // ignore: cast_nullable_to_non_nullable
                      as int,
            skippedCount: null == skippedCount
                ? _value.skippedCount
                : skippedCount // ignore: cast_nullable_to_non_nullable
                      as int,
            conflictCount: null == conflictCount
                ? _value.conflictCount
                : conflictCount // ignore: cast_nullable_to_non_nullable
                      as int,
            outgoingCount: null == outgoingCount
                ? _value.outgoingCount
                : outgoingCount // ignore: cast_nullable_to_non_nullable
                      as int,
            incomingCount: null == incomingCount
                ? _value.incomingCount
                : incomingCount // ignore: cast_nullable_to_non_nullable
                      as int,
            oldestPendingAt: freezed == oldestPendingAt
                ? _value.oldestPendingAt
                : oldestPendingAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$Integration1CStatusImplCopyWith<$Res>
    implements $Integration1CStatusCopyWith<$Res> {
  factory _$$Integration1CStatusImplCopyWith(
    _$Integration1CStatusImpl value,
    $Res Function(_$Integration1CStatusImpl) then,
  ) = __$$Integration1CStatusImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String? activeProfileId,
    String? profileName,
    bool isActive,
    bool autoSyncEnabled,
    bool dryRun,
    bool? connectionOk,
    DateTime? lastConnectionTestAt,
    String? lastConnectionTestMessage,
    DateTime? lastSuccessfulSyncAt,
    DateTime? lastAttemptAt,
    String? lastError,
    int totalCount,
    int pendingCount,
    int processingCount,
    int sentCount,
    int confirmedCount,
    int failedCount,
    int deadLetterCount,
    int cancelledCount,
    int skippedCount,
    int conflictCount,
    int outgoingCount,
    int incomingCount,
    DateTime? oldestPendingAt,
  });
}

/// @nodoc
class __$$Integration1CStatusImplCopyWithImpl<$Res>
    extends _$Integration1CStatusCopyWithImpl<$Res, _$Integration1CStatusImpl>
    implements _$$Integration1CStatusImplCopyWith<$Res> {
  __$$Integration1CStatusImplCopyWithImpl(
    _$Integration1CStatusImpl _value,
    $Res Function(_$Integration1CStatusImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Integration1CStatus
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? activeProfileId = freezed,
    Object? profileName = freezed,
    Object? isActive = null,
    Object? autoSyncEnabled = null,
    Object? dryRun = null,
    Object? connectionOk = freezed,
    Object? lastConnectionTestAt = freezed,
    Object? lastConnectionTestMessage = freezed,
    Object? lastSuccessfulSyncAt = freezed,
    Object? lastAttemptAt = freezed,
    Object? lastError = freezed,
    Object? totalCount = null,
    Object? pendingCount = null,
    Object? processingCount = null,
    Object? sentCount = null,
    Object? confirmedCount = null,
    Object? failedCount = null,
    Object? deadLetterCount = null,
    Object? cancelledCount = null,
    Object? skippedCount = null,
    Object? conflictCount = null,
    Object? outgoingCount = null,
    Object? incomingCount = null,
    Object? oldestPendingAt = freezed,
  }) {
    return _then(
      _$Integration1CStatusImpl(
        activeProfileId: freezed == activeProfileId
            ? _value.activeProfileId
            : activeProfileId // ignore: cast_nullable_to_non_nullable
                  as String?,
        profileName: freezed == profileName
            ? _value.profileName
            : profileName // ignore: cast_nullable_to_non_nullable
                  as String?,
        isActive: null == isActive
            ? _value.isActive
            : isActive // ignore: cast_nullable_to_non_nullable
                  as bool,
        autoSyncEnabled: null == autoSyncEnabled
            ? _value.autoSyncEnabled
            : autoSyncEnabled // ignore: cast_nullable_to_non_nullable
                  as bool,
        dryRun: null == dryRun
            ? _value.dryRun
            : dryRun // ignore: cast_nullable_to_non_nullable
                  as bool,
        connectionOk: freezed == connectionOk
            ? _value.connectionOk
            : connectionOk // ignore: cast_nullable_to_non_nullable
                  as bool?,
        lastConnectionTestAt: freezed == lastConnectionTestAt
            ? _value.lastConnectionTestAt
            : lastConnectionTestAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        lastConnectionTestMessage: freezed == lastConnectionTestMessage
            ? _value.lastConnectionTestMessage
            : lastConnectionTestMessage // ignore: cast_nullable_to_non_nullable
                  as String?,
        lastSuccessfulSyncAt: freezed == lastSuccessfulSyncAt
            ? _value.lastSuccessfulSyncAt
            : lastSuccessfulSyncAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        lastAttemptAt: freezed == lastAttemptAt
            ? _value.lastAttemptAt
            : lastAttemptAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
        lastError: freezed == lastError
            ? _value.lastError
            : lastError // ignore: cast_nullable_to_non_nullable
                  as String?,
        totalCount: null == totalCount
            ? _value.totalCount
            : totalCount // ignore: cast_nullable_to_non_nullable
                  as int,
        pendingCount: null == pendingCount
            ? _value.pendingCount
            : pendingCount // ignore: cast_nullable_to_non_nullable
                  as int,
        processingCount: null == processingCount
            ? _value.processingCount
            : processingCount // ignore: cast_nullable_to_non_nullable
                  as int,
        sentCount: null == sentCount
            ? _value.sentCount
            : sentCount // ignore: cast_nullable_to_non_nullable
                  as int,
        confirmedCount: null == confirmedCount
            ? _value.confirmedCount
            : confirmedCount // ignore: cast_nullable_to_non_nullable
                  as int,
        failedCount: null == failedCount
            ? _value.failedCount
            : failedCount // ignore: cast_nullable_to_non_nullable
                  as int,
        deadLetterCount: null == deadLetterCount
            ? _value.deadLetterCount
            : deadLetterCount // ignore: cast_nullable_to_non_nullable
                  as int,
        cancelledCount: null == cancelledCount
            ? _value.cancelledCount
            : cancelledCount // ignore: cast_nullable_to_non_nullable
                  as int,
        skippedCount: null == skippedCount
            ? _value.skippedCount
            : skippedCount // ignore: cast_nullable_to_non_nullable
                  as int,
        conflictCount: null == conflictCount
            ? _value.conflictCount
            : conflictCount // ignore: cast_nullable_to_non_nullable
                  as int,
        outgoingCount: null == outgoingCount
            ? _value.outgoingCount
            : outgoingCount // ignore: cast_nullable_to_non_nullable
                  as int,
        incomingCount: null == incomingCount
            ? _value.incomingCount
            : incomingCount // ignore: cast_nullable_to_non_nullable
                  as int,
        oldestPendingAt: freezed == oldestPendingAt
            ? _value.oldestPendingAt
            : oldestPendingAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$Integration1CStatusImpl implements _Integration1CStatus {
  const _$Integration1CStatusImpl({
    this.activeProfileId,
    this.profileName,
    this.isActive = false,
    this.autoSyncEnabled = false,
    this.dryRun = false,
    this.connectionOk,
    this.lastConnectionTestAt,
    this.lastConnectionTestMessage,
    this.lastSuccessfulSyncAt,
    this.lastAttemptAt,
    this.lastError,
    this.totalCount = 0,
    this.pendingCount = 0,
    this.processingCount = 0,
    this.sentCount = 0,
    this.confirmedCount = 0,
    this.failedCount = 0,
    this.deadLetterCount = 0,
    this.cancelledCount = 0,
    this.skippedCount = 0,
    this.conflictCount = 0,
    this.outgoingCount = 0,
    this.incomingCount = 0,
    this.oldestPendingAt,
  });

  factory _$Integration1CStatusImpl.fromJson(Map<String, dynamic> json) =>
      _$$Integration1CStatusImplFromJson(json);

  @override
  final String? activeProfileId;
  @override
  final String? profileName;
  @override
  @JsonKey()
  final bool isActive;
  @override
  @JsonKey()
  final bool autoSyncEnabled;
  @override
  @JsonKey()
  final bool dryRun;
  @override
  final bool? connectionOk;
  @override
  final DateTime? lastConnectionTestAt;
  @override
  final String? lastConnectionTestMessage;
  @override
  final DateTime? lastSuccessfulSyncAt;
  @override
  final DateTime? lastAttemptAt;
  @override
  final String? lastError;
  @override
  @JsonKey()
  final int totalCount;
  @override
  @JsonKey()
  final int pendingCount;
  @override
  @JsonKey()
  final int processingCount;
  @override
  @JsonKey()
  final int sentCount;
  @override
  @JsonKey()
  final int confirmedCount;
  @override
  @JsonKey()
  final int failedCount;
  @override
  @JsonKey()
  final int deadLetterCount;
  @override
  @JsonKey()
  final int cancelledCount;
  @override
  @JsonKey()
  final int skippedCount;
  @override
  @JsonKey()
  final int conflictCount;
  @override
  @JsonKey()
  final int outgoingCount;
  @override
  @JsonKey()
  final int incomingCount;
  @override
  final DateTime? oldestPendingAt;

  @override
  String toString() {
    return 'Integration1CStatus(activeProfileId: $activeProfileId, profileName: $profileName, isActive: $isActive, autoSyncEnabled: $autoSyncEnabled, dryRun: $dryRun, connectionOk: $connectionOk, lastConnectionTestAt: $lastConnectionTestAt, lastConnectionTestMessage: $lastConnectionTestMessage, lastSuccessfulSyncAt: $lastSuccessfulSyncAt, lastAttemptAt: $lastAttemptAt, lastError: $lastError, totalCount: $totalCount, pendingCount: $pendingCount, processingCount: $processingCount, sentCount: $sentCount, confirmedCount: $confirmedCount, failedCount: $failedCount, deadLetterCount: $deadLetterCount, cancelledCount: $cancelledCount, skippedCount: $skippedCount, conflictCount: $conflictCount, outgoingCount: $outgoingCount, incomingCount: $incomingCount, oldestPendingAt: $oldestPendingAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$Integration1CStatusImpl &&
            (identical(other.activeProfileId, activeProfileId) ||
                other.activeProfileId == activeProfileId) &&
            (identical(other.profileName, profileName) ||
                other.profileName == profileName) &&
            (identical(other.isActive, isActive) ||
                other.isActive == isActive) &&
            (identical(other.autoSyncEnabled, autoSyncEnabled) ||
                other.autoSyncEnabled == autoSyncEnabled) &&
            (identical(other.dryRun, dryRun) || other.dryRun == dryRun) &&
            (identical(other.connectionOk, connectionOk) ||
                other.connectionOk == connectionOk) &&
            (identical(other.lastConnectionTestAt, lastConnectionTestAt) ||
                other.lastConnectionTestAt == lastConnectionTestAt) &&
            (identical(
                  other.lastConnectionTestMessage,
                  lastConnectionTestMessage,
                ) ||
                other.lastConnectionTestMessage == lastConnectionTestMessage) &&
            (identical(other.lastSuccessfulSyncAt, lastSuccessfulSyncAt) ||
                other.lastSuccessfulSyncAt == lastSuccessfulSyncAt) &&
            (identical(other.lastAttemptAt, lastAttemptAt) ||
                other.lastAttemptAt == lastAttemptAt) &&
            (identical(other.lastError, lastError) ||
                other.lastError == lastError) &&
            (identical(other.totalCount, totalCount) ||
                other.totalCount == totalCount) &&
            (identical(other.pendingCount, pendingCount) ||
                other.pendingCount == pendingCount) &&
            (identical(other.processingCount, processingCount) ||
                other.processingCount == processingCount) &&
            (identical(other.sentCount, sentCount) ||
                other.sentCount == sentCount) &&
            (identical(other.confirmedCount, confirmedCount) ||
                other.confirmedCount == confirmedCount) &&
            (identical(other.failedCount, failedCount) ||
                other.failedCount == failedCount) &&
            (identical(other.deadLetterCount, deadLetterCount) ||
                other.deadLetterCount == deadLetterCount) &&
            (identical(other.cancelledCount, cancelledCount) ||
                other.cancelledCount == cancelledCount) &&
            (identical(other.skippedCount, skippedCount) ||
                other.skippedCount == skippedCount) &&
            (identical(other.conflictCount, conflictCount) ||
                other.conflictCount == conflictCount) &&
            (identical(other.outgoingCount, outgoingCount) ||
                other.outgoingCount == outgoingCount) &&
            (identical(other.incomingCount, incomingCount) ||
                other.incomingCount == incomingCount) &&
            (identical(other.oldestPendingAt, oldestPendingAt) ||
                other.oldestPendingAt == oldestPendingAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hashAll([
    runtimeType,
    activeProfileId,
    profileName,
    isActive,
    autoSyncEnabled,
    dryRun,
    connectionOk,
    lastConnectionTestAt,
    lastConnectionTestMessage,
    lastSuccessfulSyncAt,
    lastAttemptAt,
    lastError,
    totalCount,
    pendingCount,
    processingCount,
    sentCount,
    confirmedCount,
    failedCount,
    deadLetterCount,
    cancelledCount,
    skippedCount,
    conflictCount,
    outgoingCount,
    incomingCount,
    oldestPendingAt,
  ]);

  /// Create a copy of Integration1CStatus
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$Integration1CStatusImplCopyWith<_$Integration1CStatusImpl> get copyWith =>
      __$$Integration1CStatusImplCopyWithImpl<_$Integration1CStatusImpl>(
        this,
        _$identity,
      );

  @override
  Map<String, dynamic> toJson() {
    return _$$Integration1CStatusImplToJson(this);
  }
}

abstract class _Integration1CStatus implements Integration1CStatus {
  const factory _Integration1CStatus({
    final String? activeProfileId,
    final String? profileName,
    final bool isActive,
    final bool autoSyncEnabled,
    final bool dryRun,
    final bool? connectionOk,
    final DateTime? lastConnectionTestAt,
    final String? lastConnectionTestMessage,
    final DateTime? lastSuccessfulSyncAt,
    final DateTime? lastAttemptAt,
    final String? lastError,
    final int totalCount,
    final int pendingCount,
    final int processingCount,
    final int sentCount,
    final int confirmedCount,
    final int failedCount,
    final int deadLetterCount,
    final int cancelledCount,
    final int skippedCount,
    final int conflictCount,
    final int outgoingCount,
    final int incomingCount,
    final DateTime? oldestPendingAt,
  }) = _$Integration1CStatusImpl;

  factory _Integration1CStatus.fromJson(Map<String, dynamic> json) =
      _$Integration1CStatusImpl.fromJson;

  @override
  String? get activeProfileId;
  @override
  String? get profileName;
  @override
  bool get isActive;
  @override
  bool get autoSyncEnabled;
  @override
  bool get dryRun;
  @override
  bool? get connectionOk;
  @override
  DateTime? get lastConnectionTestAt;
  @override
  String? get lastConnectionTestMessage;
  @override
  DateTime? get lastSuccessfulSyncAt;
  @override
  DateTime? get lastAttemptAt;
  @override
  String? get lastError;
  @override
  int get totalCount;
  @override
  int get pendingCount;
  @override
  int get processingCount;
  @override
  int get sentCount;
  @override
  int get confirmedCount;
  @override
  int get failedCount;
  @override
  int get deadLetterCount;
  @override
  int get cancelledCount;
  @override
  int get skippedCount;
  @override
  int get conflictCount;
  @override
  int get outgoingCount;
  @override
  int get incomingCount;
  @override
  DateTime? get oldestPendingAt;

  /// Create a copy of Integration1CStatus
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$Integration1CStatusImplCopyWith<_$Integration1CStatusImpl> get copyWith =>
      throw _privateConstructorUsedError;
}

Integration1CTestResult _$Integration1CTestResultFromJson(
  Map<String, dynamic> json,
) {
  return _Integration1CTestResult.fromJson(json);
}

/// @nodoc
mixin _$Integration1CTestResult {
  bool get ok => throw _privateConstructorUsedError;
  int? get httpStatus => throw _privateConstructorUsedError;
  String get message => throw _privateConstructorUsedError;
  int get latencyMs => throw _privateConstructorUsedError;
  DateTime? get testedAt => throw _privateConstructorUsedError;

  /// Serializes this Integration1CTestResult to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Integration1CTestResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $Integration1CTestResultCopyWith<Integration1CTestResult> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $Integration1CTestResultCopyWith<$Res> {
  factory $Integration1CTestResultCopyWith(
    Integration1CTestResult value,
    $Res Function(Integration1CTestResult) then,
  ) = _$Integration1CTestResultCopyWithImpl<$Res, Integration1CTestResult>;
  @useResult
  $Res call({
    bool ok,
    int? httpStatus,
    String message,
    int latencyMs,
    DateTime? testedAt,
  });
}

/// @nodoc
class _$Integration1CTestResultCopyWithImpl<
  $Res,
  $Val extends Integration1CTestResult
>
    implements $Integration1CTestResultCopyWith<$Res> {
  _$Integration1CTestResultCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Integration1CTestResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? ok = null,
    Object? httpStatus = freezed,
    Object? message = null,
    Object? latencyMs = null,
    Object? testedAt = freezed,
  }) {
    return _then(
      _value.copyWith(
            ok: null == ok
                ? _value.ok
                : ok // ignore: cast_nullable_to_non_nullable
                      as bool,
            httpStatus: freezed == httpStatus
                ? _value.httpStatus
                : httpStatus // ignore: cast_nullable_to_non_nullable
                      as int?,
            message: null == message
                ? _value.message
                : message // ignore: cast_nullable_to_non_nullable
                      as String,
            latencyMs: null == latencyMs
                ? _value.latencyMs
                : latencyMs // ignore: cast_nullable_to_non_nullable
                      as int,
            testedAt: freezed == testedAt
                ? _value.testedAt
                : testedAt // ignore: cast_nullable_to_non_nullable
                      as DateTime?,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$Integration1CTestResultImplCopyWith<$Res>
    implements $Integration1CTestResultCopyWith<$Res> {
  factory _$$Integration1CTestResultImplCopyWith(
    _$Integration1CTestResultImpl value,
    $Res Function(_$Integration1CTestResultImpl) then,
  ) = __$$Integration1CTestResultImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    bool ok,
    int? httpStatus,
    String message,
    int latencyMs,
    DateTime? testedAt,
  });
}

/// @nodoc
class __$$Integration1CTestResultImplCopyWithImpl<$Res>
    extends
        _$Integration1CTestResultCopyWithImpl<
          $Res,
          _$Integration1CTestResultImpl
        >
    implements _$$Integration1CTestResultImplCopyWith<$Res> {
  __$$Integration1CTestResultImplCopyWithImpl(
    _$Integration1CTestResultImpl _value,
    $Res Function(_$Integration1CTestResultImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Integration1CTestResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? ok = null,
    Object? httpStatus = freezed,
    Object? message = null,
    Object? latencyMs = null,
    Object? testedAt = freezed,
  }) {
    return _then(
      _$Integration1CTestResultImpl(
        ok: null == ok
            ? _value.ok
            : ok // ignore: cast_nullable_to_non_nullable
                  as bool,
        httpStatus: freezed == httpStatus
            ? _value.httpStatus
            : httpStatus // ignore: cast_nullable_to_non_nullable
                  as int?,
        message: null == message
            ? _value.message
            : message // ignore: cast_nullable_to_non_nullable
                  as String,
        latencyMs: null == latencyMs
            ? _value.latencyMs
            : latencyMs // ignore: cast_nullable_to_non_nullable
                  as int,
        testedAt: freezed == testedAt
            ? _value.testedAt
            : testedAt // ignore: cast_nullable_to_non_nullable
                  as DateTime?,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$Integration1CTestResultImpl implements _Integration1CTestResult {
  const _$Integration1CTestResultImpl({
    required this.ok,
    this.httpStatus,
    required this.message,
    this.latencyMs = 0,
    this.testedAt,
  });

  factory _$Integration1CTestResultImpl.fromJson(Map<String, dynamic> json) =>
      _$$Integration1CTestResultImplFromJson(json);

  @override
  final bool ok;
  @override
  final int? httpStatus;
  @override
  final String message;
  @override
  @JsonKey()
  final int latencyMs;
  @override
  final DateTime? testedAt;

  @override
  String toString() {
    return 'Integration1CTestResult(ok: $ok, httpStatus: $httpStatus, message: $message, latencyMs: $latencyMs, testedAt: $testedAt)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$Integration1CTestResultImpl &&
            (identical(other.ok, ok) || other.ok == ok) &&
            (identical(other.httpStatus, httpStatus) ||
                other.httpStatus == httpStatus) &&
            (identical(other.message, message) || other.message == message) &&
            (identical(other.latencyMs, latencyMs) ||
                other.latencyMs == latencyMs) &&
            (identical(other.testedAt, testedAt) ||
                other.testedAt == testedAt));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, ok, httpStatus, message, latencyMs, testedAt);

  /// Create a copy of Integration1CTestResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$Integration1CTestResultImplCopyWith<_$Integration1CTestResultImpl>
  get copyWith =>
      __$$Integration1CTestResultImplCopyWithImpl<
        _$Integration1CTestResultImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$Integration1CTestResultImplToJson(this);
  }
}

abstract class _Integration1CTestResult implements Integration1CTestResult {
  const factory _Integration1CTestResult({
    required final bool ok,
    final int? httpStatus,
    required final String message,
    final int latencyMs,
    final DateTime? testedAt,
  }) = _$Integration1CTestResultImpl;

  factory _Integration1CTestResult.fromJson(Map<String, dynamic> json) =
      _$Integration1CTestResultImpl.fromJson;

  @override
  bool get ok;
  @override
  int? get httpStatus;
  @override
  String get message;
  @override
  int get latencyMs;
  @override
  DateTime? get testedAt;

  /// Create a copy of Integration1CTestResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$Integration1CTestResultImplCopyWith<_$Integration1CTestResultImpl>
  get copyWith => throw _privateConstructorUsedError;
}

Integration1CSyncResult _$Integration1CSyncResultFromJson(
  Map<String, dynamic> json,
) {
  return _Integration1CSyncResult.fromJson(json);
}

/// @nodoc
mixin _$Integration1CSyncResult {
  String get profileId => throw _privateConstructorUsedError;
  bool get dryRun => throw _privateConstructorUsedError;
  int get enqueued => throw _privateConstructorUsedError;
  int get processed => throw _privateConstructorUsedError;
  int get confirmed => throw _privateConstructorUsedError;
  int get failed => throw _privateConstructorUsedError;
  int get skipped => throw _privateConstructorUsedError;
  List<String> get errors => throw _privateConstructorUsedError;

  /// Serializes this Integration1CSyncResult to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Integration1CSyncResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $Integration1CSyncResultCopyWith<Integration1CSyncResult> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $Integration1CSyncResultCopyWith<$Res> {
  factory $Integration1CSyncResultCopyWith(
    Integration1CSyncResult value,
    $Res Function(Integration1CSyncResult) then,
  ) = _$Integration1CSyncResultCopyWithImpl<$Res, Integration1CSyncResult>;
  @useResult
  $Res call({
    String profileId,
    bool dryRun,
    int enqueued,
    int processed,
    int confirmed,
    int failed,
    int skipped,
    List<String> errors,
  });
}

/// @nodoc
class _$Integration1CSyncResultCopyWithImpl<
  $Res,
  $Val extends Integration1CSyncResult
>
    implements $Integration1CSyncResultCopyWith<$Res> {
  _$Integration1CSyncResultCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Integration1CSyncResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? profileId = null,
    Object? dryRun = null,
    Object? enqueued = null,
    Object? processed = null,
    Object? confirmed = null,
    Object? failed = null,
    Object? skipped = null,
    Object? errors = null,
  }) {
    return _then(
      _value.copyWith(
            profileId: null == profileId
                ? _value.profileId
                : profileId // ignore: cast_nullable_to_non_nullable
                      as String,
            dryRun: null == dryRun
                ? _value.dryRun
                : dryRun // ignore: cast_nullable_to_non_nullable
                      as bool,
            enqueued: null == enqueued
                ? _value.enqueued
                : enqueued // ignore: cast_nullable_to_non_nullable
                      as int,
            processed: null == processed
                ? _value.processed
                : processed // ignore: cast_nullable_to_non_nullable
                      as int,
            confirmed: null == confirmed
                ? _value.confirmed
                : confirmed // ignore: cast_nullable_to_non_nullable
                      as int,
            failed: null == failed
                ? _value.failed
                : failed // ignore: cast_nullable_to_non_nullable
                      as int,
            skipped: null == skipped
                ? _value.skipped
                : skipped // ignore: cast_nullable_to_non_nullable
                      as int,
            errors: null == errors
                ? _value.errors
                : errors // ignore: cast_nullable_to_non_nullable
                      as List<String>,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$Integration1CSyncResultImplCopyWith<$Res>
    implements $Integration1CSyncResultCopyWith<$Res> {
  factory _$$Integration1CSyncResultImplCopyWith(
    _$Integration1CSyncResultImpl value,
    $Res Function(_$Integration1CSyncResultImpl) then,
  ) = __$$Integration1CSyncResultImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({
    String profileId,
    bool dryRun,
    int enqueued,
    int processed,
    int confirmed,
    int failed,
    int skipped,
    List<String> errors,
  });
}

/// @nodoc
class __$$Integration1CSyncResultImplCopyWithImpl<$Res>
    extends
        _$Integration1CSyncResultCopyWithImpl<
          $Res,
          _$Integration1CSyncResultImpl
        >
    implements _$$Integration1CSyncResultImplCopyWith<$Res> {
  __$$Integration1CSyncResultImplCopyWithImpl(
    _$Integration1CSyncResultImpl _value,
    $Res Function(_$Integration1CSyncResultImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Integration1CSyncResult
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? profileId = null,
    Object? dryRun = null,
    Object? enqueued = null,
    Object? processed = null,
    Object? confirmed = null,
    Object? failed = null,
    Object? skipped = null,
    Object? errors = null,
  }) {
    return _then(
      _$Integration1CSyncResultImpl(
        profileId: null == profileId
            ? _value.profileId
            : profileId // ignore: cast_nullable_to_non_nullable
                  as String,
        dryRun: null == dryRun
            ? _value.dryRun
            : dryRun // ignore: cast_nullable_to_non_nullable
                  as bool,
        enqueued: null == enqueued
            ? _value.enqueued
            : enqueued // ignore: cast_nullable_to_non_nullable
                  as int,
        processed: null == processed
            ? _value.processed
            : processed // ignore: cast_nullable_to_non_nullable
                  as int,
        confirmed: null == confirmed
            ? _value.confirmed
            : confirmed // ignore: cast_nullable_to_non_nullable
                  as int,
        failed: null == failed
            ? _value.failed
            : failed // ignore: cast_nullable_to_non_nullable
                  as int,
        skipped: null == skipped
            ? _value.skipped
            : skipped // ignore: cast_nullable_to_non_nullable
                  as int,
        errors: null == errors
            ? _value._errors
            : errors // ignore: cast_nullable_to_non_nullable
                  as List<String>,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$Integration1CSyncResultImpl implements _Integration1CSyncResult {
  const _$Integration1CSyncResultImpl({
    required this.profileId,
    this.dryRun = false,
    this.enqueued = 0,
    this.processed = 0,
    this.confirmed = 0,
    this.failed = 0,
    this.skipped = 0,
    final List<String> errors = const <String>[],
  }) : _errors = errors;

  factory _$Integration1CSyncResultImpl.fromJson(Map<String, dynamic> json) =>
      _$$Integration1CSyncResultImplFromJson(json);

  @override
  final String profileId;
  @override
  @JsonKey()
  final bool dryRun;
  @override
  @JsonKey()
  final int enqueued;
  @override
  @JsonKey()
  final int processed;
  @override
  @JsonKey()
  final int confirmed;
  @override
  @JsonKey()
  final int failed;
  @override
  @JsonKey()
  final int skipped;
  final List<String> _errors;
  @override
  @JsonKey()
  List<String> get errors {
    if (_errors is EqualUnmodifiableListView) return _errors;
    // ignore: implicit_dynamic_type
    return EqualUnmodifiableListView(_errors);
  }

  @override
  String toString() {
    return 'Integration1CSyncResult(profileId: $profileId, dryRun: $dryRun, enqueued: $enqueued, processed: $processed, confirmed: $confirmed, failed: $failed, skipped: $skipped, errors: $errors)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$Integration1CSyncResultImpl &&
            (identical(other.profileId, profileId) ||
                other.profileId == profileId) &&
            (identical(other.dryRun, dryRun) || other.dryRun == dryRun) &&
            (identical(other.enqueued, enqueued) ||
                other.enqueued == enqueued) &&
            (identical(other.processed, processed) ||
                other.processed == processed) &&
            (identical(other.confirmed, confirmed) ||
                other.confirmed == confirmed) &&
            (identical(other.failed, failed) || other.failed == failed) &&
            (identical(other.skipped, skipped) || other.skipped == skipped) &&
            const DeepCollectionEquality().equals(other._errors, _errors));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode => Object.hash(
    runtimeType,
    profileId,
    dryRun,
    enqueued,
    processed,
    confirmed,
    failed,
    skipped,
    const DeepCollectionEquality().hash(_errors),
  );

  /// Create a copy of Integration1CSyncResult
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$Integration1CSyncResultImplCopyWith<_$Integration1CSyncResultImpl>
  get copyWith =>
      __$$Integration1CSyncResultImplCopyWithImpl<
        _$Integration1CSyncResultImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$Integration1CSyncResultImplToJson(this);
  }
}

abstract class _Integration1CSyncResult implements Integration1CSyncResult {
  const factory _Integration1CSyncResult({
    required final String profileId,
    final bool dryRun,
    final int enqueued,
    final int processed,
    final int confirmed,
    final int failed,
    final int skipped,
    final List<String> errors,
  }) = _$Integration1CSyncResultImpl;

  factory _Integration1CSyncResult.fromJson(Map<String, dynamic> json) =
      _$Integration1CSyncResultImpl.fromJson;

  @override
  String get profileId;
  @override
  bool get dryRun;
  @override
  int get enqueued;
  @override
  int get processed;
  @override
  int get confirmed;
  @override
  int get failed;
  @override
  int get skipped;
  @override
  List<String> get errors;

  /// Create a copy of Integration1CSyncResult
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$Integration1CSyncResultImplCopyWith<_$Integration1CSyncResultImpl>
  get copyWith => throw _privateConstructorUsedError;
}

Integration1CInboundAck _$Integration1CInboundAckFromJson(
  Map<String, dynamic> json,
) {
  return _Integration1CInboundAck.fromJson(json);
}

/// @nodoc
mixin _$Integration1CInboundAck {
  String get eventId => throw _privateConstructorUsedError;
  String? get queueId => throw _privateConstructorUsedError;
  bool get duplicate => throw _privateConstructorUsedError;
  String get status => throw _privateConstructorUsedError;

  /// Serializes this Integration1CInboundAck to a JSON map.
  Map<String, dynamic> toJson() => throw _privateConstructorUsedError;

  /// Create a copy of Integration1CInboundAck
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  $Integration1CInboundAckCopyWith<Integration1CInboundAck> get copyWith =>
      throw _privateConstructorUsedError;
}

/// @nodoc
abstract class $Integration1CInboundAckCopyWith<$Res> {
  factory $Integration1CInboundAckCopyWith(
    Integration1CInboundAck value,
    $Res Function(Integration1CInboundAck) then,
  ) = _$Integration1CInboundAckCopyWithImpl<$Res, Integration1CInboundAck>;
  @useResult
  $Res call({String eventId, String? queueId, bool duplicate, String status});
}

/// @nodoc
class _$Integration1CInboundAckCopyWithImpl<
  $Res,
  $Val extends Integration1CInboundAck
>
    implements $Integration1CInboundAckCopyWith<$Res> {
  _$Integration1CInboundAckCopyWithImpl(this._value, this._then);

  // ignore: unused_field
  final $Val _value;
  // ignore: unused_field
  final $Res Function($Val) _then;

  /// Create a copy of Integration1CInboundAck
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? eventId = null,
    Object? queueId = freezed,
    Object? duplicate = null,
    Object? status = null,
  }) {
    return _then(
      _value.copyWith(
            eventId: null == eventId
                ? _value.eventId
                : eventId // ignore: cast_nullable_to_non_nullable
                      as String,
            queueId: freezed == queueId
                ? _value.queueId
                : queueId // ignore: cast_nullable_to_non_nullable
                      as String?,
            duplicate: null == duplicate
                ? _value.duplicate
                : duplicate // ignore: cast_nullable_to_non_nullable
                      as bool,
            status: null == status
                ? _value.status
                : status // ignore: cast_nullable_to_non_nullable
                      as String,
          )
          as $Val,
    );
  }
}

/// @nodoc
abstract class _$$Integration1CInboundAckImplCopyWith<$Res>
    implements $Integration1CInboundAckCopyWith<$Res> {
  factory _$$Integration1CInboundAckImplCopyWith(
    _$Integration1CInboundAckImpl value,
    $Res Function(_$Integration1CInboundAckImpl) then,
  ) = __$$Integration1CInboundAckImplCopyWithImpl<$Res>;
  @override
  @useResult
  $Res call({String eventId, String? queueId, bool duplicate, String status});
}

/// @nodoc
class __$$Integration1CInboundAckImplCopyWithImpl<$Res>
    extends
        _$Integration1CInboundAckCopyWithImpl<
          $Res,
          _$Integration1CInboundAckImpl
        >
    implements _$$Integration1CInboundAckImplCopyWith<$Res> {
  __$$Integration1CInboundAckImplCopyWithImpl(
    _$Integration1CInboundAckImpl _value,
    $Res Function(_$Integration1CInboundAckImpl) _then,
  ) : super(_value, _then);

  /// Create a copy of Integration1CInboundAck
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? eventId = null,
    Object? queueId = freezed,
    Object? duplicate = null,
    Object? status = null,
  }) {
    return _then(
      _$Integration1CInboundAckImpl(
        eventId: null == eventId
            ? _value.eventId
            : eventId // ignore: cast_nullable_to_non_nullable
                  as String,
        queueId: freezed == queueId
            ? _value.queueId
            : queueId // ignore: cast_nullable_to_non_nullable
                  as String?,
        duplicate: null == duplicate
            ? _value.duplicate
            : duplicate // ignore: cast_nullable_to_non_nullable
                  as bool,
        status: null == status
            ? _value.status
            : status // ignore: cast_nullable_to_non_nullable
                  as String,
      ),
    );
  }
}

/// @nodoc
@JsonSerializable()
class _$Integration1CInboundAckImpl implements _Integration1CInboundAck {
  const _$Integration1CInboundAckImpl({
    required this.eventId,
    this.queueId,
    this.duplicate = false,
    this.status = 'pending',
  });

  factory _$Integration1CInboundAckImpl.fromJson(Map<String, dynamic> json) =>
      _$$Integration1CInboundAckImplFromJson(json);

  @override
  final String eventId;
  @override
  final String? queueId;
  @override
  @JsonKey()
  final bool duplicate;
  @override
  @JsonKey()
  final String status;

  @override
  String toString() {
    return 'Integration1CInboundAck(eventId: $eventId, queueId: $queueId, duplicate: $duplicate, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _$Integration1CInboundAckImpl &&
            (identical(other.eventId, eventId) || other.eventId == eventId) &&
            (identical(other.queueId, queueId) || other.queueId == queueId) &&
            (identical(other.duplicate, duplicate) ||
                other.duplicate == duplicate) &&
            (identical(other.status, status) || other.status == status));
  }

  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  int get hashCode =>
      Object.hash(runtimeType, eventId, queueId, duplicate, status);

  /// Create a copy of Integration1CInboundAck
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @override
  @pragma('vm:prefer-inline')
  _$$Integration1CInboundAckImplCopyWith<_$Integration1CInboundAckImpl>
  get copyWith =>
      __$$Integration1CInboundAckImplCopyWithImpl<
        _$Integration1CInboundAckImpl
      >(this, _$identity);

  @override
  Map<String, dynamic> toJson() {
    return _$$Integration1CInboundAckImplToJson(this);
  }
}

abstract class _Integration1CInboundAck implements Integration1CInboundAck {
  const factory _Integration1CInboundAck({
    required final String eventId,
    final String? queueId,
    final bool duplicate,
    final String status,
  }) = _$Integration1CInboundAckImpl;

  factory _Integration1CInboundAck.fromJson(Map<String, dynamic> json) =
      _$Integration1CInboundAckImpl.fromJson;

  @override
  String get eventId;
  @override
  String? get queueId;
  @override
  bool get duplicate;
  @override
  String get status;

  /// Create a copy of Integration1CInboundAck
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  _$$Integration1CInboundAckImplCopyWith<_$Integration1CInboundAckImpl>
  get copyWith => throw _privateConstructorUsedError;
}
