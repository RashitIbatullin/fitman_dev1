import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../services/api/permissions_api.dart';
import '../providers/permissions_provider.dart';
import '../widgets/permissions_common.dart';
import 'permission_resource_screen.dart';

/// Экран администратора: права ролей и персональные исключения.
///
/// Сначала показывается список сущностей и каталогов; права на действия
/// открываются в карточке сущности.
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
      error: (error, stackTrace) => PermissionsErrorView(
        message: 'Не удалось загрузить матрицу прав',
        details: error.toString(),
        onRetry: () => ref.invalidate(permissionMatrixProvider),
      ),
      data: (matrix) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
          children: [
            const PermissionsHint(
              'Разверните раздел и выберите сущность, чтобы настроить права '
              'на действия. Изменения сохраняются сразу; администратор '
              'всегда имеет полный доступ.',
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _resetMatrix(context, ref),
                icon: const Icon(Icons.restart_alt),
                label: const Text('Сбросить к исходным'),
              ),
            ),
            for (final group in matrix.groups)
              _ResourceGroupCard(matrix: matrix, group: group),
            const SizedBox(height: 8),
            _FixedRightsCard(matrix: matrix),
          ],
        );
      },
    );
  }

  /// Возвращает права ролей и личные исключения к стартовым.
  Future<void> _resetMatrix(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmPermissionReset(
      context,
      title: 'Сбросить права к исходным?',
      message: 'Права всех ролей вернутся к исходным значениям, личные '
          'права всех сотрудников будут удалены. Отменить это действие '
          'нельзя.',
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(permissionsApiProvider).resetMatrix();
      ref.invalidate(permissionMatrixProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Матрица прав сброшена к исходным')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сбросить права: $error')),
      );
    }
  }
}

/// Справочная карточка: права исполнителя и клиента заданы кодом.
class _FixedRightsCard extends StatelessWidget {
  const _FixedRightsCard({required this.matrix});

  final PermissionMatrix matrix;

  @override
  Widget build(BuildContext context) {
    final entries = matrix.fixed.entries
        .where((entry) => entry.value.isNotEmpty)
        .toList();
    if (entries.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        leading: const Icon(Icons.lock_outline),
        title: const Text('Фиксированные права'),
        subtitle: const Text('Исполнитель и клиент — не настраиваются'),
        children: [
          for (final entry in entries)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _roleTitle(entry.key),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final code in entry.value)
                        Chip(
                          label: Text(
                            _permissionTitle(code),
                            style: const TextStyle(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _roleTitle(String role) {
    const titles = {
      'executor': 'Исполнитель услуг',
      'client': 'Клиент',
    };
    return titles[role] ?? role;
  }

  String _permissionTitle(String code) {
    for (final permission in matrix.permissions) {
      if (permission.code == code) return permission.title;
    }
    return code;
  }
}

/// Раздел («Система», «Упражнения» и т. д.) со списком сущностей.
///
/// Все разделы изначально свёрнуты: экран открывается обзором.
class _ResourceGroupCard extends StatelessWidget {
  const _ResourceGroupCard({required this.matrix, required this.group});

  final PermissionMatrix matrix;
  final String group;

  @override
  Widget build(BuildContext context) {
    final resources = matrix.resourcesOf(group);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(group),
        subtitle: Text(entitiesCountLabel(resources.length)),
        children: [
          for (final resource in resources)
            _ResourceTile(matrix: matrix, resource: resource),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _ResourceTile extends StatelessWidget {
  const _ResourceTile({required this.matrix, required this.resource});

  final PermissionMatrix matrix;
  final PermissionResource resource;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      title: Text(resource.title),
      subtitle: Text(_subtitle()),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => PermissionResourceRolesScreen(
              resourceCode: resource.code,
            ),
          ),
        );
      },
    );
  }

  String _subtitle() {
    var enabled = 0;
    final total = resource.permissions.length * matrix.roles.length;
    for (final permission in resource.permissions) {
      for (final role in matrix.roles) {
        if (matrix.allowed(role.name, permission.code)) enabled++;
      }
    }
    return '${catalogPrefix(resource.isCatalog)}$enabled из $total включено';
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
      error: (error, stackTrace) => PermissionsErrorView(
        message: 'Не удалось загрузить пользователей',
        details: error.toString(),
        onRetry: () => ref.invalidate(permissionUsersProvider),
      ),
      data: (users) {
        // В матрице только сотрудники: клиенты и исполнители работают
        // по фиксированным правилам и сюда не попадают.
        final staffUsers = users.where(_hasStaffRole).toList();
        final selected = _findUser(staffUsers, selectedUserId);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: DropdownButtonFormField<String>(
                initialValue: selected?.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Пользователь',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final user in staffUsers)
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
            if (selected != null)
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextButton.icon(
                    onPressed: () => _resetUser(context, ref, selected),
                    icon: const Icon(Icons.person_off_outlined),
                    label: const Text('Сбросить все личные права'),
                  ),
                ),
              ),
            Expanded(
              child: selected == null
                  ? Center(
                      child: Text(
                        staffUsers.isEmpty
                            ? 'Нет сотрудников с настраиваемыми правами'
                            : 'Выберите пользователя',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : _UserResourcesList(
                      userId: selected.id,
                      userLabel: _userLabel(selected),
                    ),
            ),
          ],
        );
      },
    );
  }

  /// Снимает все личные права выбранного сотрудника.
  Future<void> _resetUser(
    BuildContext context,
    WidgetRef ref,
    User user,
  ) async {
    final confirmed = await confirmPermissionReset(
      context,
      title: 'Снять все личные права?',
      message: 'Пользователь ${user.fullName} останется с правами ролей. '
          'Личные разрешения и запреты будут удалены.',
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(permissionsApiProvider).resetUserOverrides(user.id);
      ref.invalidate(userPermissionsProvider(user.id));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Личные права сняты')),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось снять личные права: $error')),
      );
    }
  }
}

class _UserResourcesList extends ConsumerWidget {
  const _UserResourcesList({required this.userId, this.userLabel});

  final String userId;
  final String? userLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewAsync = ref.watch(userPermissionsProvider(userId));
    final matrix = ref.watch(permissionMatrixProvider).valueOrNull;

    return viewAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => PermissionsErrorView(
        message: 'Не удалось загрузить права пользователя',
        details: error.toString(),
        onRetry: () => ref.invalidate(userPermissionsProvider(userId)),
      ),
      data: (view) {
        if (matrix == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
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
            const PermissionsHint(
              'Личное право перекрывает роль: можно выдать недостающее '
              'или отозвать лишнее.',
            ),
            for (final group in matrix.groups)
              _UserGroupCard(
                matrix: matrix,
                group: group,
                userId: userId,
                userLabel: userLabel,
                view: view,
              ),
          ],
        );
      },
    );
  }

  String _roleTitle(PermissionMatrix matrix, String roleName) {
    for (final role in matrix.roles) {
      if (role.name == roleName) return role.title;
    }
    return roleName;
  }
}

/// Раздел с личными правами по сущностям. Все разделы свёрнуты.
class _UserGroupCard extends StatelessWidget {
  const _UserGroupCard({
    required this.matrix,
    required this.group,
    required this.userId,
    required this.userLabel,
    required this.view,
  });

  final PermissionMatrix matrix;
  final String group;
  final String userId;
  final String? userLabel;
  final UserPermissionView view;

  @override
  Widget build(BuildContext context) {
    final resources = matrix.resourcesOf(group);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ExpansionTile(
        title: Text(group),
        subtitle: Text(entitiesCountLabel(resources.length)),
        children: [
          for (final resource in resources)
            _UserResourceTile(
              userId: userId,
              userLabel: userLabel,
              resource: resource,
              view: view,
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _UserResourceTile extends StatelessWidget {
  const _UserResourceTile({
    required this.userId,
    required this.userLabel,
    required this.resource,
    required this.view,
  });

  final String userId;
  final String? userLabel;
  final PermissionResource resource;
  final UserPermissionView view;

  @override
  Widget build(BuildContext context) {
    final granted = resource.permissions
        .where((permission) => view.effective.contains(permission.code))
        .length;
    final overrides = resource.permissions
        .where((permission) => view.overrideFor(permission.code) != null)
        .length;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
      title: Text(resource.title),
      subtitle: Text(
        '${catalogPrefix(resource.isCatalog)}$granted из '
        '${resource.permissions.length} выдано'
        '${overrides == 0 ? '' : ', личных: $overrides'}',
      ),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (context) => PermissionResourceUserScreen(
              userId: userId,
              resourceCode: resource.code,
              userLabel: userLabel,
            ),
          ),
        );
      },
    );
  }
}

/// Роли, которые настраиваются в матрице прав.
const Set<String> _staffRoleNames = {
  'admin',
  'manager',
  'trainer',
  'instructor',
};

bool _hasStaffRole(User user) =>
    user.roles.any((role) => _staffRoleNames.contains(role.name));

User? _findUser(List<User> users, String? id) {
  if (id == null) return null;
  for (final user in users) {
    if (user.id == id) return user;
  }
  return null;
}

String _userLabel(User user) {
  final roles = user.roles.map((role) => role.name).join(', ');
  return roles.isEmpty ? user.fullName : '${user.fullName} ($roles)';
}
