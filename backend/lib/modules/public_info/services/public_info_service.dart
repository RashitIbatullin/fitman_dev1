import 'package:fitman_backend/modules/public_info/repositories/public_info_repository.dart';
import 'package:fitman_common/fitman_common.dart';

/// Публичная информация страницы входа.
class PublicInfoService {
  PublicInfoService(this._repository);

  final PublicInfoRepository _repository;

  Future<CenterLoad> getCenterLoad() => _repository.getCenterLoad();

  Future<PublicTodaySchedule> getTodaySchedule() =>
      _repository.getTodaySchedule();
}
