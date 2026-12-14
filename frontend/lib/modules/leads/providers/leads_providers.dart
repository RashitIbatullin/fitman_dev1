import 'package:fitman_common/fitman_common.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api_service.dart';

/// Фильтр списка заявок. Пустой статус — все заявки.
class LeadsFilter {
  const LeadsFilter({this.status, this.search = ''});

  final int? status;
  final String search;

  LeadsFilter copyWith({int? status, String? search, bool clearStatus = false}) {
    return LeadsFilter(
      status: clearStatus ? null : (status ?? this.status),
      search: search ?? this.search,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is LeadsFilter && other.status == status && other.search == search;

  @override
  int get hashCode => Object.hash(status, search);
}

final adminLeadsProvider =
    FutureProvider.autoDispose.family<List<LoginLead>, LeadsFilter>(
      (ref, filter) => ApiService.getAdminLeads(
        status: filter.status,
        search: filter.search,
      ),
    );

final leadDetailProvider =
    FutureProvider.autoDispose.family<LoginLeadDetail, String>(
      (ref, id) => ApiService.getAdminLead(id),
    );

final leadTrialOptionsProvider =
    FutureProvider.autoDispose.family<List<LoginLeadTrialOption>, String>(
      (ref, id) => ApiService.getLeadTrialOptions(id),
    );

final leadManagersProvider = FutureProvider.autoDispose<List<User>>(
  (ref) => ApiService.getLeadManagers(),
);
