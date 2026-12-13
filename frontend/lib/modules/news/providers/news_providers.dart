import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

final publicNewsProvider = FutureProvider.autoDispose<List<LoginNews>>(
  (ref) => ApiService.getPublicNews(),
);

final adminNewsProvider = FutureProvider.autoDispose<List<LoginNews>>(
  (ref) => ApiService.getAdminNews(),
);
