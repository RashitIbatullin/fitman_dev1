import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/permissions_api.dart';
import '../providers/permissions_provider.dart';
import '../widgets/permissions_common.dart';

/// Права одной сущности по ролям сотрудников.
class PermissionResourceRolesScreen extends ConsumerWidget {
  const PermissionResourceRolesScreen({
    super.key,
    required this.resourceCode,
  });

  final String resourceCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matrixAsync = ref.watch(permissionMatrixProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(_findResource(matrixAsync.valueOrNull, resourceCode)?.title ??
            'Права'),
      ),
      body: matrixAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => PermissionsErrorView(
          message: 'Не удалось загрузить матрицу прав',
          details: error.toString(),
          onRetry: () => ref.invalidate(permissionMatrixProvider),
        ),
        data: (matrix) {
          final resource = _findResource(matrix, resourceCode);
          if (resource == null) {
            return const Center(child: Text('Сущность не найдена'));
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              const PermissionsHint(
                'Отметьте действия для каждой роли. Изменения сохраняются '
                'сразу; администратор всегда имеет полный доступ.',
              ),
              const SizedBox(height: 8),
              for (final permission in resource.permissions)
                _ActionCard(matrix: matrix, permission: permission),
            ],
          );
        },
      ),
    );
  }
}

class _ActionCard extends ConsumerWidget {
  const _ActionCard({required this.matrix, required this.permission});

  final PermissionMatrix matrix;
  final PermissionInfo permission;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              capitalizeAction(permission.actionTitleText),
              style: theme.textTheme.titleSmall,
            ),
            if (permission.description != null)
              Text(
                permission.description!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            const SizedBox(height: 8),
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
      ),
    );
  }
}

/// Личные права сотрудника на одну сущность.
class PermissionResourceUserScreen extends ConsumerWidget {
  const PermissionResourceUserScreen({
    super.key,
    required this.userId,
    required this.resourceCode,
    this.userLabel,
    this.clientMode = false,
  });

  final String userId;
  final String resourceCode;
  final String? userLabel;
  final bool clientMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewAsync = ref.watch(userPermissionsProvider(userId));
    final matrixAsync = ref.watch(permissionMatrixProvider);
    final matrix = matrixAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(
        title: Text(_findResource(matrix, resourceCode)?.title ?? 'Права'),
        bottom: userLabel == null
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(24),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    userLabel!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
      ),
      body: viewAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => PermissionsErrorView(
          message: 'Не удалось загрузить права пользователя',
          details: error.toString(),
          onRetry: () => ref.invalidate(userPermissionsProvider(userId)),
        ),
        data: (view) {
          final resource = _findResource(matrix, resourceCode);
          if (resource == null) {
            return const Center(child: CircularProgressIndicator());
          }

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
              PermissionsHint(
                clientMode
                    ? 'Просмотр и создание своих записей — базовые права '
                          'клиента. Дополнительно можно разрешить изменение '
                          'и удаление; сброс возвращает базовые права.'
                    : 'Личное право перекрывает роль: можно выдать '
                          'недостающее или отозвать лишнее. Сброс возвращает '
                          'права роли.',
              ),
              const SizedBox(height: 4),
              for (final permission in resource.permissions)
                if (clientMode &&
                    !clientPersonalPermissionCodes.contains(permission.code))
                  _FixedUserActionTile(permission: permission)
                else
                  _UserActionTile(
                    userId: userId,
                    permission: permission,
                    view: view,
                    clientMode: clientMode,
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _UserActionTile extends ConsumerWidget {
  const _UserActionTile({
    required this.userId,
    required this.permission,
    required this.view,
    this.clientMode = false,
  });

  final String userId;
  final PermissionInfo permission;
  final UserPermissionView view;
  final bool clientMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final override = view.overrideFor(permission.code);
    final effective = view.effective.contains(permission.code);
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(capitalizeAction(permission.actionTitleText)),
        subtitle: override == null
            ? Text(clientMode ? 'Не выдано' : 'Право роли')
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
                    await ref.read(permissionsApiProvider).removeUserOverride(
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
                final reason = await askPermissionReason(
                  context,
                  title: allowed ? 'Выдать право' : 'Отозвать право',
                  subject: '${permission.resourceTitleText}: '
                      '${permission.actionTitleText}',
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
      ),
    );
  }

  void _showError(BuildContext context, Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Не удалось сохранить право: $error')),
    );
  }
}

/// Базовое право клиента, которое нельзя менять персонально.
class _FixedUserActionTile extends StatelessWidget {
  const _FixedUserActionTile({required this.permission});

  final PermissionInfo permission;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(capitalizeAction(permission.actionTitleText)),
        subtitle: const Text('Базовое право клиента'),
        trailing: Icon(
          Icons.lock_outline,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

PermissionResource? _findResource(
  PermissionMatrix? matrix,
  String code,
) {
  if (matrix == null) return null;
  for (final resource in matrix.resources) {
    if (resource.code == code) return resource;
  }
  return null;
}

String _roleTitle(PermissionMatrix? matrix, String roleName) {
  if (matrix != null) {
    for (final role in matrix.roles) {
      if (role.name == roleName) return role.title;
    }
  }
  return roleName;
}
