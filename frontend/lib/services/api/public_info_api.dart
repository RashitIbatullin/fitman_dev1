import 'package:fitman_common/fitman_common.dart';
import 'package:http/http.dart' as http;

import 'base_api.dart';

/// Публичные данные страницы входа: загрузка центра и расписание.
class PublicInfoApiService extends BaseApiService {
  PublicInfoApiService({super.client});

  Future<CenterLoad> getCenterLoad() async {
    final data = await get('/api/public/center-load');
    return CenterLoad.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<PublicSchedule> getSchedule(DateTime date) async {
    final data = await get(
      '/api/public/schedule',
      queryParams: {'date': _dateKey(date)},
    );
    return PublicSchedule.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<PublicDirection>> getDirections() async {
    final data = await get('/api/public/directions');
    return [
      for (final item in (data as List))
        PublicDirection.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<List<PublicScheduleLesson>> getUpcomingLessons({int limit = 3}) async {
    final data = await get(
      '/api/public/upcoming-lessons',
      queryParams: {'limit': '$limit'},
    );
    return [
      for (final item in (data as List))
        PublicScheduleLesson.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<List<PublicStaffMember>> getStaff() async {
    final data = await get('/api/public/staff');
    return [
      for (final item in (data as List))
        PublicStaffMember.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<List<CenterPhoto>> getCenterPhotos() async {
    final data = await get('/api/public/center-photos');
    return [
      for (final item in (data as List))
        CenterPhoto.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<CenterPhoto> uploadCenterPhoto(
    List<int> photoBytes,
    String fileName, {
    String caption = '',
  }) async {
    final file = http.MultipartFile.fromBytes(
      'photo',
      photoBytes,
      filename: fileName,
    );
    final data = await multipartPost(
      '/api/admin/center-photos',
      fields: {'caption': caption},
      file: file,
    );
    return CenterPhoto.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteCenterPhoto(String id) async {
    await delete('/api/admin/center-photos/$id');
  }

  String _dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
