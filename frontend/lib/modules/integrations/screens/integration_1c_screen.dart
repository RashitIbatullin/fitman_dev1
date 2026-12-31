import 'package:fitman_common/fitman_common.dart';
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import '../../../services/api/integration_1c_api.dart';
import '../integration_1c_format.dart';
import '../widgets/integration_1c_logs_tab.dart';
import '../widgets/integration_1c_mappings_tab.dart';
import '../widgets/integration_1c_queue_tab.dart';

/// Администрирование → Интеграции → 1С.
///
/// Экран объединяет настройки подключения, панель состояния, ручной запуск,
/// очередь, журнал и сопоставления. Пароли и API-ключи не отображаются
/// после сохранения и не возвращаются backend.
class Integration1CScreen extends StatefulWidget {
  const Integration1CScreen({super.key, this.api});

  final Integration1CApiService? api;

  @override
  State<Integration1CScreen> createState() => _Integration1CScreenState();
}

class _Integration1CScreenState extends State<Integration1CScreen>
    with SingleTickerProviderStateMixin {
  late final Integration1CApiService _api =
      widget.api ?? Integration1CApiService();
  late final TabController _tabs;

  final _name = TextEditingController();
  final _baseUrl = TextEditingController();
  final _username = TextEditingController();
  final _credentialEnvVar = TextEditingController();
  final _apiKey = TextEditingController();
  final _password = TextEditingController();
  final _timeout = TextEditingController();
  final _syncInterval = TextEditingController();
  final _batchSize = TextEditingController();
  final _maxAttempts = TextEditingController();
  final _retryBase = TextEditingController();
  final _retryMax = TextEditingController();
  final _pollInterval = TextEditingController();
  final _maxPollAttempts = TextEditingController();
  final _queueRetention = TextEditingController();
  final _logRetention = TextEditingController();
  final _paymentDocument = TextEditingController();
  final _paymentTerminalDoc = TextEditingController();
  final _paymentSbpDoc = TextEditingController();
  final _paymentTransferDoc = TextEditingController();
  final _refundDocument = TextEditingController();
  final _paymentIncomingDocument = TextEditingController();
  final _subscriptionDocument = TextEditingController();
  final _serviceDocument = TextEditingController();

  List<Integration1CSettings> _profiles = const [];
  Integration1CSettings? _settings;
  Integration1CStatus? _status;
  String? _statusError;
  String? _loadError;
  bool _loading = true;
  bool _saving = false;
  bool _testing = false;
  bool _syncing = false;
  bool _obscureApiKey = true;
  bool _obscurePassword = true;
  bool _clearSecretRequested = false;
  bool _verifyTls = true;
  bool _isActive = false;
  bool _autoSync = false;
  bool _dryRun = false;
  bool _syncClients = true;
  bool _syncPayments = true;
  bool _syncSubscriptions = true;
  bool _syncServices = true;
  bool _syncCorporate = false;
  bool _syncEmployees = false;
  bool _syncEquipment = false;
  bool _allowClientUpdates = false;
  bool _allowSubscriptionUpdates = false;
  bool _allowEmployeeUpdates = false;
  bool _allowEquipmentUpdates = false;
  bool _asyncPoll = true;
  Integration1CAuthType _authType = Integration1CAuthType.apiKey;
  int _tabIndex = 0;
  int _refreshToken = 0;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this)
      ..addListener(_handleTabChanged);
    _populateForm(null);
    _loadSettings();
  }

  @override
  void dispose() {
    _tabs
      ..removeListener(_handleTabChanged)
      ..dispose();
    for (final controller in [
      _name,
      _baseUrl,
      _username,
      _credentialEnvVar,
      _apiKey,
      _password,
      _timeout,
      _syncInterval,
      _batchSize,
      _maxAttempts,
      _retryBase,
      _retryMax,
      _pollInterval,
      _maxPollAttempts,
      _queueRetention,
      _logRetention,
      _paymentDocument,
      _paymentTerminalDoc,
      _paymentSbpDoc,
      _paymentTransferDoc,
      _refundDocument,
      _paymentIncomingDocument,
      _subscriptionDocument,
      _serviceDocument,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _handleTabChanged() {
    if (!mounted || _tabs.indexIsChanging) return;
    if (_tabs.index != _tabIndex) {
      setState(() => _tabIndex = _tabs.index);
    }
  }

  void _populateForm(Integration1CSettings? settings) {
    _settings = settings;
    _name.text = settings?.name ?? 'Основная 1С';
    _baseUrl.text = settings?.baseUrl ?? '';
    _authType = settings?.authType ?? Integration1CAuthType.apiKey;
    _username.text = settings?.username ?? '';
    _credentialEnvVar.text = settings?.credentialEnvVar ?? '';
    _apiKey.clear();
    _password.clear();
    _timeout.text = '${settings?.timeoutSeconds ?? 30}';
    _verifyTls = settings?.verifyTls ?? true;
    _isActive = settings?.isActive ?? false;
    _autoSync = settings?.autoSyncEnabled ?? false;
    _syncInterval.text = '${settings?.syncIntervalMinutes ?? 5}';
    _batchSize.text = '${settings?.batchSize ?? 20}';
    _maxAttempts.text = '${settings?.maxAttempts ?? 5}';
    _retryBase.text = '${settings?.retryBaseDelaySeconds ?? 60}';
    _retryMax.text = '${settings?.retryMaxDelaySeconds ?? 3600}';
    _dryRun = settings?.dryRun ?? false;
    _syncClients = settings?.syncClients ?? true;
    _syncPayments = settings?.syncPayments ?? true;
    _syncSubscriptions = settings?.syncSubscriptions ?? true;
    _syncServices = settings?.syncServices ?? true;
    _syncCorporate = settings?.syncCorporateClients ?? false;
    _syncEmployees = settings?.syncEmployees ?? false;
    _syncEquipment = settings?.syncEquipment ?? false;
    _allowClientUpdates = settings?.allowClientUpdatesFrom1c ?? false;
    _allowSubscriptionUpdates =
        settings?.allowSubscriptionUpdatesFrom1c ?? false;
    _allowEmployeeUpdates =
        settings?.allowEmployeeUpdatesFrom1c ?? false;
    _allowEquipmentUpdates =
        settings?.allowEquipmentUpdatesFrom1c ?? false;
    _asyncPoll = settings?.asyncPollEnabled ?? true;
    _pollInterval.text = '${settings?.pollIntervalSeconds ?? 30}';
    _maxPollAttempts.text = '${settings?.maxPollAttempts ?? 40}';
    _queueRetention.text = '${settings?.queueRetentionDays ?? 180}';
    _logRetention.text = '${settings?.logRetentionDays ?? 180}';
    final configuredDocuments = settings?.config['paymentDocumentTypes'];
    String documentType(String key, String fallback) {
      if (configuredDocuments is Map) {
        final value = configuredDocuments[key]?.toString().trim();
        if (value != null && value.isNotEmpty) return value;
      }
      return fallback;
    }

    _paymentDocument.text = documentType(
      'cash',
      settings?.paymentDocumentType ?? 'ПоступлениеНаличных',
    );
    _paymentTerminalDoc.text = documentType(
      'terminal',
      'ПоступлениеНаРасчетныйСчет',
    );
    _paymentSbpDoc.text = documentType('sbp', 'ПоступлениеНаРасчетныйСчет');
    _paymentTransferDoc.text = documentType(
      'transfer',
      'ПоступлениеНаРасчетныйСчет',
    );
    _refundDocument.text = documentType(
      'refund',
      settings?.paymentDocumentType ?? 'ПоступлениеНаличных',
    );
    _paymentIncomingDocument.text =
        settings?.paymentIncomingDocumentType ?? 'ПоступлениеНаРасчетныйСчет';
    _subscriptionDocument.text =
        settings?.subscriptionDocumentType ?? 'РеализацияТоваровУслуг';
    _serviceDocument.text =
        settings?.serviceDocumentType ?? 'РеализацияТоваровУслуг';
    _clearSecretRequested = false;
    _obscureApiKey = true;
    _obscurePassword = true;
  }

  Future<void> _loadSettings({String? selectId}) async {
    final token = ++_loadToken;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final page = await _api.getSettings();
      if (!mounted || token != _loadToken) return;
      final profiles = page.items;
      Integration1CSettings? selected;
      if (profiles.isNotEmpty) {
        final wanted = selectId ?? _settings?.id ?? page.activeProfileId;
        for (final profile in profiles) {
          if (profile.id == wanted) selected = profile;
        }
        selected ??= profiles.firstWhere(
          (profile) => profile.isActive,
          orElse: () => profiles.first,
        );
      }
      setState(() {
        _profiles = profiles;
        _populateForm(selected);
        _loading = false;
      });
      await _loadStatus();
    } catch (error) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _loading = false;
        _loadError = '$error';
      });
    }
  }

  Future<void> _loadStatus() async {
    final profileId = _settings?.id;
    if (profileId == null || profileId.isEmpty) {
      if (mounted) {
        setState(() {
          _status = null;
          _statusError = null;
        });
      }
      return;
    }
    try {
      final status = await _api.getStatus(profileId: profileId);
      if (!mounted) return;
      setState(() {
        _status = status;
        _statusError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _statusError = '$error');
    }
  }

  void _selectProfile(String? id) {
    if (id == null) return;
    final selected = _profiles.where((item) => item.id == id).firstOrNull;
    if (selected == null) return;
    setState(() => _populateForm(selected));
    _loadStatus();
  }

  void _newProfile() {
    setState(() {
      _populateForm(null);
      _isActive = _profiles.isEmpty;
      _name.text = 'Новая 1С';
      _status = null;
      _statusError = null;
    });
  }

  int _intValue(TextEditingController controller, int fallback) {
    return int.tryParse(controller.text.trim()) ?? fallback;
  }

  bool _enteringSecret() {
    return (_authType == Integration1CAuthType.apiKey &&
            _apiKey.text.trim().isNotEmpty) ||
        (_authType == Integration1CAuthType.basic &&
            _password.text.trim().isNotEmpty);
  }

  Map<String, dynamic> _settingsBody() {
    final profile = _settings;
    final enteringSecret = _enteringSecret();
    final envValue = _credentialEnvVar.text.trim();
    final config = Map<String, dynamic>.from(
      profile?.config ?? const <String, dynamic>{},
    );
    config['paymentDocumentTypes'] = {
      'cash': _paymentDocument.text.trim(),
      'terminal': _paymentTerminalDoc.text.trim(),
      'sbp': _paymentSbpDoc.text.trim(),
      'transfer': _paymentTransferDoc.text.trim(),
      'refund': _refundDocument.text.trim(),
    };
    return {
      if (profile != null && profile.id.isNotEmpty) 'id': profile.id,
      'name': _name.text.trim(),
      'baseUrl': _baseUrl.text.trim(),
      'authType': _authType.wire,
      'username': _username.text.trim().isEmpty ? null : _username.text.trim(),
      'credentialEnvVar': enteringSecret || envValue.isEmpty ? null : envValue,
      if (enteringSecret && _authType == Integration1CAuthType.apiKey)
        'apiKey': _apiKey.text.trim(),
      if (enteringSecret && _authType == Integration1CAuthType.basic)
        'password': _password.text.trim(),
      if (_clearSecretRequested && !enteringSecret)
        'clearStoredSecret': true,
      'verifyTls': _verifyTls,
      'timeoutSeconds': _intValue(_timeout, 30),
      'isActive': _isActive,
      'autoSyncEnabled': _autoSync,
      'syncIntervalMinutes': _intValue(_syncInterval, 5),
      'batchSize': _intValue(_batchSize, 20),
      'maxAttempts': _intValue(_maxAttempts, 5),
      'retryBaseDelaySeconds': _intValue(_retryBase, 60),
      'retryMaxDelaySeconds': _intValue(_retryMax, 3600),
      'dryRun': _dryRun,
      'syncClients': _syncClients,
      'syncPayments': _syncPayments,
      'syncSubscriptions': _syncSubscriptions,
      'syncServices': _syncServices,
      'syncCorporateClients': _syncCorporate,
      'syncEmployees': _syncEmployees,
      'syncEquipment': _syncEquipment,
      'allowClientUpdatesFrom1c': _allowClientUpdates,
      'allowSubscriptionUpdatesFrom1c': _allowSubscriptionUpdates,
      'allowEmployeeUpdatesFrom1c': _allowEmployeeUpdates,
      'allowEquipmentUpdatesFrom1c': _allowEquipmentUpdates,
      'servicePayloadMode': 'visit',
      'paymentDocumentType': _paymentDocument.text.trim(),
      'paymentIncomingDocumentType': _paymentIncomingDocument.text.trim(),
      'subscriptionDocumentType': _subscriptionDocument.text.trim(),
      'serviceDocumentType': _serviceDocument.text.trim(),
      'queueRetentionDays': _intValue(_queueRetention, 180),
      'logRetentionDays': _intValue(_logRetention, 180),
      'asyncPollEnabled': _asyncPoll,
      'pollIntervalSeconds': _intValue(_pollInterval, 30),
      'maxPollAttempts': _intValue(_maxPollAttempts, 40),
      'config': config,
    };
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final saved = await _api.saveSettings(_settingsBody());
      if (!mounted) return;
      _apiKey.clear();
      _password.clear();
      _clearSecretRequested = false;
      _refreshToken++;
      await _loadSettings(selectId: saved.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Настройки интеграции сохранены')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить: $error')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _testConnection() async {
    final profileId = _settings?.id;
    if (profileId == null || profileId.isEmpty || _testing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала сохраните профиль интеграции')),
      );
      return;
    }
    setState(() => _testing = true);
    try {
      final result = await _api.testConnection(profileId: profileId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: result.ok ? null : Theme.of(context).colorScheme.error,
        ),
      );
      await _loadStatus();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Проверка не выполнена: $error')),
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _openSyncDialog() async {
    final profileId = _settings?.id;
    if (profileId == null || profileId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала сохраните профиль интеграции')),
      );
      return;
    }
    final request = await showDialog<_SyncRequest>(
      context: context,
      builder: (context) => _SyncDialog(settings: _settings!),
    );
    if (request == null || !mounted) return;
    setState(() => _syncing = true);
    try {
      final result = await _api.sync(
        profileId: profileId,
        entityTypes: request.entityTypes,
        from: request.from,
        to: request.to,
        dryRun: request.dryRun,
      );
      if (!mounted) return;
      _refreshToken++;
      await _loadStatus();
      if (!mounted) return;
      final message = result.dryRun
          ? 'Сухой прогон: поставлено задач — ${result.enqueued}, отправка не выполнялась'
          : 'Обработано: ${result.processed}, подтверждено: ${result.confirmed}, '
              'ошибок: ${result.failed}, поставлено: ${result.enqueued}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.errors.isEmpty
                ? message
                : '$message. ${result.errors.first}',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Синхронизация не выполнена: $error')),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Интеграция с 1С'),
        actions: [
          if (_tabIndex == 0)
            IconButton(
              key: const Key('integration_save'),
              tooltip: 'Сохранить настройки',
              onPressed: _saving || _loading ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
            ),
          IconButton(
            tooltip: 'Обновить',
            onPressed: _loading
                ? null
                : () async {
                    if (_tabIndex == 0 || _settings?.id == null) {
                      await _loadSettings(selectId: _settings?.id);
                    } else {
                      _refreshToken++;
                      await _loadStatus();
                    }
                  },
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.settings_outlined), text: 'Подключение'),
            Tab(icon: Icon(Icons.swap_vert), text: 'Очередь'),
            Tab(icon: Icon(Icons.receipt_long_outlined), text: 'Журнал'),
            Tab(icon: Icon(Icons.link), text: 'Сопоставления'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _settingsTab(),
          Integration1CQueueTab(
            api: _api,
            profileId: _settings?.id,
            refreshToken: _refreshToken,
          ),
          Integration1CLogsTab(
            api: _api,
            profileId: _settings?.id,
            refreshToken: _refreshToken,
          ),
          Integration1CMappingsTab(
            api: _api,
            profileId: _settings?.id,
            refreshToken: _refreshToken,
          ),
        ],
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Вкладка «Подключение»
  // -------------------------------------------------------------------------

  Widget _settingsTab() {
    if (_loading && _profiles.isEmpty && _settings == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: () => _loadSettings(selectId: _settings?.id),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_loadError != null) _errorCard(),
                  _profilePicker(),
                  const SizedBox(height: 12),
                  _statusPanel(),
                  const SizedBox(height: 12),
                  _connectionCard(),
                  const SizedBox(height: 12),
                  _syncCard(),
                  const SizedBox(height: 12),
                  _entitiesCard(),
                  const SizedBox(height: 12),
                  _documentsCard(),
                  const SizedBox(height: 12),
                  _retentionCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorCard() {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        leading: const Icon(Icons.error_outline),
        title: Text(_loadError ?? 'Ошибка загрузки'),
        trailing: TextButton(
          onPressed: () => _loadSettings(selectId: _settings?.id),
          child: const Text('Повторить'),
        ),
      ),
    );
  }

  Widget _profilePicker() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
        child: Row(
          children: [
            const Icon(Icons.domain_outlined),
            const SizedBox(width: 8),
            Expanded(
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _settings == null ||
                          !_profiles.any((item) => item.id == _settings!.id)
                      ? null
                      : _settings!.id,
                  hint: Text(
                    _profiles.isEmpty
                        ? 'Профиль подключения ещё не создан'
                        : 'Новый профиль (не сохранён)',
                  ),
                  items: _profiles
                      .map(
                        (profile) => DropdownMenuItem(
                          value: profile.id,
                          child: Text(
                            '${profile.name}${profile.isActive ? ' · активный' : ''}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _selectProfile,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Новый профиль',
              onPressed: _newProfile,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusPanel() {
    final status = _status;
    final cs = Theme.of(context).colorScheme;
    final hasProfile = _settings?.id != null && _settings!.id.isNotEmpty;
    final connectionText = status?.connectionOk == null
        ? 'Соединение не проверено'
        : status!.connectionOk!
            ? 'Соединение установлено'
            : 'Соединение не установлено';
    final connectionColor = status?.connectionOk == null
        ? Theme.of(context).colorScheme.outline
        : status!.connectionOk!
            ? Colors.green.shade700
            : cs.error;
    final chips = <(String, int, Color)>[
      ('Ожидают', (status?.pendingCount ?? 0) + (status?.processingCount ?? 0), cs.primary),
      ('Отправлено', status?.sentCount ?? 0, Colors.blue.shade700),
      ('Ошибки', (status?.failedCount ?? 0) + (status?.deadLetterCount ?? 0), cs.error),
      ('Конфликты', status?.conflictCount ?? 0, cs.error),
      ('Подтверждено', status?.confirmedCount ?? 0, Colors.green.shade700),
    ];
    return Card(
      color: cs.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_outlined, color: connectionColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    connectionText,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (status?.isActive == true)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Активна'),
                  ),
              ],
            ),
            if (status?.lastConnectionTestMessage != null) ...[
              const SizedBox(height: 4),
              Text(
                status!.lastConnectionTestMessage!,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (_statusError != null) ...[
              const SizedBox(height: 4),
              Text(
                _statusError!,
                style: TextStyle(color: cs.error),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                Text(
                  'Последняя успешная синхронизация: '
                  '${status?.lastSuccessfulSyncAt == null ? '—' : _dateTime(status!.lastSuccessfulSyncAt!.toLocal())}',
                ),
                Text(
                  'Последняя попытка: '
                  '${status?.lastAttemptAt == null ? '—' : _dateTime(status!.lastAttemptAt!.toLocal())}',
                ),
              ],
            ),
            if (status?.lastError != null && status!.lastError!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Последняя ошибка: ${status.lastError}',
                style: TextStyle(color: cs.error),
              ),
            ],
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final chip in chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: chip.$3.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${chip.$1}: ${chip.$2}',
                      style: TextStyle(color: chip.$3, fontSize: 12),
                    ),
                  ),
              ],
            ),
            if (status?.lastError != null ||
                (status?.deadLetterCount ?? 0) > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Есть задачи, требующие вмешательства. Откройте вкладку '
                '«Очередь» и повторите задачу после исправления данных.',
                style: TextStyle(color: cs.error, fontSize: 12),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _testing || !hasProfile ? null : _testConnection,
                  icon: _testing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.wifi_tethering_outlined),
                  label: const Text('Проверить подключение'),
                ),
                FilledButton.icon(
                  onPressed: _syncing || !hasProfile ? null : _openSyncDialog,
                  icon: _syncing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.sync),
                  label: const Text('Синхронизировать сейчас'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _connectionCard() {
    final hasSavedSecret = _settings?.hasCredentials ?? false;
    return _sectionCard(
      title: 'Подключение',
      subtitle:
          'Секрет хранится только в шифрованном виде или в переменной окружения '
          'и никогда не возвращается API.',
      children: [
        _textField(_name, 'Название профиля'),
        const SizedBox(height: 10),
        _textField(
          _baseUrl,
          'URL веб-сервиса 1С',
          hint: 'https://1c.company.ru/ws/fitman',
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DropdownButtonFormField<Integration1CAuthType>(
                initialValue: _authType,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Тип авторизации',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final type in Integration1CAuthType.values)
                    DropdownMenuItem(
                      value: type,
                      child: Text(integrationAuthTypeLabel(type)),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _authType = value;
                    _apiKey.clear();
                    _password.clear();
                  });
                },
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 160,
              child: _numberField(_timeout, 'Таймаут, с'),
            ),
          ],
        ),
        if (_authType == Integration1CAuthType.basic) ...[
          const SizedBox(height: 10),
          _textField(_username, 'Логин'),
          const SizedBox(height: 10),
          _secretField(
            controller: _password,
            label: 'Пароль',
            obscure: _obscurePassword,
            onToggle: () =>
                setState(() => _obscurePassword = !_obscurePassword),
          ),
        ],
        if (_authType == Integration1CAuthType.apiKey) ...[
          const SizedBox(height: 10),
          _secretField(
            controller: _apiKey,
            label: 'API-ключ',
            obscure: _obscureApiKey,
            onToggle: () => setState(() => _obscureApiKey = !_obscureApiKey),
          ),
        ],
        if (_authType != Integration1CAuthType.none) ...[
          const SizedBox(height: 10),
          _textField(
            _credentialEnvVar,
            'Или имя переменной окружения',
            hint: 'FITMAN_1C_API_KEY',
            helper:
                'Для Basic-авторизации переменная может содержать JSON '
                '{"username":"…","password":"…"} или строку login:password.',
          ),
          if (hasSavedSecret) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    _clearSecretRequested
                        ? 'Секрет будет удалён при сохранении'
                        : 'Секрет сохранён. Введите новый, чтобы заменить.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(
                    () => _clearSecretRequested = !_clearSecretRequested,
                  ),
                  child: Text(
                    _clearSecretRequested ? 'Не удалять' : 'Забыть секрет',
                  ),
                ),
              ],
            ),
          ],
        ],
        const SizedBox(height: 4),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Проверять TLS-сертификат'),
          subtitle: const Text(
            'Отключайте только для тестового контура. Для внешнего адреса '
            'backend требует HTTPS.',
          ),
          value: _verifyTls,
          onChanged: (value) => setState(() => _verifyTls = value),
        ),
      ],
    );
  }

  Widget _syncCard() {
    return _sectionCard(
      title: 'Синхронизация',
      subtitle:
          'Фоновый воркер забирает задачи батчами, повторяет только сетевые '
          'ошибки, 5xx и 429 и не создаёт дублей.',
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Интеграция активна'),
          subtitle: const Text(
            'Одновременно активен только один профиль — он получает события.',
          ),
          value: _isActive,
          onChanged: (value) => setState(() => _isActive = value),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Автоматическая синхронизация'),
          value: _autoSync,
          onChanged: (value) => setState(() => _autoSync = value),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Сухой прогон по умолчанию'),
          subtitle: const Text(
            'Задачи ставятся в очередь, но автоматически не отправляются.',
          ),
          value: _dryRun,
          onChanged: (value) => setState(() => _dryRun = value),
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: 180,
              child: _numberField(_syncInterval, 'Интервал, мин'),
            ),
            SizedBox(width: 160, child: _numberField(_batchSize, 'Пакет')),
            SizedBox(
              width: 170,
              child: _numberField(_maxAttempts, 'Попыток'),
            ),
            SizedBox(
              width: 190,
              child: _numberField(_retryBase, 'Пауза, с'),
            ),
            SizedBox(
              width: 190,
              child: _numberField(_retryMax, 'Макс. пауза, с'),
            ),
          ],
        ),
        const Divider(height: 24),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Асинхронные ответы 1С'),
          subtitle: const Text(
            'Если 1С вернула 202 и operationId, воркер опрашивает статус.',
          ),
          value: _asyncPoll,
          onChanged: (value) => setState(() => _asyncPoll = value),
        ),
        if (_asyncPoll)
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 190,
                child: _numberField(_pollInterval, 'Опрос, с'),
              ),
              SizedBox(
                width: 210,
                child: _numberField(_maxPollAttempts, 'Макс. опросов'),
              ),
            ],
          ),
        const Divider(height: 24),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Разрешить обновлять реквизиты клиентов из 1С'),
          subtitle: const Text(
            'По умолчанию клиенты принадлежат ФитСинтез: входящее изменение '
            'создаёт конфликт, а не перезаписывает данные.',
          ),
          value: _allowClientUpdates,
          onChanged: (value) => setState(() => _allowClientUpdates = value),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Разрешить менять статус и оплату абонементов из 1С'),
          subtitle: const Text(
            'Сроки, цены и договоры по умолчанию ведёт ФитСинтез. '
            'Входящие изменения без разрешения фиксируются как конфликт.',
          ),
          value: _allowSubscriptionUpdates,
          onChanged: (value) =>
              setState(() => _allowSubscriptionUpdates = value),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Разрешить обновлять реквизиты сотрудников из 1С'),
          subtitle: const Text(
            'Роли и архивация сотрудников остаются в ФитСинтез. Без '
            'разрешения входящее изменение фиксируется как конфликт.',
          ),
          value: _allowEmployeeUpdates,
          onChanged: (value) =>
              setState(() => _allowEmployeeUpdates = value),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Разрешить обновлять оборудование из 1С'),
          subtitle: const Text(
            'Обновляются инвентарный номер, тип, помещение, статус и '
            'характеристики. Архивация из 1С не применяется.',
          ),
          value: _allowEquipmentUpdates,
          onChanged: (value) =>
              setState(() => _allowEquipmentUpdates = value),
        ),
      ],
    );
  }

  Widget _entitiesCard() {
    return _sectionCard(
      title: 'Сущности синхронизации',
      subtitle:
          'Выключенный тип не ставит новые события в очередь. Уже созданные '
          'задачи и ручной backfill доступны на вкладке «Очередь».',
      children: [
        _entitySwitch(
          'Клиенты (контрагенты-физлица)',
          _syncClients,
          (value) => setState(() => _syncClients = value),
        ),
        _entitySwitch(
          'Платежи и возвраты',
          _syncPayments,
          (value) => setState(() => _syncPayments = value),
        ),
        _entitySwitch(
          'Абонементы и клубные карты',
          _syncSubscriptions,
          (value) => setState(() => _syncSubscriptions = value),
        ),
        _entitySwitch(
          'Оказанные услуги / посещения',
          _syncServices,
          (value) => setState(() => _syncServices = value),
        ),
        _entitySwitch(
          'Корпоративные клиенты (базовый маппинг)',
          _syncCorporate,
          (value) => setState(() => _syncCorporate = value),
        ),
        _entitySwitch(
          'Сотрудники',
          _syncEmployees,
          (value) => setState(() => _syncEmployees = value),
        ),
        _entitySwitch(
          'Оборудование',
          _syncEquipment,
          (value) => setState(() => _syncEquipment = value),
        ),
      ],
    );
  }

  Widget _entitySwitch(String title, bool value, ValueChanged<bool> onChanged) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(title),
      value: value,
      onChanged: (next) => onChanged(next ?? false),
    );
  }

  Widget _documentsCard() {
    return _sectionCard(
      title: 'Типы документов 1С (типовая БП 3.0)',
      subtitle:
          'Указывайте имена документов 1С. Для «Бухгалтерии предприятия 3.0»: '
          'ПоступлениеНаличных, ПоступлениеНаРасчетныйСчет, '
          'РеализацияТоваровУслуг. Договор — элемент справочника «Договоры», '
          'а не документ; реализация услуг создаётся с видом операции «Услуги».',
      children: [
        _textField(_paymentDocument, 'Наличные (печатная форма ПКО)'),
        const SizedBox(height: 10),
        _textField(_paymentTerminalDoc, 'Терминал / эквайринг'),
        const SizedBox(height: 10),
        _textField(_paymentSbpDoc, 'СБП'),
        const SizedBox(height: 10),
        _textField(_paymentTransferDoc, 'Безналичный перевод'),
        const SizedBox(height: 10),
        _textField(_refundDocument, 'Возврат / сторно'),
        const SizedBox(height: 10),
        _textField(_subscriptionDocument, 'Абонемент / клубная карта'),
        const SizedBox(height: 10),
        _textField(_serviceDocument, 'Оказанная услуга / посещение'),
        const SizedBox(height: 10),
        _textField(
          _paymentIncomingDocument,
          'Входящая оплата из 1С (справочно)',
        ),
      ],
    );
  }

  Widget _retentionCard() {
    return _sectionCard(
      title: 'Хранение и очистка',
      subtitle:
          'Завершённые задачи архивируются, старый журнал удаляется фоновой '
          'очисткой. Незавершённые задачи не удаляются.',
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: 220,
              child: _numberField(_queueRetention, 'Хранить очередь, дней'),
            ),
            SizedBox(
              width: 220,
              child: _numberField(_logRetention, 'Хранить журнал, дней'),
            ),
          ],
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Общие элементы формы
  // -------------------------------------------------------------------------

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _textField(
    TextEditingController controller,
    String label, {
    String? hint,
    String? helper,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _numberField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _secretField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    final hasSaved = _settings?.hasCredentials ?? false;
    return TextField(
      controller: controller,
      obscureText: obscure,
      autofillHints: const [AutofillHints.password],
      decoration: InputDecoration(
        labelText: label,
        hintText: hasSaved
            ? 'Оставьте пустым, чтобы не менять'
            : 'Введите секрет',
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          tooltip: obscure ? 'Показать' : 'Скрыть',
          onPressed: onToggle,
          icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off),
        ),
      ),
    );
  }

  static String _dateTime(DateTime value) {
    return '${value.day.toString().padLeft(2, '0')}.'
        '${value.month.toString().padLeft(2, '0')}.${value.year} '
        '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
  }
}

class _SyncRequest {
  const _SyncRequest({
    required this.entityTypes,
    required this.from,
    required this.to,
    required this.dryRun,
  });

  final Set<Integration1CEntityType> entityTypes;
  final DateTime? from;
  final DateTime? to;
  final bool dryRun;
}

class _SyncDialog extends StatefulWidget {
  const _SyncDialog({required this.settings});

  final Integration1CSettings settings;

  @override
  State<_SyncDialog> createState() => _SyncDialogState();
}

class _SyncDialogState extends State<_SyncDialog> {
  final Set<Integration1CEntityType> _selected = {};
  DateTime? _from;
  DateTime? _to;
  bool _dryRun = false;

  bool _enabled(Integration1CEntityType type) {
    final s = widget.settings;
    return switch (type) {
      Integration1CEntityType.client => s.syncClients,
      Integration1CEntityType.employee => s.syncEmployees,
      Integration1CEntityType.equipment => s.syncEquipment,
      Integration1CEntityType.payment ||
      Integration1CEntityType.refund =>
        s.syncPayments,
      Integration1CEntityType.subscription => s.syncSubscriptions,
      Integration1CEntityType.serviceRendered => s.syncServices,
      Integration1CEntityType.corporateClient => s.syncCorporateClients,
    };
  }

  @override
  void initState() {
    super.initState();
    _dryRun = widget.settings.dryRun;
    for (final type in Integration1CEntityType.values) {
      if (_enabled(type)) _selected.add(type);
    }
  }

  Future<void> _pickDate({required bool from}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (from ? _from : _to) ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _from = picked;
      } else {
        _to = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasAny = Integration1CEntityType.values.any(_enabled);
    return AlertDialog(
      title: const Text('Синхронизировать сейчас'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Будут поставлены в очередь записи без сопоставления за '
                'выбранный период. Уже отправленные и ожидающие задачи не '
                'дублируются.',
              ),
              const SizedBox(height: 8),
              if (!hasAny)
                const Text('В настройках не включён ни один тип сущностей.'),
              for (final type in Integration1CEntityType.values)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(integrationEntityTypeLabel(type)),
                  value: _selected.contains(type),
                  onChanged: _enabled(type)
                      ? (value) {
                          setState(() {
                            if (value == true) {
                              _selected.add(type);
                            } else {
                              _selected.remove(type);
                            }
                          });
                        }
                      : null,
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _pickDate(from: true),
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(
                      _from == null ? 'Период с' : 'С ${_date(_from!)}',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _pickDate(from: false),
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(_to == null ? 'Период по' : 'По ${_date(_to!)}'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Сухой прогон'),
                subtitle: const Text(
                  'Поставить задачи в очередь, но не отправлять в 1С.',
                ),
                value: _dryRun,
                onChanged: (value) => setState(() => _dryRun = value),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton.icon(
          onPressed: _selected.isEmpty || !hasAny
              ? null
              : () => Navigator.pop(
                    context,
                    _SyncRequest(
                      entityTypes: _selected,
                      from: _from,
                      to: _to?.add(const Duration(days: 1)),
                      dryRun: _dryRun,
                    ),
                  ),
          icon: const Icon(Icons.play_arrow),
          label: const Text('Запустить'),
        ),
      ],
    );
  }

  static String _date(DateTime value) {
    return '${value.day.toString().padLeft(2, '0')}.'
        '${value.month.toString().padLeft(2, '0')}.${value.year}';
  }
}
