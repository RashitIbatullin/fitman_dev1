// ignore_for_file: use_build_context_synchronously
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import '../../../services/api_service.dart';
import '../../employees/screens/create_employee_screen.dart';
import '../../clients/screens/client_dashboard.dart';
import '../../../screens/instructor_dashboard.dart';
import '../../../screens/manager_dashboard.dart';
import '../../../screens/trainer_dashboard.dart';
import '../../roles/screens/unknown_role_screen.dart';
import '../../appointments/screens/executor_dashboard.dart';
import '../../employees/screens/edit_employee_screen.dart';
import '../../roles/widgets/role_dialog_manager.dart';
import 'create_user_role_screen.dart';
import '../../../widgets/reset_password_dialog.dart';
import '../../../widgets/filter_popup_menu.dart';
import '../providers/auth_provider.dart';
import '../providers/viewing_as_provider.dart';

const _adminCreatableRoles = [
  'client',
  'instructor',
  'trainer',
  'manager',
  'executor',
  'admin',
];
const _managerCreatableRoles = [
  'client',
  'instructor',
  'trainer',
  'manager',
  'executor',
];

// 1. Providers for filters
final userRoleFilterProvider = StateProvider<String?>((ref) => 'all');
final userIsArchivedFilterProvider = StateProvider<bool>((ref) => false);
final userManagerFilterProvider = StateProvider<String?>((ref) => null);
final userTrainerFilterProvider = StateProvider<String?>((ref) => null);
final userGroupFilterProvider = StateProvider<String?>((ref) => null);

// Constants for pagination
const int _usersLimit = 20; // Number of users to fetch per page

// 2. Provider to fetch users based on filters and manage pagination
class EmployeesNotifier extends AsyncNotifier<List<User>> {
  int _offset = 0;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  @override
  Future<List<User>> build() async {
    _offset = 0; // Reset offset on build
    _hasMore = true;
    return _fetchUsers();
  }

  Future<List<User>> _fetchUsers() async {
    if (!_hasMore) return []; // No more data to fetch

    _isLoadingMore = true;
    if (state.hasValue) {
      state = AsyncData(state.value!);
    } else {
      state = const AsyncLoading();
    }

    try {
      final role = ref.watch(userRoleFilterProvider);
      final isArchived = ref.watch(userIsArchivedFilterProvider);
      final managerId = ref.watch(userManagerFilterProvider);
      final trainerId = ref.watch(userTrainerFilterProvider);
      final groupId = ref.watch(userGroupFilterProvider);

      final newUsers = await ApiService.getUsers(
        role: (role == 'all' || role == null) ? null : role,
        isArchived: isArchived,
        managerId: managerId,
        trainerId: trainerId,
        groupId: groupId,
        offset: _offset,
        limit: _usersLimit,
      );

      _isLoadingMore = false;

      if (newUsers.length < _usersLimit) {
        _hasMore = false;
      }

      if (_offset == 0) {
        return newUsers;
      } else {
        return [...?state.value, ...newUsers];
      }
    } catch (e) {
      _isLoadingMore = false;
      if (state.hasValue && _offset > 0) {
        return state.value!;
      }
      throw Exception('Failed to fetch users: $e');
    }
  }

  Future<void> loadMoreUsers() async {
    if (_isLoadingMore || !_hasMore) return;

    _offset += _usersLimit;
    state = AsyncData(await _fetchUsers());
  }

  Future<void> refreshUsers() async {
    _offset = 0;
    _hasMore = true;
    state = await AsyncValue.guard(() => _fetchUsers());
  }

  void updateFilters(String? newRole, bool newIsArchived) {
    if (ref.read(userRoleFilterProvider) != newRole ||
        ref.read(userIsArchivedFilterProvider) != newIsArchived) {
      ref.read(userRoleFilterProvider.notifier).state = newRole;
      ref.read(userIsArchivedFilterProvider.notifier).state = newIsArchived;
      refreshUsers();
    }
  }

  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
}

final employeesProvider = AsyncNotifierProvider<EmployeesNotifier, List<User>>(
  () {
    return EmployeesNotifier();
  },
);

final newlyCreatedUserProvider = StateProvider<User?>((ref) => null);

class UserListScreen extends ConsumerStatefulWidget {
  final String? initialFilter;
  final String? managerId;
  final String? trainerId;
  final String? groupId;
  final ScrollController? scrollController;
  final bool showToolbar;

  const UserListScreen({
    super.key,
    this.initialFilter,
    this.managerId,
    this.trainerId,
    this.groupId,
    this.scrollController,
    required this.showToolbar,
  });

  @override
  ConsumerState<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends ConsumerState<UserListScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _archiveReasonController =
      TextEditingController();
  final _formKey = GlobalKey<FormState>();
  List<TrainingGroup> _trainingGroups = const [];
  List<User> _trainers = const [];

  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = widget.scrollController ?? ScrollController();
    _scrollController.addListener(_scrollListener);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(userRoleFilterProvider.notifier).state =
          widget.initialFilter ?? 'all';
      ref.read(userManagerFilterProvider.notifier).state = widget.managerId;
      ref.read(userTrainerFilterProvider.notifier).state = widget.trainerId;
      ref.read(userGroupFilterProvider.notifier).state = widget.groupId;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadFilterOptions());
    _searchController.addListener(() => setState(() {}));
  }

  Future<void> _loadFilterOptions() async {
    try {
      final results = await Future.wait<Object>([
        ApiService.getAllTrainingGroups(isArchived: false),
        ApiService.getUsers(role: 'trainer', isArchived: false, limit: 1000),
      ]);
      if (!mounted) return;
      setState(() {
        _trainingGroups = results[0] as List<TrainingGroup>;
        _trainers = results[1] as List<User>;
      });
    } catch (_) {
      // Фильтры необязательны: список пользователей продолжает работать.
    }
  }

  @override
  void dispose() {
    // Only dispose the controller if it was created locally.
    if (widget.scrollController == null) {
      _scrollController.dispose();
    }
    _searchController.dispose();
    _archiveReasonController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent * 0.8 &&
        !ref.read(employeesProvider.notifier).isLoadingMore &&
        ref.read(employeesProvider.notifier).hasMore) {
      ref.read(employeesProvider.notifier).loadMoreUsers();
    }
  }

  List<User> _filterUsers(List<User> allUsers) {
    final searchQuery = _searchController.text.toLowerCase();
    if (searchQuery.isEmpty) return allUsers;
    return allUsers.where((user) {
      return user.fullName.toLowerCase().contains(searchQuery) ||
          (user.phone?.toLowerCase().contains(searchQuery) ?? false) ||
          (user.email?.toLowerCase().contains(searchQuery) ?? false);
    }).toList();
  }

  Future<void> _navigateToDashboard(
    BuildContext context,
    User user,
    Role role,
  ) async {
    Widget page;
    switch (role.name) {
      case 'admin':
        return;
      case 'manager':
        page = ManagerDashboard(manager: user, showBackButton: true);
        break;
      case 'trainer':
        page = TrainerDashboard(trainer: user, showBackButton: true);
        break;
      case 'instructor':
        page = InstructorDashboard(instructor: user, showBackButton: true);
        break;
      case 'client':
        page = ClientDashboard(client: user, showBackButton: true);
        break;
      case 'executor':
        page = ExecutorDashboard(executor: user, showBackButton: true);
        break;
      default:
        page = const UnknownRoleScreen();
    }
    final viewing = _viewingContextFor(context, user, role);
    if (viewing != null) {
      ref.read(viewingAsProvider.notifier).state = viewing;
    }
    try {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => page),
      );
    } finally {
      if (viewing != null && identical(ref.read(viewingAsProvider), viewing)) {
        ref.read(viewingAsProvider.notifier).state = viewing.previous;
      }
      ref.read(employeesProvider.notifier).refreshUsers();
    }
  }

  ViewingAsContext? _viewingContextFor(
    BuildContext context,
    User user,
    Role role, {
    bool isEditing = false,
  }) {
    final actor = ref.read(authProvider).valueOrNull?.user;
    if (actor == null || actor.id == user.id) return null;
    return ViewingAsContext(
      user: user,
      role: role,
      originRoute: ModalRoute.of(context),
      isEditing: isEditing,
      previous: ref.read(viewingAsProvider),
    );
  }

  String _getRoleDisplayName(Role role) => role.title;

  Color _getRoleColor(String roleName) {
    switch (roleName) {
      case 'admin':
        return Colors.purple;
      case 'manager':
        return Colors.orange;
      case 'trainer':
        return Colors.green;
      case 'instructor':
        return Colors.teal;
      case 'client':
        return Colors.blue;
      case 'executor':
        return Colors.indigo;
      default:
        return Colors.grey;
    }
  }

  void _navigateToCreateUser(BuildContext context, String role) async {
    final newUser = await Navigator.push<User>(
      context,
      MaterialPageRoute(
        builder: (context) => CreateEmployeeScreen(userRole: role),
      ),
    );
    if (newUser != null) {
      ref.read(employeesProvider.notifier).refreshUsers();
      ref.read(newlyCreatedUserProvider.notifier).state = newUser;
    }
  }

  void _navigateToEditScreen(BuildContext context, User user) async {
    final role = user.roles.isNotEmpty
        ? user.roles.first
        : Role(id: '', name: '', title: 'Пользователь');
    final viewing = _viewingContextFor(context, user, role, isEditing: true);
    if (viewing != null) {
      ref.read(viewingAsProvider.notifier).state = viewing;
    }
    try {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => EditEmployeeScreen(user: user)),
      );
    } finally {
      if (viewing != null && identical(ref.read(viewingAsProvider), viewing)) {
        ref.read(viewingAsProvider.notifier).state = viewing.previous;
      }
      ref.read(employeesProvider.notifier).refreshUsers();
    }
  }

  Future<void> _selectRoleForNewUser(BuildContext context) async {
    final user = ref.read(authProvider).valueOrNull?.user;
    final roleNames =
        user?.roles.map((role) => role.name).toSet() ?? const <String>{};
    final isAdmin = roleNames.contains('admin');
    final isManager = roleNames.contains('manager');
    if (!isAdmin && !isManager) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Создавать пользователей могут только администратор и менеджер',
          ),
        ),
      );
      return;
    }
    final allowedRoles = isAdmin
        ? _adminCreatableRoles
        : _managerCreatableRoles;
    final role = await Navigator.push<String>(
      context,
      MaterialPageRoute<String>(
        builder: (_) => CreateUserRoleScreen(allowedRoleNames: allowedRoles),
      ),
    );
    if (role != null && context.mounted) {
      _navigateToCreateUser(context, role);
    }
  }

  void _showArchiveUserDialog(BuildContext context, User user) async {
    _archiveReasonController.text = user.archivedReason ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Подтвердите архивацию'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Вы уверены, что хотите архивировать пользователя "${user.fullName}"?',
              ),
              TextFormField(
                controller: _archiveReasonController,
                decoration: const InputDecoration(
                  hintText: 'Причина архивации (не менее 5 символов)*',
                ),
                validator: (value) {
                  if (value == null || value.length < 5) {
                    return 'Причина должна содержать не менее 5 символов';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () {
              if (_formKey.currentState!.validate()) {
                Navigator.of(context).pop(true);
              }
            },
            child: const Text('Архивировать'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ApiService.archiveUser(
          user.id,
          reason: _archiveReasonController.text.trim(),
        );
        ref.read(employeesProvider.notifier).refreshUsers();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Пользователь "${user.fullName}" успешно архивирован.',
            ),
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ошибка архивации: $e')));
      }
    }
  }

  void _showDeArchiveUserDialog(BuildContext context, User user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Подтвердите деархивацию'),
        content: Text(
          'Вы уверены, что хотите деархивировать пользователя "${user.fullName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Деархивировать'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ApiService.updateUser(
          UpdateUserRequest(id: user.id, archivedAt: null),
        );
        ref.read(employeesProvider.notifier).refreshUsers();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Пользователь "${user.fullName}" успешно деархивирован.',
            ),
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ошибка деархивации: $e')));
      }
    }
  }

  void _showResetPasswordDialog(BuildContext context, User user) {
    showDialog(
      context: context,
      builder: (BuildContext context) =>
          ResetPasswordDialog(userId: user.id, userName: user.fullName),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authUser = ref.watch(authProvider).valueOrNull?.user;
    final canCreateUsers =
        authUser?.roles.any(
          (role) => role.name == 'admin' || role.name == 'manager',
        ) ??
        false;
    ref.listen<User?>(newlyCreatedUserProvider, (previous, next) {
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (next.roles.isNotEmpty) {
            _navigateToDashboard(context, next, next.roles.first);
          }
          ref.read(newlyCreatedUserProvider.notifier).state = null;
        });
      }
    });

    return Stack(
      children: [
        Positioned.fill(
          child: Column(
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: widget.showToolbar ? 1.0 : 0.0,
                  child: SizedBox(
                    height: widget.showToolbar ? null : 0.0,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _searchController,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: 'Поиск по ФИО, телефону или почте',
                              prefixIcon: const Icon(Icons.search),
                              border: const OutlineInputBorder(),
                              suffixIcon: _searchController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear),
                                      tooltip: 'Очистить поиск',
                                      onPressed: _searchController.clear,
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                FilterPopupMenuButton<String>(
                                  tooltip: 'Фильтр по роли',
                                  initialValue: ref.watch(
                                    userRoleFilterProvider,
                                  ),
                                  onSelected: (value) =>
                                      ref
                                              .read(
                                                userRoleFilterProvider.notifier,
                                              )
                                              .state =
                                          value,
                                  allOptionText: 'Все роли',
                                  options: const [
                                    FilterOption(
                                      label: 'Сотрудники',
                                      value: 'staff',
                                    ),
                                    FilterOption(
                                      label: 'Администраторы',
                                      value: 'admin',
                                    ),
                                    FilterOption(
                                      label: 'Менеджеры',
                                      value: 'manager',
                                    ),
                                    FilterOption(
                                      label: 'Тренеры',
                                      value: 'trainer',
                                    ),
                                    FilterOption(
                                      label: 'Инструкторы',
                                      value: 'instructor',
                                    ),
                                    FilterOption(
                                      label: 'Клиенты',
                                      value: 'client',
                                    ),
                                  ],
                                  avatar: const Icon(
                                    Icons.person_search_outlined,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilterPopupMenuButton<String>(
                                  key: const ValueKey('user-group-filter'),
                                  tooltip: 'Фильтр по группе',
                                  initialValue: ref.watch(
                                    userGroupFilterProvider,
                                  ),
                                  onSelected: (value) =>
                                      ref
                                              .read(
                                                userGroupFilterProvider
                                                    .notifier,
                                              )
                                              .state =
                                          value,
                                  allOptionText: 'Все группы',
                                  options: _trainingGroups
                                      .where((group) => group.id != null)
                                      .map(
                                        (group) => FilterOption(
                                          label: group.name,
                                          value: group.id!,
                                        ),
                                      )
                                      .toList(),
                                  avatar: const Icon(Icons.groups_outlined),
                                ),
                                const SizedBox(width: 8),
                                FilterPopupMenuButton<String>(
                                  key: const ValueKey('user-trainer-filter'),
                                  tooltip: 'Фильтр по тренеру',
                                  initialValue: ref.watch(
                                    userTrainerFilterProvider,
                                  ),
                                  onSelected: (value) =>
                                      ref
                                              .read(
                                                userTrainerFilterProvider
                                                    .notifier,
                                              )
                                              .state =
                                          value,
                                  allOptionText: 'Все тренеры',
                                  options: _trainers
                                      .map(
                                        (trainer) => FilterOption(
                                          label: trainer.fullName,
                                          value: trainer.id,
                                        ),
                                      )
                                      .toList(),
                                  avatar: const Icon(Icons.person_outline),
                                ),
                                const SizedBox(width: 8),
                                Row(
                                  children: [
                                    const Text('Архив'),
                                    Switch(
                                      value: ref.watch(
                                        userIsArchivedFilterProvider,
                                      ),
                                      onChanged: (value) {
                                        ref
                                                .read(
                                                  userIsArchivedFilterProvider
                                                      .notifier,
                                                )
                                                .state =
                                            value;
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ref
                    .watch(employeesProvider)
                    .when(
                      data: (allUsers) {
                        final filteredUsers = _filterUsers(allUsers);
                        final employeesNotifier = ref.read(
                          employeesProvider.notifier,
                        );

                        if (filteredUsers.isEmpty &&
                            !employeesNotifier.isLoadingMore) {
                          return const Center(
                            child: Text('Пользователи не найдены'),
                          );
                        }
                        return ListView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.only(
                            bottom: canCreateUsers ? 88 : 0,
                          ),
                          itemCount:
                              filteredUsers.length +
                              (employeesNotifier.isLoadingMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == filteredUsers.length) {
                              return const Padding(
                                padding: EdgeInsets.all(8.0),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }

                            final user = filteredUsers[index];

                            return Card(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              color: user.archivedAt != null
                                  ? Theme.of(
                                      context,
                                    ).colorScheme.surfaceContainerHighest
                                  : null,
                              child: ListTile(
                                dense: true,
                                title: Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      user.fullName,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    for (final role in user.roles)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _getRoleColor(role.name),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: Text(
                                          _getRoleDisplayName(role),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Wrap(
                                    spacing: 12.0,
                                    runSpacing: 4.0,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      _UserMetaItem(
                                        icon: Icons.email_outlined,
                                        text: user.email ?? 'Нет почты',
                                      ),
                                      _UserMetaItem(
                                        icon: Icons.phone_outlined,
                                        text: user.phone ?? 'Нет телефона',
                                      ),
                                      if (user.roles.any(
                                        (role) => role.name == 'client',
                                      )) ...[
                                        _UserMetaItem(
                                          icon: Icons.person_outline,
                                          text: user.gender ?? 'Пол Н/Д',
                                        ),
                                        _UserMetaItem(
                                          icon: Icons.cake_outlined,
                                          text:
                                              'Возраст: ${user.age?.toString() ?? 'Н/Д'}',
                                        ),
                                      ],
                                      if (user.archivedAt != null)
                                        _UserMetaItem(
                                          icon: Icons.archive_outlined,
                                          text:
                                              'В архиве '
                                              '${user.archivedReason != null && user.archivedReason!.isNotEmpty ? '(${user.archivedReason})' : ''}',
                                          color: Colors.blueGrey,
                                        ),
                                    ],
                                  ),
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (value) {
                                    switch (value) {
                                      case 'edit':
                                        _navigateToEditScreen(context, user);
                                        break;
                                      case 'reset_password':
                                        _showResetPasswordDialog(context, user);
                                        break;
                                      case 'archive':
                                        _showArchiveUserDialog(context, user);
                                        break;
                                      case 'deactivate':
                                        _showDeArchiveUserDialog(context, user);
                                        break;
                                    }
                                  },
                                  itemBuilder: (BuildContext context) =>
                                      <PopupMenuEntry<String>>[
                                        if (user.archivedAt == null) ...[
                                          const PopupMenuItem<String>(
                                            value: 'edit',
                                            child: Text('Изменить'),
                                          ),
                                          const PopupMenuItem<String>(
                                            value: 'reset_password',
                                            child: Text('Сбросить пароль'),
                                          ),
                                          const PopupMenuItem<String>(
                                            value: 'archive',
                                            child: Text('Архивировать'),
                                          ),
                                        ] else ...[
                                          const PopupMenuItem<String>(
                                            value: 'deactivate',
                                            child: Text('Деархивировать'),
                                          ),
                                        ],
                                      ],
                                ),
                                onTap: () async {
                                  if (user.roles.length > 1) {
                                    final selectedRole =
                                        await RoleDialogManager.show(
                                          context,
                                          user.roles,
                                        );
                                    if (selectedRole != null) {
                                      await _navigateToDashboard(
                                        context,
                                        user,
                                        selectedRole,
                                      );
                                    }
                                  } else if (user.roles.isNotEmpty) {
                                    await _navigateToDashboard(
                                      context,
                                      user,
                                      user.roles.first,
                                    );
                                  } else {
                                    await _navigateToDashboard(
                                      context,
                                      user,
                                      Role(
                                        id: '',
                                        name: '',
                                        title: 'Пользователь',
                                      ),
                                    );
                                  }
                                },
                              ),
                            );
                          },
                        );
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, stack) =>
                          Center(child: Text('Ошибка: $error')),
                    ),
              ),
            ],
          ),
        ),
        if (canCreateUsers)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton(
              tooltip: 'Создать пользователя',
              onPressed: () => _selectRoleForNewUser(context),
              child: const Icon(Icons.add),
            ),
          ),
      ],
    );
  }
}

class _UserMetaItem extends StatelessWidget {
  const _UserMetaItem({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final iconColor = color ?? theme.colorScheme.secondary;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: iconColor),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}
