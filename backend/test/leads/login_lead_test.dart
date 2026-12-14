import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/leads/controllers/login_lead_controller.dart';
import 'package:fitman_backend/modules/leads/repositories/login_lead_repository.dart';
import 'package:fitman_backend/modules/leads/services/lead_client_directory.dart';
import 'package:fitman_backend/modules/leads/services/login_lead_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:test/test.dart';

const _leadId = '11111111-1111-4111-8111-111111111111';
const _managerId = '33333333-3333-4333-8333-333333333333';
const _otherManagerId = '44444444-4444-4444-8444-444444444444';
const _clientId = '66666666-6666-4666-8666-666666666666';
const _lessonId = '77777777-7777-4777-8777-777777777777';
const _slotId = '88888888-8888-4888-8888-888888888888';

void main() {
  late _FakeLeadRepository repository;
  late _FakeClientDirectory clients;
  late LoginLeadService service;
  late LoginLeadController controller;

  setUp(() {
    repository = _FakeLeadRepository();
    clients = _FakeClientDirectory();
    clients.users.add(_user(_managerId, 'manager'));
    service = LoginLeadService(repository, clients: clients);
    controller = LoginLeadController(service);
  });

  group('Публичная заявка', () {
    test('принимается без авторизации', () async {
      final response = await controller.createPublic(
        Request(
          'POST',
          Uri.parse('http://localhost/api/public/leads'),
          body: jsonEncode({
            'name': 'Иван',
            'phone': '+79990000000',
            'direction': 'Йога',
            'comment': 'Утро',
            'consent': true,
          }),
        ),
      );

      expect(response.statusCode, 201);
      expect(repository.items, hasLength(2));
      expect(repository.items.last.consent, isTrue);
      expect(repository.eventsFor(repository.items.last.id!), hasLength(1));
    });

    test('без согласия отклоняется', () {
      expect(
        () => service.create(
          name: 'Иван',
          phone: '+79990000000',
          direction: '',
          comment: '',
          consent: false,
        ),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('Доступ', () {
    test('клиенту список и карточка запрещены', () async {
      await expectLater(
        controller.getAll(
          Request(
            'GET',
            Uri.parse('http://localhost/api/admin/leads'),
            context: {'user': _user(_clientId, 'client')},
          ),
        ),
        throwsA(isA<ForbiddenException>()),
      );
      await expectLater(
        controller.getById(
          Request(
            'GET',
            Uri.parse('http://localhost/api/admin/leads/$_leadId'),
            context: {'user': _user(_clientId, 'client')},
          ),
          _leadId,
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('менеджер и администратор читают список', () async {
      for (final role in ['manager', 'admin']) {
        final response = await controller.getAll(
          Request(
            'GET',
            Uri.parse('http://localhost/api/admin/leads'),
            context: {'user': _user(_managerId, role)},
          ),
        );
        expect(response.statusCode, 200);
        final body = jsonDecode(await response.readAsString()) as List;
        expect(body, isNotEmpty);
      }
    });

    test('менеджер не может менять чужую заявку', () async {
      repository.items[0] = _copy(
        repository.items[0],
        assigneeId: _otherManagerId,
      );
      await expectLater(
        service.update(
          _leadId,
          actor: _user(_managerId, 'manager'),
          status: LoginLeadStatus.contacted.value,
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });

    test('менеджер не может назначить другого менеджера', () async {
      await expectLater(
        service.update(
          _leadId,
          actor: _user(_managerId, 'manager'),
          assigneeProvided: true,
          assigneeId: _otherManagerId,
        ),
        throwsA(isA<ForbiddenException>()),
      );
    });
  });

  group('Карточка и история', () {
    test('смена статуса создаёт событие', () async {
      final updated = await service.update(
        _leadId,
        actor: _user(_managerId, 'manager'),
        status: LoginLeadStatus.contacted.value,
      );
      expect(updated.status, LoginLeadStatus.contacted.value);
      final events = repository.eventsFor(_leadId);
      expect(
        events.where((event) => event.type == LoginLeadEventType.statusChanged),
        hasLength(1),
      );
      expect(events.first.newStatus, LoginLeadStatus.contacted.value);
    });

    test('назначение ответственного сохраняется', () async {
      final updated = await service.update(
        _leadId,
        actor: _user(_managerId, 'manager'),
        assigneeProvided: true,
        assigneeId: _managerId,
      );
      expect(updated.assigneeId, _managerId);
      final events = repository.eventsFor(_leadId);
      expect(
        events.where(
          (event) => event.type == LoginLeadEventType.assigneeChanged,
        ),
        hasLength(1),
      );
    });

    test('комментарий добавляется в историю', () async {
      final detail = await service.addComment(
        _leadId,
        actor: _user(_managerId, 'manager'),
        body: 'Позвонили, договорились на четверг',
      );
      expect(detail.lead.id, _leadId);
      expect(
        detail.events.any(
          (event) =>
              event.type == LoginLeadEventType.comment &&
              event.body.contains('четверг'),
        ),
        isTrue,
      );
    });
  });

  group('Запись на пробное', () {
    test('без клиента запись запрещена', () async {
      await expectLater(
        service.bookTrial(
          _leadId,
          actor: _user(_managerId, 'manager'),
          lessonId: _lessonId,
        ),
        throwsA(isA<ConflictException>()),
      );
    });

    test('после записи статус «записан на пробное»', () async {
      repository.items[0] = _copy(repository.items[0], clientId: _clientId);
      final detail = await service.bookTrial(
        _leadId,
        actor: _user(_managerId, 'manager'),
        lessonId: _lessonId,
      );
      expect(
        detail.lead.status,
        LoginLeadStatus.trialBooked.value,
      );
      expect(detail.lead.trialLessonId, _lessonId);
      expect(detail.events.first.type, LoginLeadEventType.trialBooked);
    });
  });

  group('Конверсия в клиента', () {
    test('создаёт клиента через онбординг и связывает заявку', () async {
      final detail = await service.convert(
        _leadId,
        actor: _user(_managerId, 'manager'),
        audit: _audit(_managerId),
        password: 'StrongPass1!',
        firstName: 'Иван',
        lastName: 'Петров',
      );
      expect(detail.lead.clientId, isNotNull);
      expect(detail.lead.clientId, _clientId);
      expect(
        detail.events.any(
          (event) => event.type == LoginLeadEventType.converted,
        ),
        isTrue,
      );
      expect(clients.created, hasLength(1));
    });

    test('привязывает существующего клиента по телефону', () async {
      clients.users.add(_user(_clientId, 'client', phone: '+79990000000'));
      final detail = await service.convert(
        _leadId,
        actor: _user(_managerId, 'manager'),
        audit: _audit(_managerId),
        userId: _clientId,
      );
      expect(detail.lead.clientId, _clientId);
      expect(clients.created, isEmpty);
    });

    test('создаёт клиента без фамилии, если её не знают', () async {
      final detail = await service.convert(
        _leadId,
        actor: _user(_managerId, 'manager'),
        audit: _audit(_managerId),
        password: 'StrongPass1!',
        firstName: 'Иван',
      );
      expect(detail.lead.clientId, _clientId);
      expect(clients.created, hasLength(1));
      expect(clients.lastDraftNote, contains('Фамилия не указана'));
      expect(
        detail.events.any(
          (event) =>
              event.type == LoginLeadEventType.converted &&
              event.body.contains('Фамилия не указана'),
        ),
        isTrue,
      );
    });

    test('не создаёт дубль по телефону', () async {
      clients.users.add(_user(_clientId, 'client', phone: '+79990000000'));
      await expectLater(
        service.convert(
          _leadId,
          actor: _user(_managerId, 'manager'),
          audit: _audit(_managerId),
          password: 'StrongPass1!',
          firstName: 'Иван',
          lastName: 'Петров',
        ),
        throwsA(isA<ConflictException>()),
      );
    });
  });
}

AuditContext _audit(String actorId) {
  return AuditContext(actorId: actorId, actorRole: 'manager');
}

User _user(String id, String role, {String? phone}) {
  return User(
    id: id,
    passwordHash: '',
    firstName: 'Тест',
    lastName: role,
    phone: phone,
    roles: [Role(id: role, name: role, title: role)],
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );
}

LoginLead _copy(
  LoginLead lead, {
  int? status,
  String? assigneeId,
  String? clientId,
  String? clientName,
  String? trialLessonId,
  DateTime? nextContactAt,
  DateTime? updatedAt,
}) {
  return LoginLead(
    id: lead.id,
    name: lead.name,
    phone: lead.phone,
    direction: lead.direction,
    comment: lead.comment,
    consent: lead.consent,
    status: status ?? lead.status,
    assigneeId: assigneeId,
    assigneeName: assigneeId == null ? null : 'Менеджер',
    clientId: clientId,
    clientName: clientName,
    trialLessonId: trialLessonId,
    nextContactAt: nextContactAt,
    createdAt: lead.createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
  );
}

class _FakeLeadRepository implements LoginLeadRepository {
  final List<LoginLead> items = [
    LoginLead(
      id: _leadId,
      name: 'Иван',
      phone: '+79990000000',
      direction: 'Йога',
      consent: true,
      status: LoginLeadStatus.newLead.value,
      createdAt: DateTime.utc(2026, 12, 13),
      updatedAt: DateTime.utc(2026, 12, 13),
    ),
  ];
  final Map<String, List<LoginLeadEvent>> _events = {};

  List<LoginLeadEvent> eventsFor(String id) => _events[id] ?? const [];

  int get _nextId => items.length + 10;

  @override
  Future<LoginLead> create(LoginLead lead) async {
    final created = LoginLead(
      id: '00000000-0000-4000-8000-0000000000${_nextId.toString().padLeft(2, '0')}',
      name: lead.name,
      phone: lead.phone,
      direction: lead.direction,
      comment: lead.comment,
      consent: lead.consent,
      createdAt: DateTime.utc(2026, 12, 13),
      updatedAt: DateTime.utc(2026, 12, 13),
    );
    items.add(created);
    _events[created.id!] = [
      LoginLeadEvent(
        id: 'e-created',
        leadId: created.id!,
        type: LoginLeadEventType.created,
        newStatus: LoginLeadStatus.newLead.value,
        createdAt: DateTime.utc(2026, 12, 13),
      ),
    ];
    return created;
  }

  @override
  Future<List<LoginLead>> getAll({
    int? status,
    String? search,
    String? assigneeId,
  }) async {
    return [
      for (final lead in items)
        if (status == null || lead.status == status)
          if (search == null ||
              lead.name.contains(search) ||
              lead.phone.contains(search))
            if (assigneeId == null || lead.assigneeId == assigneeId) lead,
    ];
  }

  @override
  Future<LoginLead?> getById(String id) async => _find(id);

  @override
  Future<List<LoginLeadEvent>> getEvents(String id) async {
    final list = List<LoginLeadEvent>.of(eventsFor(id));
    return list.reversed.toList();
  }

  @override
  Future<List<LoginLeadTrialOption>> listTrialOptions() async {
    return const [
      LoginLeadTrialOption(
        lessonId: _lessonId,
        slotId: _slotId,
        trainerName: 'Тренер',
        startAt: null,
        capacity: 1,
        bookedCount: 0,
      ),
    ];
  }

  @override
  Future<LoginLead?> updateWorkflow(
    String id, {
    required User actor,
    int? status,
    bool assigneeProvided = false,
    String? assigneeId,
    bool nextContactProvided = false,
    DateTime? nextContactAt,
  }) async {
    final index = items.indexWhere((lead) => lead.id == id);
    if (index < 0) return null;
    final old = items[index];
    final updated = _copy(
      old,
      status: status,
      assigneeId: assigneeProvided ? assigneeId : old.assigneeId,
      clientId: old.clientId,
      clientName: old.clientName,
      nextContactAt: nextContactProvided ? nextContactAt : old.nextContactAt,
    );
    items[index] = updated;
    final events = _events.putIfAbsent(id, () => []);
    if (status != null && status != old.status) {
      events.add(
        LoginLeadEvent(
          id: 'e-status-${events.length}',
          leadId: id,
          type: LoginLeadEventType.statusChanged,
          oldStatus: old.status,
          newStatus: status,
          actorId: actor.id,
          createdAt: DateTime.now(),
        ),
      );
    }
    if (assigneeProvided && assigneeId != old.assigneeId) {
      events.add(
        LoginLeadEvent(
          id: 'e-assignee-${events.length}',
          leadId: id,
          type: LoginLeadEventType.assigneeChanged,
          actorId: actor.id,
          createdAt: DateTime.now(),
        ),
      );
    }
    return updated;
  }

  @override
  Future<LoginLead?> addComment(
    String id, {
    required User actor,
    required String body,
  }) async {
    final index = items.indexWhere((lead) => lead.id == id);
    if (index < 0) return null;
    items[index] = _copy(items[index], updatedAt: DateTime.now());
    _events.putIfAbsent(id, () => []).add(
      LoginLeadEvent(
        id: 'e-comment-${eventsFor(id).length}',
        leadId: id,
        type: LoginLeadEventType.comment,
        body: body,
        actorId: actor.id,
        createdAt: DateTime.now(),
      ),
    );
    return items[index];
  }

  @override
  Future<LoginLead?> bookTrial(
    String id, {
    required User actor,
    required String lessonId,
  }) async {
    final index = items.indexWhere((lead) => lead.id == id);
    if (index < 0) return null;
    final old = items[index];
    items[index] = _copy(
      old,
      status: LoginLeadStatus.trialBooked.value,
      trialLessonId: lessonId,
      clientId: old.clientId,
      clientName: old.clientName,
    );
    _events.putIfAbsent(id, () => []).add(
      LoginLeadEvent(
        id: 'e-trial-${eventsFor(id).length}',
        leadId: id,
        type: LoginLeadEventType.trialBooked,
        newStatus: LoginLeadStatus.trialBooked.value,
        actorId: actor.id,
        createdAt: DateTime.now(),
      ),
    );
    return items[index];
  }

  @override
  Future<LoginLead?> linkClient(
    String id, {
    required User actor,
    required String clientId,
    String? note,
  }) async {
    final index = items.indexWhere((lead) => lead.id == id);
    if (index < 0) return null;
    final old = items[index];
    items[index] = _copy(
      old,
      clientId: clientId,
      clientName: 'Клиент',
      updatedAt: DateTime.now(),
    );
    _events.putIfAbsent(id, () => []).add(
      LoginLeadEvent(
        id: 'e-convert-${eventsFor(id).length}',
        leadId: id,
        type: LoginLeadEventType.converted,
        body: note == null
            ? 'Связан с клиентом'
            : 'Связан с клиентом. $note',
        actorId: actor.id,
        createdAt: DateTime.now(),
      ),
    );
    return items[index];
  }

  @override
  Future<LoginLead?> setProcessed(
    String id, {
    required bool processed,
    required User actor,
  }) {
    return updateWorkflow(
      id,
      actor: actor,
      status: processed
          ? LoginLeadStatus.contacted.value
          : LoginLeadStatus.newLead.value,
    );
  }

  LoginLead? _find(String id) {
    for (final lead in items) {
      if (lead.id == id) return lead;
    }
    return null;
  }
}

class _FakeClientDirectory implements LeadClientDirectory {
  final List<User> users = [];
  final List<User> created = [];
  String? lastDraftNote;

  @override
  Future<User> createClient(
    LeadClientDraft draft, {
    required AuditContext audit,
  }) async {
    lastDraftNote = draft.note;
    final user = _user(
      _clientId,
      'client',
      phone: draft.phone,
    ).copyWith(
      firstName: draft.firstName,
      lastName: draft.lastName,
      email: draft.email,
    );
    users.add(user);
    created.add(user);
    return user;
  }

  @override
  Future<User?> findByIdentifier(String identifier) async {
    for (final user in users) {
      if (user.phone == identifier || user.email == identifier) return user;
    }
    return null;
  }

  @override
  Future<User?> getById(String id) async {
    for (final user in users) {
      if (user.id == id) return user;
    }
    return null;
  }

  @override
  Future<List<User>> listManagers() async => [
    for (final user in users)
      if (user.roles.any((role) => role.name == 'manager')) user,
  ];
}
