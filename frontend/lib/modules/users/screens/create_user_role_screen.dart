import 'package:flutter/material.dart';

/// Экран выбора роли перед созданием пользователя администратором
/// или менеджером.
class CreateUserRoleScreen extends StatefulWidget {
  const CreateUserRoleScreen({super.key, required this.allowedRoleNames});

  /// Роли, которые разрешено назначить текущему пользователю.
  final List<String> allowedRoleNames;

  @override
  State<CreateUserRoleScreen> createState() => _CreateUserRoleScreenState();
}

class _CreateUserRoleScreenState extends State<CreateUserRoleScreen> {
  String? _selectedRole;

  static const _roles = [
    _RoleOption('client', 'Клиент', Icons.person_outline),
    _RoleOption('instructor', 'Инструктор', Icons.groups_outlined),
    _RoleOption('trainer', 'Тренер', Icons.fitness_center),
    _RoleOption('manager', 'Менеджер', Icons.support_agent),
    _RoleOption('executor', 'Исполнитель услуг', Icons.spa_outlined),
    _RoleOption('admin', 'Администратор', Icons.admin_panel_settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final roles = _roles
        .where((role) => widget.allowedRoleNames.contains(role.name))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Выбор роли')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  Text(
                    'Выберите роль нового пользователя',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: _selectedRole,
                    decoration: const InputDecoration(
                      labelText: 'Роль',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.work_outline),
                    ),
                    hint: const Text('Выберите роль'),
                    items: [
                      for (final role in roles)
                        DropdownMenuItem(
                          value: role.name,
                          child: Row(
                            children: [
                              Icon(role.icon, size: 20, color: scheme.outline),
                              const SizedBox(width: 8),
                              Text(role.title),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _selectedRole = value),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Отмена'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _selectedRole == null
                          ? null
                          : () => Navigator.pop(context, _selectedRole),
                      child: const Text('Дальше'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleOption {
  const _RoleOption(this.name, this.title, this.icon);

  final String name;
  final String title;
  final IconData icon;
}
