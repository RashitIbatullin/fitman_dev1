import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

final adminLeadsProvider = FutureProvider.autoDispose<List<LoginLead>>(
  (ref) => ApiService.getAdminLeads(),
);
