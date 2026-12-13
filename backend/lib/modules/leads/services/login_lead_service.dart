import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/modules/leads/repositories/login_lead_repository.dart';
import 'package:fitman_common/fitman_common.dart';

class LoginLeadService {
  LoginLeadService(this._repository);

  static const int maxNameLength = 120;
  static const int maxPhoneLength = 40;
  static const int maxCommentLength = 1000;

  final LoginLeadRepository _repository;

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

  Future<List<LoginLead>> getAll() => _repository.getAll();

  Future<LoginLead> setProcessed(
    String id, {
    required bool processed,
    required String actorId,
  }) async {
    final updated = await _repository.setProcessed(
      id,
      processed: processed,
      actorId: actorId,
    );
    if (updated == null) {
      throw const NotFoundException('Заявка не найдена');
    }
    return updated;
  }
}
