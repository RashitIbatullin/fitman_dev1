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
  bool _clientsMode = false;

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
              clientMode: _clientsMode,
              selectedUserId: _selectedUserId,
              onUserSelected: (userId) {
                setState(() => _selectedUserId = userId);
              },
              onModeChanged: (value) {
                setState(() {
                  _clientsMode = value;
                  _selectedUserId = null;
                });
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
          'права всех пользователей будут удалены. Отменить это действие '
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
        subtitle: const Text('Базовые права ролей вне матрицы'),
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
    required this.clientMode,
    required this.selectedUserId,
    required this.onUserSelected,
    required this.onModeChanged,
  });

  final bool clientMode;
  final String? selectedUserId;
  final ValueChanged<String?> onUserSelected;
  final ValueChanged<bool> onModeChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usersAsync = ref.watch(permissionUsersProvider(clientMode));

    return usersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => PermissionsErrorView(
        message: 'Не удалось загрузить пользователей',
        details: error.toString(),
        onRetry: () => ref.invalidate(permissionUsersProvider(clientMode)),
      ),
      data: (users) {
        // Сотрудники настраиваются в матрице, клиенты — только персонально
        // на изменение и удаление записей учёта калорий.
        final candidates = clientMode
            ? users.where(_isClientOnly).toList()
            : users.where(_hasStaffRole).toList();
        final selected = _findUser(candidates, selectedUserId);
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment<bool>(
                      value: false,
                      icon: Icon(Icons.badge_outlined),
                      label: Text('Сотрудники'),
                    ),
                    ButtonSegment<bool>(
                      value: true,
                      icon: Icon(Icons.person_outline),
                      label: Text('Клиенты'),
                    ),
                  ],
                  selected: {clientMode},
                  onSelectionChanged: (selection) =>
                      onModeChanged(selection.first),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: _PermissionUserField(
                label: clientMode ? 'Клиент' : 'Сотрудник',
                value: selected != null
                    ? _userLabel(selected)
                    : candidates.isEmpty
                    ? (clientMode
                          ? 'Нет клиентов для настройки'
                          : 'Нет сотрудников с настраиваемыми правами')
                    : 'Не выбран — нажмите для поиска',
                enabled: candidates.isNotEmpty,
                onTap: () => _pickUser(context, candidates, selected),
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
                        candidates.isEmpty
                            ? ''
                            : (clientMode
                                  ? 'Найдите клиента через поиск'
                                  : 'Найдите сотрудника через поиск'),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : _UserResourcesList(
                      userId: selected.id,
                      userLabel: _userLabel(selected),
                      clientMode: clientMode,
                    ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickUser(
    BuildContext context,
    List<User> candidates,
    User? selected,
  ) async {
    final user = await showDialog<User>(
      context: context,
      builder: (context) => _PermissionUserPickerDialog(
        title: clientMode ? 'Выбор клиента' : 'Выбор сотрудника',
        users: candidates,
        selectedUserId: selected?.id,
      ),
    );
    if (user != null) onUserSelected(user.id);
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

/// Поле выбора пользователя для персональных прав.
class _PermissionUserField extends StatelessWidget {
  const _PermissionUserField({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(4),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.search),
          enabled: enabled,
        ),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: enabled
              ? null
              : theme.textTheme.bodyMedium?.copyWith(
                  color: theme.disabledColor,
                ),
        ),
      ),
    );
  }
}

/// Диалог поиска сотрудника или клиента для персональных прав.
class _PermissionUserPickerDialog extends StatefulWidget {
  const _PermissionUserPickerDialog({
    required this.title,
    required this.users,
    this.selectedUserId,
  });

  final String title;
  final List<User> users;
  final String? selectedUserId;

  @override
  State<_PermissionUserPickerDialog> createState() =>
      _PermissionUserPickerDialogState();
}

class _PermissionUserPickerDialogState
    extends State<_PermissionUserPickerDialog> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  String _initial(String fullName) {
    final trimmed = fullName.trim();
    return trimmed.isEmpty ? '?' : trimmed.substring(0, 1).toUpperCase();
  }

  String _searchText(User user) =>
      '${user.fullName} ${user.phone ?? ''} ${user.email ?? ''}'.toLowerCase();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _query.trim().toLowerCase();
    final filtered = query.isEmpty
        ? widget.users
        : widget.users.where((user) => _searchText(user).contains(query)).toList();

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      title: Text(widget.title),
      content: SizedBox(
        width: 460,
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          children: [
            TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                labelText: 'Поиск по ФИО, телефону или email',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Очистить поиск',
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.clear),
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Найдено: ${filtered.length}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('Пользователи не найдены'))
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final user = filtered[index];
                        final contacts = [
                          if ((user.phone ?? '').trim().isNotEmpty)
                            user.phone!.trim(),
                          if ((user.email ?? '').trim().isNotEmpty)
                            user.email!.trim(),
                        ];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            child: Text(_initial(user.fullName)),
                          ),
                          title: Text(
                            user.fullName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: contacts.isEmpty
                              ? null
                              : Text(
                                  contacts.join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                          trailing: user.id == widget.selectedUserId
                              ? const Icon(Icons.check_circle)
                              : null,
                          onTap: () => Navigator.of(context).pop(user),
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

class _UserResourcesList extends ConsumerWidget {
  const _UserResourcesList({
    required this.userId,
    this.userLabel,
    this.clientMode = false,
  });

  final String userId;
  final String? userLabel;
  final bool clientMode;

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
        final calorieResource = clientMode
            ? _findResource(matrix, 'calorie_tracking')
            : null;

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
            PermissionsHint(
              clientMode
                  ? 'Просмотр и создание своих записей учёта калорий '
                        'доступны клиенту по умолчанию. Здесь можно '
                        'дополнительно разрешить изменение и удаление.'
                  : 'Личное право перекрывает роль: можно выдать '
                        'недостающее или отозвать лишнее.',
            ),
            if (clientMode) ...[
              const SizedBox(height: 8),
              if (calorieResource == null)
                const Text('Сущность «Учёт калорий» не найдена')
              else
                Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: _UserResourceTile(
                    userId: userId,
                    userLabel: userLabel,
                    resource: calorieResource,
                    view: view,
                    clientMode: true,
                  ),
                ),
            ] else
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
    this.clientMode = false,
  });

  final String userId;
  final String? userLabel;
  final PermissionResource resource;
  final UserPermissionView view;
  final bool clientMode;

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
              clientMode: clientMode,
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

bool _isClientOnly(User user) =>
    !_hasStaffRole(user) &&
    user.roles.any((role) => role.name == 'client');

PermissionResource? _findResource(PermissionMatrix matrix, String code) {
  for (final resource in matrix.resources) {
    if (resource.code == code) return resource;
  }
  return null;
}

User? _findUser(List<User> users, String? id) {
  if (id == null) return null;
  for (final user in users) {
    if (user.id == id) return user;
  }
  return null;
}

String _userLabel(User user) {
  final phone = user.phone?.trim() ?? '';
  final email = user.email?.trim() ?? '';
  final contact = phone.isNotEmpty ? phone : email;
  return contact.isEmpty ? user.fullName : '${user.fullName} · $contact';
}
