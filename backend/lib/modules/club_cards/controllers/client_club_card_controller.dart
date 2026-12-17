import 'dart:convert';

import 'package:fitman_backend/audit/audit_context.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/club_cards/club_card_inputs.dart';
import 'package:fitman_backend/modules/club_cards/services/client_club_card_service.dart';
import 'package:fitman_backend/modules/club_cards/services/club_card_qr_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

/// HTTP-слой выпущенных клубных карт, их операций и QR.
class ClientClubCardController {
  ClientClubCardController(this._service, this._qrService);

  final ClientClubCardService _service;
  final ClubCardQrService _qrService;

  Future<Response> list(Request request) async {
    try {
      _currentUser(request);
      final query = request.url.queryParameters;
      final status = ClubCardInputParser.optionalInteger(
        query['status'],
        'status',
      );
      final cards = await _service.getAll(
        clientId: query['clientId'],
        status: status,
        archived: query['archived'] == 'true',
        search: query['search'],
      );
      return _json([for (final card in cards) card.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getById(Request request, String id) async {
    try {
      _currentUser(request);
      final card = await _service.getById(id);
      if (card == null) {
        throw const NotFoundException('Клубная карта не найдена');
      }
      return _json(card.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> issue(Request request) async {
    try {
      final user = _currentUser(request);
      final input = ClubCardIssueInput.fromJson(await _readJson(request));
      final created = await _service.issue(
        input,
        audit: AuditContext.fromRequest(request, user: user),
      );
      return _json(created.toJson(), status: 201);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> activate(Request request, String id) async {
    return _action(request, (audit) => _service.activate(id, audit: audit));
  }

  Future<Response> freeze(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      return _service.freeze(
        id,
        days: ClubCardInputParser.optionalInteger(data['days'], 'days') ?? 0,
        reason: data['reason']?.toString(),
        audit: audit,
      );
    });
  }

  Future<Response> unfreeze(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      return _service.unfreeze(
        id,
        reason: data['reason']?.toString(),
        audit: audit,
      );
    });
  }

  Future<Response> extend(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      return _service.extend(
        id,
        days: ClubCardInputParser.optionalInteger(data['days'], 'days') ?? 0,
        reason: data['reason']?.toString(),
        audit: audit,
      );
    });
  }

  Future<Response> block(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      return _service.block(
        id,
        reason: data['reason']?.toString() ?? '',
        audit: audit,
      );
    });
  }

  Future<Response> unblock(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      return _service.unblock(
        id,
        reason: data['reason']?.toString(),
        audit: audit,
      );
    });
  }

  Future<Response> close(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      return _service.close(
        id,
        reason: data['reason']?.toString() ?? '',
        audit: audit,
      );
    });
  }

  Future<Response> archive(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      return _service.archive(
        id,
        reason: data['reason']?.toString() ?? '',
        audit: audit,
      );
    });
  }

  Future<Response> unarchive(Request request, String id) async {
    return _action(request, (audit) => _service.unarchive(id, audit: audit));
  }

  Future<Response> registerPayment(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      final source = ClubCardInputParser.optionalInteger(
        data['paymentSource'],
        'paymentSource',
      );
      if (source == null) {
        throw const ValidationException('Укажите способ оплаты');
      }
      return _service.registerPayment(
        id,
        paymentSource: source,
        documentNumber: data['documentNumber']?.toString(),
        audit: audit,
      );
    });
  }

  Future<Response> consume(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      return _service.consume(
        id,
        serviceId: data['serviceId']?.toString() ?? '',
        quantity:
            ClubCardInputParser.optionalInteger(data['quantity'], 'quantity') ??
            1,
        reason: data['reason']?.toString(),
        audit: audit,
      );
    });
  }

  Future<Response> restore(Request request, String id) async {
    return _action(request, (audit) async {
      final data = await _readJson(request);
      return _service.restore(
        id,
        serviceId: data['serviceId']?.toString() ?? '',
        quantity:
            ClubCardInputParser.optionalInteger(data['quantity'], 'quantity') ??
            1,
        reason: data['reason']?.toString(),
        audit: audit,
      );
    });
  }

  Future<Response> qr(Request request, String id) async {
    try {
      _currentUser(request);
      final token = await _qrService.issueForCard(id);
      return _json(token.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> validateQr(Request request) async {
    try {
      _currentUser(request);
      final data = await _readJson(request);
      final token = data['token']?.toString().trim() ?? '';
      if (token.isEmpty) {
        throw const ValidationException('Укажите QR-токен');
      }
      final result = await _qrService.validate(token);
      return _json(result.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> listMine(Request request) async {
    try {
      final user = _currentUser(request);
      final cards = await _service.getAll(clientId: user.id, archived: false);
      return _json([for (final card in cards) card.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getMine(Request request, String id) async {
    try {
      final user = _currentUser(request);
      final card = await _requireOwnCard(id, user.id);
      return _json(card.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> qrMine(Request request, String id) async {
    try {
      final user = _currentUser(request);
      await _requireOwnCard(id, user.id);
      final token = await _qrService.issueForCard(id);
      return _json(token.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<ClientClubCard> _requireOwnCard(String id, String userId) async {
    final card = await _service.getById(id);
    if (card == null) {
      throw const NotFoundException('Клубная карта не найдена');
    }
    if (card.clientId != userId) {
      throw const ForbiddenException('Нет доступа к чужой клубной карте');
    }
    return card;
  }

  Future<Response> _action(
    Request request,
    Future<ClientClubCard> Function(AuditContext audit) action,
  ) async {
    try {
      final user = _currentUser(request);
      final card = await action(AuditContext.fromRequest(request, user: user));
      return _json(card.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Map<String, dynamic>> _readJson(Request request) async {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) return const <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const ValidationException('Ожидается JSON-объект');
      }
      return decoded;
    } on FormatException {
      throw const ValidationException('Некорректный JSON');
    }
  }

  User _currentUser(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    return user;
  }

  Response _json(Object body, {int status = 200}) {
    return Response(
      status,
      body: jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
