import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../../../services/api_service.dart';

/// Результат выбора сотрудника в попапе.
class ClientStaffPickResult {
  const ClientStaffPickResult({this.user, required this.createChat});

  /// Выбранный сотрудник; `null` — снять назначение.
  final User? user;

  /// Нужно ли автоматически создать чат с выбранным сотрудником.
  final bool createChat;
}

/// Попап выбора сотрудника (менеджера, тренера, инструктора) для клиента.
///
/// Показывает список сотрудников с ролью [roleName] и переключатель
/// «Создать чат» (включён по умолчанию).
class ClientStaffPickerDialog extends StatefulWidget {
  const ClientStaffPickerDialog({
    super.key,
    required this.title,
    required this.roleName,
    required this.roleLabel,
    required this.allowUnassign,
    this.currentUserId,
  });

  final String title;
  final String roleName;
  final String roleLabel;
  final bool allowUnassign;
  final String? currentUserId;

  @override
  State<ClientStaffPickerDialog> createState() =>
      _ClientStaffPickerDialogState();
}

class _ClientStaffPickerDialogState extends State<ClientStaffPickerDialog> {
  bool _createChat = true;
  late final Future<List<User>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = ApiService.getUsers(role: widget.roleName);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 380,
        height: 420,
        child: Column(
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Создать чат'),
              value: _createChat,
              onChanged: (value) => setState(() => _createChat = value),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<List<User>>(
                future: _usersFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text('Ошибка загрузки: ${snapshot.error}'),
                    );
                  }
                  final users = (snapshot.data ?? const <User>[])
                      .where((user) => user.archivedAt == null)
                      .toList();
                  return ListView(
                    children: [
                      if (widget.allowUnassign)
                        ListTile(
                          leading: const Icon(Icons.person_off_outlined),
                          title: const Text('Не назначен'),
                          selected: widget.currentUserId == null,
                          onTap: () => Navigator.of(context).pop(
                            ClientStaffPickResult(
                              createChat: _createChat,
                            ),
                          ),
                        ),
                      if (users.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            'Нет сотрудников с ролью «${widget.roleLabel}»',
                          ),
                        ),
                      for (final user in users)
                        ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: Text(user.fullName),
                          subtitle: user.phone == null
                              ? null
                              : Text(user.phone!),
                          selected: user.id == widget.currentUserId,
                          onTap: () => Navigator.of(context).pop(
                            ClientStaffPickResult(
                              user: user,
                              createChat: _createChat,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
      ],
    );
  }
}
