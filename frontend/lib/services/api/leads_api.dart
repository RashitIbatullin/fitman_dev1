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

  Future<List<LoginLead>> getAdminLeads() async {
    final data = await get('/api/admin/leads');
    return [
      for (final item in (data as List))
        LoginLead.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
  }

  Future<LoginLead> setLeadProcessed(String id, bool processed) async {
    final data = await put(
      '/api/admin/leads/$id/process',
      body: {'processed': processed},
    );
    return LoginLead.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
