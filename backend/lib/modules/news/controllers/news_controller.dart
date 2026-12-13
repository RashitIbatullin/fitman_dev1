import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/news/services/news_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';

class NewsController {
  NewsController(this._service);

  final NewsService _service;

  Future<Response> getPublic(Request request) async {
    try {
      final news = await _service.getAll(publishedOnly: true);
      return _json([for (final item in news) item.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> getAll(Request request) async {
    try {
      _requireAdmin(request);
      final news = await _service.getAll();
      return _json([for (final item in news) item.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> create(Request request) async {
    try {
      _requireAdmin(request);
      final data = await _readJson(request);
      final news = await _service.create(
        title: data['title']?.toString() ?? '',
        body: data['body']?.toString() ?? '',
        isPublished: data['is_published'] == true,
      );
      return _json(news.toJson(), status: 201);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> update(Request request, String id) async {
    try {
      _requireAdmin(request);
      final data = await _readJson(request);
      final news = await _service.update(
        id,
        title: data['title']?.toString() ?? '',
        body: data['body']?.toString() ?? '',
        isPublished: data['is_published'] == true,
      );
      return _json(news.toJson());
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> delete(Request request, String id) async {
    try {
      _requireAdmin(request);
      await _service.delete(id);
      return Response(204);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Map<String, dynamic>> _readJson(Request request) async {
    final raw = jsonDecode(await request.readAsString());
    if (raw is! Map<String, dynamic>) {
      throw const ValidationException('Ожидается JSON-объект');
    }
    return raw;
  }

  User _requireAdmin(Request request) {
    final user = request.context['user'] as User?;
    if (user == null) {
      throw const UnauthorizedException('Требуется авторизация');
    }
    if (!AccessPolicy.isAdmin(user)) {
      throw const ForbiddenException('Доступно только администратору');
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
