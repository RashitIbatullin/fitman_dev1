import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/public_info/services/public_info_service.dart';
import 'package:shelf/shelf.dart';

/// Публичные данные без токена: загрузка центра и расписание на сегодня.
class PublicInfoController {
  PublicInfoController(this._service);

  final PublicInfoService _service;

  Future<Response> getCenterLoad(Request request) async {
    try {
      final data = await _service.getCenterLoad();
      return _json(data.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getTodaySchedule(Request request) async {
    try {
      final data = await _service.getTodaySchedule();
      return _json(data.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Response _json(Map<String, dynamic> body) {
    return Response.ok(
      jsonEncode(body),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
