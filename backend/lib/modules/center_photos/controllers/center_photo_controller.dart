import 'dart:convert';

import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/center_photos/services/center_photo_service.dart';
import 'package:fitman_backend/security/access_policy.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_multipart/shelf_multipart.dart';

/// Публичное чтение и админская загрузка фотографий «О центре».
class CenterPhotoController {
  CenterPhotoController(this._service);

  final CenterPhotoService _service;

  Future<Response> getPublic(Request request) async {
    try {
      final photos = await _service.getPublic();
      return _json([for (final photo in photos) photo.toJson()]);
    } on AppException {
      rethrow;
    } catch (error, stackTrace) {
      throw InternalException(cause: error, stackTrace: stackTrace);
    }
  }

  Future<Response> upload(Request request) async {
    try {
      final user = _requireAdmin(request);
      final form = request.formData();
      if (form == null) {
        throw const ValidationException('Ожидается multipart/form-data');
      }
      String? fileName;
      List<int>? fileBytes;
      var caption = '';
      await for (final part in form.formData) {
        if (part.name == 'photo') {
          fileName = part.filename;
          fileBytes = await part.part.readBytes();
        } else if (part.name == 'caption') {
          caption = await part.part.readString();
        }
      }
      if (fileBytes == null || fileName == null) {
        throw const ValidationException('Выберите фотографию');
      }
      final photo = await _service.upload(
        fileBytes: fileBytes,
        fileName: fileName,
        actorId: user.id,
        caption: caption,
      );
      return _json(photo.toJson(), status: 201);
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
