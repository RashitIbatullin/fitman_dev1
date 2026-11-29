import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/permissions_api.dart';
import '../providers/permissions_provider.dart';

/// Экран администратора: матрица прав ролей и персональные исключения.
class PermissionsMatrixScreen extends ConsumerStatefulWidget {
  const PermissionsMatrixScreen({super.key});

  @override
  ConsumerState<PermissionsMatrixScreen> createState() =>
      _PermissionsMatrixScreenState();
}

class _PermissionsMatrixScreenState
    extends ConsumerState<PermissionsMatrixScreen> {
  String? _selectedUserId;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Права доступа'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Роли'),
              Tab(text: 'Персональные права'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const _RolesTab(),
            _PersonalTab(
              selectedUserId: _selectedUserId,
              onUserSelected: (userId) {
                setState(() => _selectedUserId = userId);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RolesTab extends ConsumerWidget {
  const _RolesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matrixAsync = ref.watch(permissionMatrixProvider);

    return matrixAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _ErrorView(
        message: 'Не удалось загрузить матрицу прав',
        details: error.toString(),
        onRetry: () => ref.invalidate(permissionMatrixProvider),
      ),
      data: (matrix) {
        final groups = matrix.groups;
        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            const _Hint(
              'Отметьте право для каждой роли. Изменения сохраняются сразу; '
              'администратор всегда имеет полный доступ.',
            ),
            for (var index = 0; index < groups.length; index++)
              _RoleGroupCard(
                matrix: matrix,
                group: groups[index],
                initiallyExpanded: index == 0,
              ),
          ],
        );
      },
    );
  }
}

class _RoleGroupCard extends ConsumerWidget {
  const _RoleGroupCard({
    required this.matrix,
    required this.group,
    required this.initiallyExpanded,
  });

  final PermissionMatrix matrix;
  final String group;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permissions = matrix.permissionsOf(group);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        title: Text(group),
        subtitle: Text('${permissions.length} прав'),
        children: [
          for (final permission in permissions)
            _PermissionRow(matrix: matrix, permission: permission),
        ],
      ),
    );
  }
}

class _PermissionRow extends ConsumerWidget {
  const _PermissionRow({required this.matrix, required this.permission});

  final PermissionMatrix matrix;
  final PermissionInfo permission;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(permission.title, style: theme.textTheme.bodyLarge),
          if (permission.description != null)
            Text(
              permission.description!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final role in matrix.roles)
                FilterChip(
                  label: Text(
                    role.title,
                    style: const TextStyle(fontSize: 11),
                  ),
                  selected: matrix.allowed(role.name, permission.code),
                  visualDensity: VisualDensity.compact,
                  onSelected: (allowed) async {
                    try {
                      await ref
                          .read(permissionMatrixProvider.notifier)
                          .toggle(
                            role: role.name,
                            permission: permission.code,
                            allowed: allowed,
                          );
                    } catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Не удалось сохранить право: $error'),
                        ),
                      );
                    }
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PersonalTab extends ConsumerWidget {
  const _PersonalTab({
    required this.selectedUserId,
    required this.onUserSelected,
  });

  final String? selectedUserId;
  final ValueChanged<String?> onUserSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(permissionUsersProvider);

    return usersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _ErrorView(
        message: 'Не удалось загрузить пользователей',
        details: error.toString(),
        onRetry: () => ref.invalidate(permissionUsersProvider),
      ),
      data: (users) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: DropdownButtonFormField<String>(
                initialValue: selectedUserId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Пользователь',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final user in users)
                    DropdownMenuItem(
                      value: user.id,
                      child: Text(
                        _userLabel(user),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: onUserSelected,
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: _Hint(
                'Личное право перекрывает роль: можно выдать недостающее '
                'или отозвать лишнее. Сброс возвращает права роли.',
              ),
            ),
            Expanded(
              child: selectedUserId == null
                  ? const Center(
                      child: Text('Выберите пользователя'),
                    )
                  : _UserPermissionsBody(userId: selectedUserId!),
            ),
          ],
        );
      },
    );
  }
}

class _UserPermissionsBody extends ConsumerWidget {
  const _UserPermissionsBody({required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewAsync = ref.watch(userPermissionsProvider(userId));
    final matrix = ref.watch(permissionMatrixProvider).valueOrNull;

    return viewAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _ErrorView(
        message: 'Не удалось загрузить права пользователя',
        details: error.toString(),
        onRetry: () => ref.invalidate(userPermissionsProvider(userId)),
      ),
      data: (view) {
        final groups = matrix?.groups ?? const ['Права'];
        final permissions = matrix?.permissions ??
            [
              for (final code in view.effective)
                PermissionInfo(code: code, title: code, group: 'Права'),
            ];

        return ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final role in view.roles)
                  Chip(
                    avatar: const Icon(Icons.badge_outlined, size: 16),
                    label: Text(_roleTitle(matrix, role)),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            for (final group in groups)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  initiallyExpanded: group == groups.first,
                  title: Text(group),
                  children: [
                    for (final permission in permissions)
                      if (permission.group == group)
                        _UserPermissionRow(
                          userId: userId,
                          permission: permission,
                          view: view,
                        ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  String _roleTitle(PermissionMatrix? matrix, String roleName) {
    if (matrix != null) {
      for (final role in matrix.roles) {
        if (role.name == roleName) return role.title;
      }
    }
    return roleName;
  }
}

class _UserPermissionRow extends ConsumerWidget {
  const _UserPermissionRow({
    required this.userId,
    required this.permission,
    required this.view,
  });

  final String userId;
  final PermissionInfo permission;
  final UserPermissionView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final override = view.overrideFor(permission.code);
    final effective = view.effective.contains(permission.code);
    final theme = Theme.of(context);

    return ListTile(
      dense: true,
      title: Text(permission.title),
      subtitle: override == null
          ? const Text('Право роли')
          : Text(
              override.allowed ? 'Личное разрешение' : 'Личный запрет',
              style: TextStyle(
                color: override.allowed
                    ? Colors.green.shade700
                    : theme.colorScheme.error,
              ),
            ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (override != null)
            IconButton(
              tooltip: 'Сбросить личное право',
              icon: const Icon(Icons.restart_alt),
              onPressed: () async {
                try {
                  await ref
                      .read(permissionsApiProvider)
                      .removeUserOverride(
                        userId: userId,
                        permission: permission.code,
                      );
                  ref.invalidate(userPermissionsProvider(userId));
                } catch (error) {
                  if (!context.mounted) return;
                  _showError(context, error);
                }
              },
            ),
          Switch(
            value: effective,
            onChanged: (allowed) async {
              final reason = await _askReason(
                context,
                allowed ? 'Выдать право' : 'Отозвать право',
                permission.title,
              );
              if (reason == null) return;

              try {
                await ref.read(permissionsApiProvider).setUserOverride(
                      userId: userId,
                      permission: permission.code,
                      allowed: allowed,
                      reason: reason,
                    );
                ref.invalidate(userPermissionsProvider(userId));
              } catch (error) {
                if (!context.mounted) return;
                _showError(context, error);
              }
            },
          ),
        ],
      ),
    );
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Не удалось сохранить право: $error')),
    );
  }
}

Future<String?> _askReason(
  BuildContext context,
  String title,
  String permissionTitle,
) async {
  final controller = TextEditingController();
  final result = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(permissionTitle),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Причина (необязательно)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(null),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Сохранить'),
          ),
        ],
      );
    },
  );
  controller.dispose();
  return result;
}

String _userLabel(User user) {
  final roles = user.roles.map((role) => role.name).join(', ');
  return roles.isEmpty ? user.fullName : '${user.fullName} ($roles)';
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({
    required this.message,
    required this.details,
    required this.onRetry,
  });

  final String message;
  final String details;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(
              details,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: onRetry, child: const Text('Повторить')),
          ],
        ),
      ),
    );
  }
}
