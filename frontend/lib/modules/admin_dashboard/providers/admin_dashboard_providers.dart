import 'package:fitman_app/services/api/admin_dashboard_api.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// HTTP-клиент сводки администратора.
final adminDashboardApiProvider = Provider<AdminDashboardApi>((ref) {
  return AdminDashboardApi();
});

/// Сводка для вкладки «Главное» администратора.
final adminDashboardSummaryProvider =
    FutureProvider.autoDispose<AdminDashboardSummary>((ref) {
      return ref.read(adminDashboardApiProvider).getSummary();
    });
