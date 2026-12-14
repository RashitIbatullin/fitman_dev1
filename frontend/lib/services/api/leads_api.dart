import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

class LeadsApiService extends BaseApiService {
  LeadsApiService({super.client});

  Future<void> createLead({
    required String name,
    required String phone,
    required String direction,
    required String comment,
    required bool consent,
  }) async {
    await post(
      '/api/public/leads',
      body: {
        'name': name,
        'phone': phone,
        'direction': direction,
        'comment': comment,
        'consent': consent,
      },
    );
  }

  Future<List<LoginLead>> getAdminLeads({
    int? status,
    String? search,
    String? assigneeId,
  }) async {
    final query = <String, String>{
      if (status != null) 'status': '$status',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (assigneeId != null && assigneeId.isNotEmpty)
        'assigneeId': assigneeId,
    };
    final data = await get(
      '/api/admin/leads',
      queryParams: query.isEmpty ? null : query,
    );
    return [
      for (final item in (data as List))
        LoginLead.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<LoginLeadDetail> getAdminLead(String id) async {
    final data = await get('/api/admin/leads/$id');
    return LoginLeadDetail.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<LoginLead> updateAdminLead(
    String id, {
    int? status,
    bool assigneeProvided = false,
    String? assigneeId,
    bool nextContactProvided = false,
    DateTime? nextContactAt,
  }) async {
    final data = await put(
      '/api/admin/leads/$id',
      body: {
        'status': ?status,
        if (assigneeProvided) 'assigneeId': assigneeId,
        if (nextContactProvided)
          'nextContactAt': nextContactAt?.toUtc().toIso8601String(),
      },
    );
    return LoginLead.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<LoginLeadDetail> addLeadComment(String id, String body) async {
    final data = await post('/api/admin/leads/$id/comments', body: {'body': body});
    return LoginLeadDetail.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<LoginLeadTrialOption>> getLeadTrialOptions(String id) async {
    final data = await get('/api/admin/leads/$id/trial-options');
    return [
      for (final item in (data as List))
        LoginLeadTrialOption.fromJson(
          Map<String, dynamic>.from(item as Map),
        ),
    ];
  }

  Future<User?> getLeadClientCandidate(String id) async {
    final data = await get('/api/admin/leads/$id/client-candidate');
    final map = Map<String, dynamic>.from(data as Map);
    final user = map['user'];
    if (user == null) return null;
    return User.fromJson(Map<String, dynamic>.from(user as Map));
  }

  Future<LoginLeadDetail> bookLeadTrial(String id, String lessonId) async {
    final data = await post(
      '/api/admin/leads/$id/book-trial',
      body: {'lessonId': lessonId},
    );
    return LoginLeadDetail.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<LoginLeadDetail> convertLead(
    String id, {
    String? userId,
    String? password,
    String? email,
    String? firstName,
    String? lastName,
  }) async {
    final data = await post(
      '/api/admin/leads/$id/convert',
      body: {
        'userId': ?userId,
        'password': ?password,
        'email': ?email,
        'firstName': ?firstName,
        'lastName': ?lastName,
      },
    );
    return LoginLeadDetail.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<User>> getLeadManagers() async {
    final data = await get('/api/admin/leads/managers');
    final map = Map<String, dynamic>.from(data as Map);
    return [
      for (final item in (map['managers'] as List))
        User.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  /// Совместимость со старым экраном; новый UI использует [updateAdminLead].
  Future<LoginLead> setLeadProcessed(String id, bool processed) async {
    final data = await put(
      '/api/admin/leads/$id/process',
      body: {'processed': processed},
    );
    return LoginLead.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
