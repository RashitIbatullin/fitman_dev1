import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/leads/repositories/login_lead_repository.dart';
import 'package:fitman_backend/modules/leads/services/lead_client_directory.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';

/// Прикладные правила работы с заявками на пробное занятие.
///
/// Все изменения состояния выполняет репозиторий в транзакции; сервис
/// проверяет доступ, входные данные и правило «чужую заявку не трогать».
class LoginLeadService {
  LoginLeadService(this._repository, {LeadClientDirectory? clients})
    : _clients = clients;

  static const int maxNameLength = 120;
  static const int maxPhoneLength = 40;
  static const int maxCommentLength = 1000;
  static const int maxHistoryCommentLength = 2000;

  final LoginLeadRepository _repository;
  final LeadClientDirectory? _clients;

  Future<LoginLead> create({
    required String name,
    required String phone,
    required String direction,
    required String comment,
    required bool consent,
  }) {
    final normalizedName = name.trim();
    final normalizedPhone = phone.trim();
    final normalizedDirection = direction.trim();
    final normalizedComment = comment.trim();

    if (!consent) {
      throw const ValidationException(
        'Нужно согласие на обработку персональных данных',
      );
    }
    if (normalizedName.length < 2 || normalizedName.length > maxNameLength) {
      throw const ValidationException('Укажите имя');
    }
    if (normalizedPhone.length < 7 ||
        normalizedPhone.length > maxPhoneLength ||
        !RegExp(r'^[0-9+()\s-]+$').hasMatch(normalizedPhone)) {
      throw const ValidationException('Укажите корректный телефон');
    }
    if (normalizedComment.length > maxCommentLength) {
      throw const ValidationException('Комментарий слишком длинный');
    }

    return _repository.create(
      LoginLead(
        name: normalizedName,
        phone: normalizedPhone,
        direction: normalizedDirection,
        comment: normalizedComment,
        consent: true,
      ),
    );
  }

  Future<List<LoginLead>> getAll({
    int? status,
    String? search,
    String? assigneeId,
  }) {
    if (status != null) _validateStatus(status);
    if (assigneeId != null && assigneeId.isNotEmpty) {
      _validateUuid(assigneeId, 'Некорректный ответственный');
    }
    return _repository.getAll(
      status: status,
      search: search,
      assigneeId: assigneeId == null || assigneeId.isEmpty
          ? null
          : assigneeId,
    );
  }

  Future<LoginLeadDetail> getDetail(String id) async {
    _validateUuid(id, 'Некорректная заявка');
    final lead = await _repository.getById(id);
    if (lead == null) {
      throw const NotFoundException('Заявка не найдена');
    }
    final events = await _repository.getEvents(id);
    return LoginLeadDetail(lead: lead, events: events);
  }

  Future<List<LoginLeadTrialOption>> listTrialOptions() {
    return _repository.listTrialOptions();
  }

  Future<List<User>> listManagers() async {
    final clients = _clients;
    if (clients == null) return const [];
    return clients.listManagers();
  }

  /// Существующий пользователь с телефоном заявки — для привязки клиента
  /// без слепого создания новой учётной записи.
  Future<User?> findClientCandidate(String id) async {
    _validateUuid(id, 'Некорректная заявка');
    final lead = await _requireLead(id);
    return _clients?.findByIdentifier(lead.phone);
  }

  Future<LoginLead> update(
    String id, {
    required User actor,
    int? status,
    bool assigneeProvided = false,
    String? assigneeId,
    bool nextContactProvided = false,
    DateTime? nextContactAt,
  }) async {
    _validateUuid(id, 'Некорректная заявка');
    if (status != null) _validateStatus(status);
    final lead = await _requireLead(id);
    _ensureCanEdit(actor, lead);
    _ensureAssigneesAllowed(actor, lead, assigneeProvided, assigneeId);

    if (assigneeProvided && assigneeId != null && assigneeId.isNotEmpty) {
      _validateUuid(assigneeId, 'Некорректный ответственный');
      await _requireManager(assigneeId);
    }
    if (status == LoginLeadStatus.purchased.value && lead.clientId == null) {
      throw const ValidationException(
        'Сначала сконвертируйте заявку в клиента',
      );
    }

    final updated = await _repository.updateWorkflow(
      id,
      actor: actor,
      status: status,
      assigneeProvided: assigneeProvided,
      assigneeId: assigneeId == null || assigneeId.isEmpty
          ? null
          : assigneeId,
      nextContactProvided: nextContactProvided,
      nextContactAt: nextContactAt,
    );
    if (updated == null) {
      throw const NotFoundException('Заявка не найдена');
    }
    return updated;
  }

  Future<LoginLeadDetail> addComment(
    String id, {
    required User actor,
    required String body,
  }) async {
    _validateUuid(id, 'Некорректная заявка');
    final normalized = body.trim();
    if (normalized.isEmpty) {
      throw const ValidationException('Введите комментарий');
    }
    if (normalized.length > maxHistoryCommentLength) {
      throw const ValidationException('Комментарий слишком длинный');
    }
    final lead = await _requireLead(id);
    _ensureCanEdit(actor, lead);

    final updated = await _repository.addComment(
      id,
      actor: actor,
      body: normalized,
    );
    if (updated == null) {
      throw const NotFoundException('Заявка не найдена');
    }
    final events = await _repository.getEvents(id);
    return LoginLeadDetail(lead: updated, events: events);
  }

  Future<LoginLeadDetail> bookTrial(
    String id, {
    required User actor,
    required String lessonId,
  }) async {
    _validateUuid(id, 'Некорректная заявка');
    _validateUuid(lessonId, 'Некорректное занятие');
    final lead = await _requireLead(id);
    _ensureCanEdit(actor, lead);
    if (lead.clientId == null) {
      throw const ConflictException('Сначала сконвертируйте заявку в клиента');
    }
    if (LoginLeadStatus.fromValue(lead.status).isFinal) {
      throw const ConflictException('Заявка уже завершена');
    }

    final updated = await _repository.bookTrial(
      id,
      actor: actor,
      lessonId: lessonId,
    );
    if (updated == null) {
      throw const NotFoundException('Заявка не найдена');
    }
    final events = await _repository.getEvents(id);
    return LoginLeadDetail(lead: updated, events: events);
  }

  /// Конверсия заявки в клиента.
  ///
  /// `userId` — привязка существующего клиента. Без него создаётся новый
  /// клиент через существующий онбординг [LeadClientDirectory], пароль
  /// задаёт менеджер и передаёт клиенту.
  Future<LoginLeadDetail> convert(
    String id, {
    required User actor,
    required AuditContext audit,
    String? userId,
    String? password,
    String? email,
    String? firstName,
    String? lastName,
  }) async {
    _validateUuid(id, 'Некорректная заявка');
    final clients = _clients;
    if (clients == null) {
      throw const ConflictException('Конверсия сейчас недоступна');
    }
    final lead = await _requireLead(id);
    _ensureCanEdit(actor, lead);
    if (lead.clientId != null) {
      throw const ConflictException('Заявка уже связана с клиентом');
    }

    User client;
    if (userId != null && userId.isNotEmpty) {
      _validateUuid(userId, 'Некорректный клиент');
      final existing = await clients.getById(userId);
      if (existing == null || existing.archivedAt != null) {
        throw const NotFoundException('Клиент не найден');
      }
      if (!_hasRole(existing, 'client')) {
        throw const ValidationException('Пользователь не является клиентом');
      }
      client = existing;
    } else {
      if (!AccessPolicy.allows(actor, 'clients.create')) {
        throw const ForbiddenException('Недостаточно прав для создания клиента');
      }
      final normalizedPassword = password?.trim() ?? '';
      if (normalizedPassword.isEmpty) {
        throw const ValidationException('Задайте пароль для первого входа');
      }
      final existing = await clients.findByIdentifier(lead.phone);
      if (existing != null) {
        throw const ConflictException(
          'Пользователь с таким телефоном уже есть — привяжите его к заявке',
        );
      }
      final names = _clientNames(lead.name, firstName, lastName);
      final clientNote = names.$2.trim().isEmpty
          ? 'Фамилия не указана — уточнить при следующем контакте'
          : null;
      client = await clients.createClient(
        LeadClientDraft(
          firstName: names.$1,
          lastName: names.$2,
          phone: lead.phone,
          password: normalizedPassword,
          email: email?.trim().isEmpty == true ? null : email?.trim(),
          note: clientNote,
        ),
        audit: audit,
      );
    }

    final updated = await _repository.linkClient(
      id,
      actor: actor,
      clientId: client.id,
      note: client.lastName.trim().isEmpty
          ? 'Фамилия не указана — уточнить при следующем контакте'
          : null,
    );
    if (updated == null) {
      throw const NotFoundException('Заявка не найдена');
    }
    final events = await _repository.getEvents(id);
    return LoginLeadDetail(lead: updated, events: events);
  }

  /// Совместимость с прежним экраном: «обработана» = «связались».
  Future<LoginLead> setProcessed(
    String id, {
    required bool processed,
    required User actor,
  }) async {
    final lead = await _requireLead(id);
    _ensureCanEdit(actor, lead);
    final updated = await _repository.setProcessed(
      id,
      processed: processed,
      actor: actor,
    );
    if (updated == null) {
      throw const NotFoundException('Заявка не найдена');
    }
    return updated;
  }

  Future<LoginLead> _requireLead(String id) async {
    final lead = await _repository.getById(id);
    if (lead == null) {
      throw const NotFoundException('Заявка не найдена');
    }
    return lead;
  }

  Future<void> _requireManager(String userId) async {
    final clients = _clients;
    if (clients == null) return;
    final user = await clients.getById(userId);
    if (user == null || user.archivedAt != null) {
      throw const ValidationException('Ответственный не найден');
    }
    if (!_hasRole(user, 'manager')) {
      throw const ValidationException('Ответственным может быть менеджер');
    }
  }

  /// Правило первой версии: менеджер видит все заявки, но меняет только
  /// свободную или свою. Администратор меняет любую.
  void _ensureCanEdit(User actor, LoginLead lead) {
    if (AccessPolicy.isAdmin(actor)) return;
    final assigneeId = lead.assigneeId;
    if (assigneeId != null && assigneeId != actor.id) {
      throw const ForbiddenException(
        'Заявка закреплена за другим менеджером',
      );
    }
  }

  /// Менеджер может взять свободную заявку или снять с себя; назначать
  /// другого менеджера и снимать чужого может только администратор.
  void _ensureAssigneesAllowed(
    User actor,
    LoginLead lead,
    bool assigneeProvided,
    String? assigneeId,
  ) {
    if (!assigneeProvided || AccessPolicy.isAdmin(actor)) return;
    if (lead.assigneeId != null && lead.assigneeId != actor.id) {
      throw const ForbiddenException(
        'Заявка закреплена за другим менеджером',
      );
    }
    if (assigneeId != null && assigneeId.isNotEmpty && assigneeId != actor.id) {
      throw const ForbiddenException(
        'Менеджер может назначить ответственным только себя',
      );
    }
  }

  void _validateStatus(int status) {
    final known = LoginLeadStatus.values.any((item) => item.value == status);
    if (!known) {
      throw const ValidationException('Неизвестный статус заявки');
    }
  }

  void _validateUuid(String value, String message) {
    final pattern = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
      r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    );
    if (!pattern.hasMatch(value)) {
      throw ValidationException(message);
    }
  }

  bool _hasRole(User user, String role) {
    return user.roles.any((item) => item.name == role);
  }

  (String, String) _clientNames(
    String leadName,
    String? firstName,
    String? lastName,
  ) {
    final first = firstName?.trim() ?? '';
    final last = lastName?.trim() ?? '';
    if (first.isNotEmpty && last.isNotEmpty) return (first, last);
    final parts = leadName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final resolvedFirst = first.isNotEmpty
        ? first
        : (parts.isEmpty ? '' : parts.first);
    final resolvedLast = last.isNotEmpty
        ? last
        : (parts.length > 1 ? parts.skip(1).join(' ') : '');
    if (resolvedFirst.isEmpty) {
      throw const ValidationException('Укажите имя клиента');
    }
    return (resolvedFirst, resolvedLast);
  }
}
