import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import 'competency_screen.dart';

/// Список сотрудников, чьи компетенции ТО можно посмотреть из каталогов.
class CompetencyEmployeeListScreen extends StatefulWidget {
  const CompetencyEmployeeListScreen({super.key});

  @override
  State<CompetencyEmployeeListScreen> createState() =>
      _CompetencyEmployeeListScreenState();
}

class _CompetencyEmployeeListScreenState
    extends State<CompetencyEmployeeListScreen> {
  late final Future<List<User>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = ApiService.getUsers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Компетенции')),
      body: FutureBuilder<List<User>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Не удалось загрузить сотрудников: ${snapshot.error}'),
            );
          }
          const staffRoles = {'admin', 'manager', 'trainer', 'instructor'};
          final users = (snapshot.data ?? const <User>[])
              .where(
                (user) =>
                    user.archivedAt == null &&
                    user.roles.any((role) => staffRoles.contains(role.name)),
              )
              .toList();
          if (users.isEmpty) {
            return const Center(child: Text('Сотрудников пока нет'));
          }
          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(user.fullName),
                subtitle: Text(
                  user.roles.map((role) => role.title).join(', '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (context) => CompetencyScreen(
                        employeeId: user.id,
                        employeeName: user.shortName,
                        canEdit: true,
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
