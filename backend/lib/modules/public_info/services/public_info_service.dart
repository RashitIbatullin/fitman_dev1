import 'package:fitman_backend/modules/public_info/repositories/public_info_repository.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_common/fitman_common.dart';

/// Публичная информация страницы входа.
class PublicInfoService {
  PublicInfoService(this._repository);

  final PublicInfoRepository _repository;

  Future<CenterLoad> getCenterLoad() => _repository.getCenterLoad();

  Future<PublicSchedule> getSchedule({String? date}) {
    if (date != null) {
      final isDate =
          RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) &&
          DateTime.tryParse(date) != null;
      if (!isDate) {
        throw const ValidationException(
          'Дата расписания должна быть в формате YYYY-MM-DD',
        );
      }
    }
    return _repository.getSchedule(date: date);
  }

  Future<List<PublicDirection>> getDirections() => _repository.getDirections();

  Future<List<PublicScheduleLesson>> getUpcomingLessons({int limit = 3}) {
    return _repository.getUpcomingLessons(limit: limit);
  }

  Future<List<PublicStaffMember>> getStaff() => _repository.getStaff();
}
