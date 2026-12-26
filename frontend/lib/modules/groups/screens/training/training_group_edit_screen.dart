import 'dart:async';
import 'package:fitman_app/modules/users/providers/users_provider.dart';
import 'package:fitman_app/modules/users/providers/auth_provider.dart';
import 'package:fitman_app/modules/users/access_policy.dart';
import 'package:fitman_app/modules/rooms/providers/room/room_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/group_providers.dart';
import 'package:fitman_common/modules/groups/training_group.model.dart';
import 'package:fitman_common/custom/time_of_day_custom.dart';
import '../../../schedule/screens/slot_lessons_screen.dart';
import 'lesson_conflicts_screen.dart';
import '../../widgets/common/group_member_list.dart';
import '../../widgets/training/group_announcements_tab.dart';
import '../../widgets/training/group_history_tab.dart';
import '../../widgets/training/group_photos_tab.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:intl/intl.dart';
import 'package:fitman_app/screens/shared/profile_screen.dart';
import 'package:fitman_app/modules/rooms/screens/room/room_detail_screen.dart';
import '../../../catalogs/providers/catalog_providers.dart';

import '../../../../utils/center_time.dart';

class TrainingGroupEditScreen extends ConsumerStatefulWidget {
  final String? groupId;
  const TrainingGroupEditScreen({super.key, this.groupId});

  @override
  ConsumerState<TrainingGroupEditScreen> createState() =>
      _TrainingGroupEditScreenState();
}

class _TrainingGroupEditScreenState
    extends ConsumerState<TrainingGroupEditScreen> {
  final _formKey = GlobalKey<FormState>();
  late final String? _groupId;
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  String? _selectedGroupTypeId;
  String? _selectedPrimaryTrainerId;
  String? _selectedPrimaryInstructorId;
  String? _selectedPrimaryRoomId;
  String? _selectedResponsibleManagerId;
  String? _selectedProgramId;
  late TextEditingController _maxParticipantsController;

  late DateTime _startDate;
  DateTime? _endDate;
  bool _isActive = true;
  String? _chatId;

  bool _isLoading = true;
  TrainingGroup? _initialGroup;
  List<User> _allUsers = [];
  List<User> _trainers = [];
  List<User> _instructors = [];
  List<User> _managers = [];

  String? get _selectedTrainerName {
    for (final user in _allUsers) {
      if (user.id == _selectedPrimaryTrainerId) return user.fullName;
    }
    return null;
  }

  // New state for managing members locally
  List<User> _members = [];
  final List<String> _membersToAdd = [];
  final List<String> _membersToRemove = [];

  @override
  void initState() {
    super.initState();
    _groupId = widget.groupId;
    _nameController = TextEditingController();
    _descriptionController = TextEditingController();
    _maxParticipantsController = TextEditingController();
    _startDate = DateTime.now();
    _initialize();
  }

  Future<void> _initialize() async {
    setState(() => _isLoading = true);
    await _fetchUsers();
    if (_groupId != null) {
      await _loadGroupData();
    } else {
      _maxParticipantsController.text = '15';
    }
    setState(() => _isLoading = false);
  }

  Future<void> _fetchUsers() async {
    try {
      // Fetch users if the list is empty
      if (ref.read(usersProvider).users.isEmpty) {
        await ref.read(usersProvider.notifier).fetchUsers();
      }
      if (!mounted) return;
      _allUsers = ref.read(usersProvider).users;
      _trainers = _allUsers
          .where((u) => u.roles.any((r) => r.name == 'trainer'))
          .toList();
      _instructors = _allUsers
          .where((u) => u.roles.any((r) => r.name == 'instructor'))
          .toList();
      _managers = _allUsers
          .where((u) => u.roles.any((r) => r.name == 'manager'))
          .toList();
    } catch (e) {
      print('Failed to fetch users: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to fetch users: $e')));
    }
  }

  Future<void> _loadGroupData() async {
    try {
      final group = await ApiService.getTrainingGroupById(_groupId!);
      if (!mounted) return;

      final memberIds = await ref.read(groupMembersProvider(_groupId).future);
      if (!mounted) return;
      setState(() {
        _initialGroup = group;
        _nameController.text = group.name;
        _descriptionController.text = group.description ?? '';
        _selectedGroupTypeId = group.trainingGroupTypeId;
        _selectedPrimaryTrainerId = group.primaryTrainerId;
        _selectedPrimaryInstructorId = group.primaryInstructorId;
        _selectedPrimaryRoomId = group.primaryRoomId;
        _selectedResponsibleManagerId = group.responsibleManagerId;
        _selectedProgramId = group.programId;
        _maxParticipantsController.text = group.maxParticipants.toString();
        _startDate = group.startDate;
        _endDate = group.endDate;
        _isActive = group.isActive ?? true;
        _chatId = group.chatId;

        // Populate local members list
        _members = _allUsers
            .where((user) => memberIds.contains(user.id))
            .toList();
      });
    } catch (e) {
      print('Failed to load group data: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load group: $e')));
    }
  }

  Future<void> _showSelectUserDialog({
    required String title,
    required List<User> users,
    required Function(String) onSelected,
  }) async {
    return showDialog(
      context: context,
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateDialog) {
            final filteredUsers = users.where((user) {
              final query = searchQuery.toLowerCase();
              return user.fullName.toLowerCase().contains(query) ||
                  (user.phone?.contains(query) ?? false);
            }).toList();

            return AlertDialog(
              title: Text(title),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      onChanged: (value) {
                        setStateDialog(() {
                          searchQuery = value;
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'Поиск...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: filteredUsers.length,
                        itemBuilder: (context, index) {
                          final user = filteredUsers[index];
                          return ListTile(
                            title: Text(user.fullName),
                            onTap: () {
                              onSelected(user.id);
                              Navigator.of(context).pop();
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showReplaceStaffDialog({
    required String roleTitle,
    required List<User> availableUsers,
    required Function(String, String) onConfirm,
  }) async {
    String? selectedUserId;
    final reasonController = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Заменить $roleTitle'),
          content: Form(
            key: dialogFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Новый сотрудник',
                  ),
                  items: availableUsers.map((user) {
                    return DropdownMenuItem(
                      value: user.id,
                      child: Text(user.fullName),
                    );
                  }).toList(),
                  onChanged: (value) => selectedUserId = value,
                  validator: (value) =>
                      value == null ? 'Выберите сотрудника' : null,
                ),
                TextFormField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Причина замены',
                  ),
                  validator: (value) {
                    if (value == null || value.length < 5) {
                      return 'Причина не менее 5 символов';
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
            ElevatedButton(
              onPressed: () {
                if (dialogFormKey.currentState!.validate()) {
                  Navigator.of(context).pop(true);
                }
              },
              child: const Text('Подтвердить'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && selectedUserId != null) {
      onConfirm(selectedUserId!, reasonController.text);
    }
  }

  Future<void> _showRemoveStaffDialog({
    required String roleTitle,
    required String? staffId,
    required Function(String) onConfirm,
  }) async {
    final reasonController = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();

    final staffName = staffId != null
        ? _allUsers
              .firstWhere(
                (u) => u.id == staffId,
                orElse: () => User.fromJson({
                  'id': staffId,
                  'first_name': 'Неизвестный',
                  'last_name': 'Сотрудник',
                }),
              )
              .fullName
        : 'сотрудника';

    String roleName = 'сотрудника';
    if (roleTitle.contains('тренер')) {
      roleName = 'тренера';
    } else if (roleTitle.contains('инструктор')) {
      roleName = 'инструктора';
    } else if (roleTitle.contains('менеджер')) {
      roleName = 'менеджера';
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Удалить $roleName?'),
          content: Form(
            key: dialogFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("Удалить '$staffName' из группы?"),
                TextFormField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Причина удаления',
                  ),
                  validator: (value) {
                    if (value == null || value.length < 5) {
                      return 'Причина не менее 5 символов';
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
            ElevatedButton(
              onPressed: () {
                if (dialogFormKey.currentState!.validate()) {
                  Navigator.of(context).pop(true);
                }
              },
              child: const Text('Удалить'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      onConfirm(reasonController.text);
    }
  }

  Future<void> _openUserCard(String? userId) async {
    if (userId == null || userId.isEmpty) return;
    try {
      final user = await ApiService.getUserById(userId);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ProfileScreen(user: user)),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Не удалось открыть карточку сотрудника: $error'),
        ),
      );
    }
  }

  Future<void> _openRoomCard(String? roomId) async {
    if (roomId == null || roomId.isEmpty) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => RoomDetailScreen(roomId: roomId)),
    );
  }

  Widget _buildUserSelectionTile({
    required String title,
    required String? selectedUserId,
    required List<User> availableUsers,
    required Function(String?) onUserChanged,
  }) {
    final selectedUser = selectedUserId != null
        ? _allUsers.firstWhere((u) => u.id == selectedUserId)
        : null;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: Theme.of(context).textTheme.labelMedium),
      subtitle: Text(
        selectedUser?.fullName ?? 'Не назначен',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selectedUserId != null)
            IconButton(
              tooltip: 'Открыть карточку сотрудника',
              icon: const Icon(Icons.search),
              onPressed: () => _openUserCard(selectedUserId),
            ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'add') {
                _showSelectUserDialog(
                  title: 'Выбрать ${title.toLowerCase()}',
                  users: availableUsers,
                  onSelected: onUserChanged,
                );
              } else if (value == 'move') {
                _showReplaceStaffDialog(
                  roleTitle: title.toLowerCase(),
                  availableUsers: availableUsers
                      .where((u) => u.id != selectedUserId)
                      .toList(),
                  onConfirm: (userId, reason) async {
                    if (_groupId != null && selectedUserId != null) {
                      try {
                        String role = '';
                        if (title.contains('тренер')) {
                          role = 'trainer';
                        } else if (title.contains('инструктор')) {
                          role = 'instructor';
                        } else if (title.contains('менеджер')) {
                          role = 'manager';
                        }

                        await ApiService.replaceStaff(
                          groupId: _groupId,
                          oldStaffId: selectedUserId,
                          newStaffId: userId,
                          role: role,
                          reason: reason,
                        );
                        if (!mounted) return;
                        ref.invalidate(groupReplacementsProvider(_groupId));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Сотрудник успешно заменен'),
                          ),
                        );
                        onUserChanged(userId);
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Ошибка при замене сотрудника: $e'),
                          ),
                        );
                      }
                    }
                  },
                );
              } else if (value == 'remove') {
                _showRemoveStaffDialog(
                  roleTitle: title.toLowerCase(),
                  staffId: selectedUserId,
                  onConfirm: (reason) async {
                    if (_groupId != null && selectedUserId != null) {
                      try {
                        String role = '';
                        if (title.contains('тренер')) {
                          role = 'trainer';
                        } else if (title.contains('инструктор')) {
                          role = 'instructor';
                        } else if (title.contains('менеджер')) {
                          role = 'manager';
                        }

                        await ApiService.removeStaff(
                          groupId: _groupId,
                          staffId: selectedUserId,
                          role: role,
                          reason: reason,
                        );
                        if (!mounted) return;
                        ref.invalidate(groupRemovalsProvider(_groupId));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Сотрудник успешно удален'),
                          ),
                        );
                        onUserChanged(null);
                      } catch (e) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Ошибка при удалении сотрудника: $e'),
                          ),
                        );
                      }
                    }
                  },
                );
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'add', child: Text('Добавить')),
              if (selectedUserId != null) ...[
                const PopupMenuItem(value: 'move', child: Text('Заменить')),
                const PopupMenuItem(value: 'remove', child: Text('Удалить')),
              ],
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _maxParticipantsController.dispose();
    super.dispose();
  }

  void _handleSaveSuccess() {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Группа успешно сохранена!')));
    // После создания возвращаемся к списку. При редактировании остаёмся
    // в карточке, чтобы можно было продолжить настройку (расписание и т. п.).
    if (_groupId == null) {
      Navigator.of(context).pop(true);
    }
  }

  void _handleSaveError(dynamic e) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Ошибка сохранения группы: $e')));
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    _formKey.currentState!.save();
    setState(() => _isLoading = true);

    try {
      TrainingGroup groupToSave;
      if (_groupId == null) {
        // Create new group
        final newGroup = TrainingGroup(
          id: null,
          name: _nameController.text,
          description: _descriptionController.text.isEmpty
              ? null
              : _descriptionController.text,
          trainingGroupTypeId: _selectedGroupTypeId!,
          primaryTrainerId: _selectedPrimaryTrainerId,
          primaryInstructorId: _selectedPrimaryInstructorId,
          primaryRoomId: _selectedPrimaryRoomId,
          responsibleManagerId: _selectedResponsibleManagerId,
          programId: _selectedProgramId,
          maxParticipants: int.parse(_maxParticipantsController.text),
          startDate: _startDate,
          endDate: _endDate,
          isActive: _isActive,
          chatId: _chatId,
          clientIds: const [], // Will be handled separately
        );
        groupToSave = await ref
            .read(trainingGroupsProvider().notifier)
            .createTrainingGroup(newGroup);
      } else {
        // Update existing group
        final updatedGroup = _initialGroup!.copyWith(
          name: _nameController.text,
          description: _descriptionController.text.isEmpty
              ? null
              : _descriptionController.text,
          trainingGroupTypeId: _selectedGroupTypeId!,
          primaryTrainerId:
              _selectedPrimaryTrainerId, // Pass null if it was cleared
          primaryInstructorId:
              _selectedPrimaryInstructorId, // Pass null if it was cleared
          primaryRoomId: _selectedPrimaryRoomId,
          responsibleManagerId:
              _selectedResponsibleManagerId, // Pass null if it was cleared
          programId: _selectedProgramId,
          maxParticipants: int.parse(_maxParticipantsController.text),
          startDate: _startDate,
          endDate: _endDate,
          isActive: _isActive,
        );
        groupToSave = await ref
            .read(trainingGroupsProvider().notifier)
            .updateTrainingGroup(updatedGroup);
      }

      // After saving the group, update members
      final memberNotifier = ref.read(
        groupMembersProvider(groupToSave.id!).notifier,
      );
      await Future.wait([
        ..._membersToAdd.map(
          (userId) => memberNotifier.addMember(groupToSave.id!, userId),
        ),
        ..._membersToRemove.map(
          (userId) => memberNotifier.removeMember(groupToSave.id!, userId),
        ),
      ]);

      if (!mounted) return;
      _initialGroup = groupToSave;
      _handleSaveSuccess();
    } catch (e) {
      if (!mounted) return;
      _handleSaveError(e);
    } finally {
      if (context.mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleRemoveMember(String userId, String reason) async {
    print(
      '[DEBUG] _handleRemoveMember called with userId: $userId, reason: $reason',
    );

    // Call API to log removal
    try {
      await ApiService.moveClient(
        clientId: userId,
        fromGroupId: _groupId!,
        toGroupId: null, // Indicates removal
        reason: reason,
      );
      if (!mounted) return;
      ref.invalidate(groupRemovalsProvider(_groupId));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Клиент успешно удален из группы')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка при удалении клиента: $e')),
      );
      return; // Do not update local state if API fails
    }

    setState(() {
      _members.removeWhere((user) => user.id == userId);
      if (_membersToAdd.contains(userId)) {
        _membersToAdd.remove(userId);
      } else if (!_membersToRemove.contains(userId)) {
        _membersToRemove.add(userId);
      }
    });
  }

  void _handleMoveMember(String memberId) {
    final member = _members.firstWhere((m) => m.id == memberId);
    _showMoveMemberDialog(member);
  }

  Future<void> _showMoveMemberDialog(User member) async {
    final allGroups = await ref.read(trainingGroupsProvider().future);

    if (!context.mounted) return;

    final otherGroups = allGroups.where((g) => g.id != _groupId).toList();

    String? destinationGroupId;
    final reasonController = TextEditingController();
    final dialogFormKey = GlobalKey<FormState>();

    final dialogContext = context;
    final confirmed = await showDialog<bool>(
      context: dialogContext,
      builder: (context) {
        return AlertDialog(
          title: Text('Переместить ${member.fullName}'),
          content: Form(
            key: dialogFormKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'В группу'),
                  items: otherGroups.map((group) {
                    return DropdownMenuItem(
                      value: group.id,
                      child: Text(group.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    destinationGroupId = value;
                  },
                  validator: (value) =>
                      value == null ? 'Выберите группу' : null,
                ),
                TextFormField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Причина перемещения',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Укажите причину';
                    }
                    if (value.length < 5) {
                      return 'Причина должна быть не менее 5 символов';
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
            ElevatedButton(
              onPressed: () {
                if (dialogFormKey.currentState!.validate()) {
                  Navigator.of(context).pop(true);
                }
              },
              child: const Text('Переместить'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && destinationGroupId != null) {
      if (!mounted) return;
      setState(() => _isLoading = true);

      final logData = {
        'clientId': member.id,
        'fromGroupId': _groupId,
        'toGroupId': destinationGroupId,
        'reason': reasonController.text,
      };
      print('[MOVE CLIENT] Attempting to move client with data: $logData');

      try {
        await ApiService.moveClient(
          clientId: member.id,
          fromGroupId: _groupId!,
          toGroupId: destinationGroupId!,
          reason: reasonController.text,
        );

        print('[MOVE CLIENT] API call successful.');

        if (!mounted) return;
        ref.invalidate(groupMovementsProvider(_groupId));
        setState(() {
          _members.removeWhere((m) => m.id == member.id);
        });

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Клиент успешно перемещен.')),
        );
      } catch (e) {
        print('[MOVE CLIENT] Error during move client: $e');

        if (!mounted) return;
        String errorMessage = 'Произошла неизвестная ошибка.';
        final eString = e.toString().toLowerCase();

        if (eString.contains('target group is already full')) {
          errorMessage = 'Целевая группа уже заполнена.';
        } else if (eString.contains('target group not found')) {
          errorMessage = 'Целевая группа не найдена.';
        } else {
          errorMessage = 'Ошибка перемещения: $e';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  void _showAddMemberDialog() {
    final currentMemberIds = _members.map((u) => u.id).toList();
    final availableClients = _allUsers.where((user) {
      return user.roles.any((role) => role.name == 'client') &&
          !currentMemberIds.contains(user.id);
    }).toList();

    showDialog(
      context: context,
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateDialog) {
            final filteredClients = availableClients.where((user) {
              final query = searchQuery.toLowerCase();
              return user.fullName.toLowerCase().contains(query) ||
                  (user.phone?.contains(query) ?? false);
            }).toList();

            return AlertDialog(
              title: const Text('Добавить клиента'),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      onChanged: (value) {
                        setStateDialog(() {
                          searchQuery = value;
                        });
                      },
                      decoration: const InputDecoration(
                        labelText: 'Поиск по ФИО или телефону',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: filteredClients.isEmpty
                          ? const Text('Клиенты не найдены.')
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: filteredClients.length,
                              itemBuilder: (context, index) {
                                final user = filteredClients[index];
                                return ListTile(
                                  title: Text(user.fullName),
                                  subtitle: Text(user.phone ?? 'Нет телефона'),
                                  onTap: () {
                                    setState(() {
                                      _members.add(user);
                                      if (_membersToRemove.contains(user.id)) {
                                        _membersToRemove.remove(user.id);
                                      } else if (!_membersToAdd.contains(
                                        user.id,
                                      )) {
                                        _membersToAdd.add(user.id);
                                      }
                                    });
                                    Navigator.of(context).pop();
                                  },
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
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = _groupId != null;
    final currentUser = ref.watch(authProvider).value?.user;
    final canAnnounce =
        currentUser != null &&
        (AppAccess.isManagerOrAdmin(currentUser) ||
            currentUser.id == _initialGroup?.primaryTrainerId ||
            currentUser.id == _initialGroup?.primaryInstructorId);

    // В карточке тренировочной группы остался один формат — «Группа».
    // Подставляем его сразу, чтобы не заставлять выбирать из одного пункта.
    ref.listen(trainingGroupTypesProvider, (_, next) {
      final types = next.valueOrNull;
      if (_selectedGroupTypeId == null && types != null && types.isNotEmpty) {
        setState(() => _selectedGroupTypeId = types.first.id);
      }
    });

    return DefaultTabController(
      length: isEditing ? 5 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: isEditing
              ? ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _nameController,
                  builder: (context, value, child) {
                    final name = value.text.trim();
                    return Text(
                      name.isEmpty ? 'Группа' : 'Группа: $name',
                      overflow: TextOverflow.ellipsis,
                    );
                  },
                )
              : const Text('Создать группу'),
          actions: [
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _isLoading ? null : _saveForm,
            ),
          ],
          bottom: isEditing
              ? const TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: [
                    Tab(text: 'Основное'),
                    Tab(text: 'Расписание'),
                    Tab(text: 'Объявления'),
                    Tab(text: 'Фото'),
                    Tab(text: 'История'),
                  ],
                )
              : null,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [
                  SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: _nameController,
                            style: Theme.of(context).textTheme.bodyMedium,
                            decoration: InputDecoration(
                              labelText: 'Название группы *',
                              labelStyle: Theme.of(
                                context,
                              ).textTheme.labelMedium,
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Пожалуйста, введите название';
                              }
                              return null;
                            },
                          ),
                          TextFormField(
                            controller: _descriptionController,
                            style: Theme.of(context).textTheme.bodySmall,
                            decoration: InputDecoration(
                              labelText: 'Описание',
                              labelStyle: Theme.of(
                                context,
                              ).textTheme.labelMedium,
                            ),
                            maxLines: 1,
                          ),
                          ref
                              .watch(trainingGroupTypesProvider)
                              .when(
                                data: (types) {
                                  if (types.isEmpty) {
                                    return const SizedBox.shrink();
                                  }
                                  if (types.length == 1) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                      ),
                                      child: Text(
                                        'Тип группы: ${types.first.title}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodySmall,
                                      ),
                                    );
                                  }
                                  return DropdownButtonFormField<String>(
                                    isExpanded: true,
                                    initialValue: _selectedGroupTypeId,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                    decoration: InputDecoration(
                                      labelText: 'Тип группы',
                                      labelStyle: Theme.of(
                                        context,
                                      ).textTheme.labelMedium,
                                    ),
                                    items: types.map((type) {
                                      return DropdownMenuItem(
                                        value: type.id,
                                        child: Text(
                                          type.title,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodySmall,
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (value) {
                                      setState(() {
                                        _selectedGroupTypeId = value;
                                      });
                                    },
                                    validator: (value) {
                                      if (value == null) {
                                        return 'Пожалуйста, выберите тип группы';
                                      }
                                      return null;
                                    },
                                  );
                                },
                                loading: () => const SizedBox.shrink(),
                                error: (err, stack) =>
                                    Center(child: Text('Ошибка: $err')),
                              ),
                          _buildUserSelectionTile(
                            title: 'Основной тренер',
                            selectedUserId: _selectedPrimaryTrainerId,
                            availableUsers: _trainers,
                            onUserChanged: (value) => setState(() {
                              _selectedPrimaryTrainerId = value;
                              _initialGroup = _initialGroup?.copyWith(
                                primaryTrainerId: value,
                              );
                            }),
                          ),
                          _buildUserSelectionTile(
                            title: 'Основной инструктор (опционально)',
                            selectedUserId: _selectedPrimaryInstructorId,
                            availableUsers: _instructors,
                            onUserChanged: (value) => setState(() {
                              _selectedPrimaryInstructorId = value;
                              _initialGroup = _initialGroup?.copyWith(
                                primaryInstructorId: value,
                              );
                            }),
                          ),
                          _buildUserSelectionTile(
                            title: 'Ответственный менеджер (опционально)',
                            selectedUserId: _selectedResponsibleManagerId,
                            availableUsers: _managers,
                            onUserChanged: (value) => setState(() {
                              _selectedResponsibleManagerId = value;
                              _initialGroup = _initialGroup?.copyWith(
                                responsibleManagerId: value,
                              );
                            }),
                          ),
                          ref
                              .watch(allRoomsProvider)
                              .when(
                                data: (rooms) {
                                  final hasCurrent =
                                      _selectedPrimaryRoomId != null &&
                                      !rooms.any(
                                        (room) =>
                                            room.id == _selectedPrimaryRoomId,
                                      );
                                  return DropdownButtonFormField<String?>(
                                    isExpanded: true,
                                    initialValue: _selectedPrimaryRoomId,
                                    decoration: InputDecoration(
                                      labelText: 'Основное помещение',
                                      labelStyle: const TextStyle(fontSize: 12),
                                      suffixIcon: _selectedPrimaryRoomId == null
                                          ? null
                                          : IconButton(
                                              tooltip:
                                                  'Открыть карточку помещения',
                                              icon: const Icon(
                                                Icons.search,
                                                size: 18,
                                              ),
                                              onPressed: () => _openRoomCard(
                                                _selectedPrimaryRoomId,
                                              ),
                                            ),
                                    ),
                                    items: [
                                      const DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text('Не выбрано'),
                                      ),
                                      if (hasCurrent)
                                        DropdownMenuItem<String?>(
                                          value: _selectedPrimaryRoomId,
                                          child: const Text(
                                            'Текущее помещение',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      for (final room in rooms)
                                        DropdownMenuItem<String?>(
                                          value: room.id,
                                          child: Text(
                                            room.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    onChanged: (value) => setState(() {
                                      _selectedPrimaryRoomId = value;
                                      _initialGroup = _initialGroup?.copyWith(
                                        primaryRoomId: value,
                                      );
                                    }),
                                  );
                                },
                                loading: () => const LinearProgressIndicator(),
                                error: (error, stackTrace) => Text(
                                  'Не удалось загрузить помещения: $error',
                                ),
                              ),
                          ref
                              .watch(trainingPlansCatalogProvider(false))
                              .when(
                                data: (plans) {
                                  final hasCurrent =
                                      _selectedProgramId != null &&
                                      !plans.any(
                                        (plan) => plan.id == _selectedProgramId,
                                      );
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 12),
                                    child: DropdownButtonFormField<String?>(
                                      isExpanded: true,
                                      initialValue: _selectedProgramId,
                                      decoration: const InputDecoration(
                                        labelText: 'План тренировок',
                                      ),
                                      items: [
                                        const DropdownMenuItem<String?>(
                                          value: null,
                                          child: Text('Не выбрана'),
                                        ),
                                        if (hasCurrent)
                                          DropdownMenuItem<String?>(
                                            value: _selectedProgramId,
                                            child: const Text(
                                              'Текущая программа',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        for (final plan in plans)
                                          DropdownMenuItem<String?>(
                                            value: plan.id,
                                            child: Text(
                                              plan.name,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                      ],
                                      onChanged: (value) => setState(() {
                                        _selectedProgramId = value;
                                      }),
                                    ),
                                  );
                                },
                                loading: () => const Padding(
                                  padding: EdgeInsets.only(top: 12),
                                  child: LinearProgressIndicator(),
                                ),
                                error: (error, stackTrace) => Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Text(
                                    'Не удалось загрузить программы: $error',
                                  ),
                                ),
                              ),
                          TextFormField(
                            controller: _maxParticipantsController,
                            style: Theme.of(context).textTheme.bodySmall,
                            decoration: InputDecoration(
                              labelText: 'Макс. участников',
                              labelStyle: Theme.of(
                                context,
                              ).textTheme.labelMedium,
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null ||
                                  int.tryParse(value) == null) {
                                return 'Пожалуйста, введите число';
                              }
                              return null;
                            },
                          ),
                          ListTile(
                            title: Text(
                              'Дата начала: ${DateFormat('dd.MM.yyyy').format(_startDate)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            trailing: const Icon(Icons.calendar_today),
                            onTap: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate: _startDate,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (pickedDate != null) {
                                setState(() {
                                  _startDate = pickedDate;
                                });
                              }
                            },
                          ),
                          ListTile(
                            title: Text(
                              'Дата окончания: ${_endDate != null ? DateFormat('dd.MM.yyyy').format(_endDate!) : 'Не указана'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            trailing: const Icon(Icons.calendar_today),
                            onTap: () async {
                              final pickedDate = await showDatePicker(
                                context: context,
                                initialDate:
                                    _endDate ??
                                    _startDate.add(const Duration(days: 365)),
                                firstDate: _startDate,
                                lastDate: DateTime(2100),
                              );
                              if (pickedDate != null) {
                                setState(() {
                                  _endDate = pickedDate;
                                });
                              }
                            },
                          ),
                          SwitchListTile(
                            title: Text(
                              'Активна',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            value: _isActive,
                            onChanged: (value) {
                              setState(() {
                                _isActive = value;
                              });
                            },
                          ),
                          const Divider(),
                          Text(
                            'Члены группы',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),

                          GroupMemberList(
                            members: _members,
                            onAdd: () => _showAddMemberDialog(),
                            onRemove: (userId, reason) =>
                                _handleRemoveMember(userId, reason),
                            onMove: (userId) => _handleMoveMember(userId),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isEditing) ...[
                    SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Расписание группы',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          _GroupScheduleEditor(
                            groupId: _groupId,
                            trainerName: _selectedTrainerName,
                          ),
                        ],
                      ),
                    ),
                    GroupAnnouncementsTab(
                      groupId: _groupId,
                      canPublish: canAnnounce,
                      canManage: AppAccess.isManagerOrAdmin(currentUser),
                      currentUserId: currentUser?.id,
                    ),
                    GroupPhotosTab(
                      groupId: _groupId,
                      photoUrls: _initialGroup?.photoUrls ?? const [],
                      canEdit: canAnnounce,
                      onChanged: _loadGroupData,
                    ),
                    GroupHistoryTab(groupId: _groupId),
                  ],
                ],
              ),
      ),
    );
  }
}

class _GroupScheduleEditor extends ConsumerStatefulWidget {
  const _GroupScheduleEditor({required this.groupId, this.trainerName});

  final String groupId;
  final String? trainerName;

  @override
  ConsumerState<_GroupScheduleEditor> createState() =>
      _GroupScheduleEditorState();
}

class _GroupScheduleEditorState extends ConsumerState<_GroupScheduleEditor> {
  bool _savingActive = false;

  String get groupId => widget.groupId;

  String? get _trainerName => widget.trainerName;

  @override
  Widget build(BuildContext context) {
    final ruleAsync = ref.watch(groupScheduleRuleProvider(groupId));
    return ruleAsync.when(
      data: (view) => _content(context, ref, view),
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) =>
          Text('Не удалось загрузить расписание: $error'),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    GroupScheduleRuleView view,
  ) {
    final rule = view.rule;
    if (rule == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Расписание ещё не задано'),
          ),
          FilledButton.tonalIcon(
            onPressed: () => _openDialog(context, ref, view),
            icon: const Icon(Icons.event_repeat),
            label: const Text('Настроить расписание'),
          ),
        ],
      );
    }

    final weekdayText = rule.weekdays.map(_weekdayName).join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event_repeat),
          title: const Text('По дням недели'),
          subtitle: Text(
            [
              '${_timeText(rule.startTime)} · ${rule.durationMinutes} мин',
              weekdayText,
              view.roomName ?? 'Помещение не выбрано',
              if (!rule.isActive) 'Неактивно',
            ].join('\n'),
          ),
        ),
        if (view.periodOpen)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 4, bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Дата окончания группы не задана. Расписание можно сохранить, '
              'а при создании занятий выбрать, до какой даты их создать. '
              'По умолчанию занятия создаются на месяц вперёд.',
            ),
          ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: const Text('Расписание активно'),
          subtitle: Text(
            rule.isActive
                ? 'Занятия создаются по правилу'
                : 'Занятия приостановлены',
          ),
          value: rule.isActive,
          onChanged: _savingActive
              ? null
              : (value) => _setActive(context, ref, rule, value),
        ),
        if (rule.isActive && view.lessons.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Ближайшие занятия',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          for (final lesson in view.lessons.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                CenterTime.format(lesson.startAt, 'dd.MM.yyyy HH:mm'),
              ),
            ),
        ] else if (rule.isActive && view.dates.isNotEmpty) ...[
          const SizedBox(height: 4),
          const Text(
            'Занятия ещё не созданы',
            style: TextStyle(color: Colors.orange),
          ),
          const SizedBox(height: 4),
          Text(
            'Ближайшие даты (предпросмотр)',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          for (final date in view.dates.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                '${CenterTime.format(date, 'dd.MM.yyyy')}, '
                '${_timeText(rule.startTime)}',
              ),
            ),
          if (view.dates.length > 6) Text('… и ещё ${view.dates.length - 6}'),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: () => _openDialog(context, ref, view),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Изменить'),
            ),
            FilledButton.tonalIcon(
              onPressed: rule.isActive && view.roomId != null
                  ? () => _generate(context, ref, view)
                  : null,
              icon: const Icon(Icons.event_available),
              label: const Text('Создать занятия'),
            ),
            if (view.slotId != null && view.lessons.isNotEmpty)
              TextButton.icon(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SlotLessonsScreen(
                      slot: {
                        'id': view.slotId,
                        'format': 3,
                        'group_id': groupId,
                        'duration_minutes': rule.durationMinutes,
                      },
                      trainerName: _trainerName,
                      roomName: view.roomName,
                      seriesLabel: 'По дням недели',
                      initialTabIndex: 1,
                    ),
                  ),
                ),
                icon: const Icon(Icons.list_alt),
                label: const Text('Все занятия группы'),
              ),
          ],
        ),
      ],
    );
  }

  void _showError(BuildContext context, String message) {
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: colors.error,
        content: Text(message, style: TextStyle(color: colors.onError)),
      ),
    );
  }

  Future<void> _setActive(
    BuildContext context,
    WidgetRef ref,
    GroupScheduleRule rule,
    bool value,
  ) async {
    setState(() => _savingActive = true);
    try {
      await ApiService.saveGroupScheduleRule(
        groupId,
        GroupScheduleRule(
          id: rule.id,
          groupId: groupId,
          step: rule.step,
          weekdays: rule.weekdays,
          startTime: rule.startTime,
          durationMinutes: rule.durationMinutes,
          isActive: value,
        ),
      );
      ref.invalidate(groupScheduleRuleProvider(groupId));
    } catch (error) {
      if (context.mounted) {
        _showError(context, 'Не удалось изменить активность: $error');
      }
    } finally {
      if (mounted) setState(() => _savingActive = false);
    }
  }

  Future<void> _openDialog(
    BuildContext context,
    WidgetRef ref,
    GroupScheduleRuleView view,
  ) async {
    final result = await showDialog<GroupScheduleRule>(
      context: context,
      builder: (context) =>
          _GroupScheduleRuleDialog(groupId: groupId, initial: view.rule),
    );
    if (result == null) return;
    try {
      await ApiService.saveGroupScheduleRule(groupId, result);
      ref.invalidate(groupScheduleRuleProvider(groupId));
    } catch (error) {
      if (context.mounted) {
        _showError(context, 'Не удалось сохранить расписание: $error');
      }
    }
  }

  Future<void> _generate(
    BuildContext context,
    WidgetRef ref,
    GroupScheduleRuleView view,
  ) async {
    final now = DateTime.now();
    final firstDate = view.periodStart.isAfter(now)
        ? view.periodStart
        : DateTime(now.year, now.month, now.day);
    final lastDate = view.periodEnd ?? now.add(const Duration(days: 365 * 5));
    if (lastDate.isBefore(firstDate)) {
      _showError(context, 'Период группы уже закончился');
      return;
    }
    var initialDate = view.periodEnd ?? now.add(const Duration(days: 30));
    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(lastDate)) initialDate = lastDate;

    final endDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: 'Создать занятия до',
      cancelText: 'Отмена',
      confirmText: 'Создать',
      locale: const Locale('ru'),
    );
    if (endDate == null || !context.mounted) return;

    final rule = view.rule;
    final slotId = view.slotId;
    if (rule == null || slotId == null) {
      _showError(context, 'Расписание группы ещё не настроено');
      return;
    }
    final dates = rule
        .occurrences(
          anchor: view.periodStart,
          from: firstDate,
          to: endDate,
          limit: 365,
        )
        .map(
          (date) => DateTime(
            date.year,
            date.month,
            date.day,
            rule.startTime.hour,
            rule.startTime.minute,
          ),
        )
        .toList();
    if (dates.isEmpty) {
      _showError(context, 'В выбранном периоде нет дат по расписанию');
      return;
    }

    var slotPublished = true;
    try {
      final slot = await ApiService.getTrainingSlot(slotId);
      slotPublished =
          (slot['status'] as num?)?.toInt() ==
          TrainingSlotStatus.published.value;
    } catch (_) {
      // Если статус не загрузился, предупреждаем как для опубликованного.
    }
    if (slotPublished && context.mounted) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Слот опубликован'),
          content: const Text(
            'Новые занятия группы сразу будут опубликованы: клиенты увидят '
            'их, а отмены и переносы начнут приходить в уведомлениях.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Продолжить'),
            ),
          ],
        ),
      );
      if (confirmed != true || !context.mounted) return;
    }

    try {
      final result = await ApiService.generateGroupLessons(
        groupId,
        dates: dates,
      );
      final lessons = (result['lessons'] as List? ?? const []);
      final conflicts = (result['conflicts'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      if (!context.mounted) return;
      if (conflicts.isNotEmpty) {
        final resolved = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (context) => LessonConflictsScreen(
              groupId: groupId,
              slotId: slotId,
              dates: dates,
              conflicts: conflicts,
              trainerName: _trainerName,
              roomName: view.roomName,
            ),
          ),
        );
        if (resolved != true || !context.mounted) return;
        ref.invalidate(groupScheduleRuleProvider(groupId));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Занятия созданы')));
        return;
      }
      ref.invalidate(groupScheduleRuleProvider(groupId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Создано занятий: ${lessons.length}')),
      );
    } catch (error) {
      if (context.mounted) {
        _showError(context, 'Не удалось создать занятия: $error');
      }
    }
  }
}

class _GroupScheduleRuleDialog extends StatefulWidget {
  const _GroupScheduleRuleDialog({required this.groupId, this.initial});

  final String groupId;
  final GroupScheduleRule? initial;

  @override
  State<_GroupScheduleRuleDialog> createState() =>
      _GroupScheduleRuleDialogState();
}

class _GroupScheduleRuleDialogState extends State<_GroupScheduleRuleDialog> {
  static const _durations = [30, 45, 60, 75, 90, 120];

  late Set<int> _weekdays = {
    for (final day in widget.initial?.weekdays ?? const <int>[1]) day,
  };
  late TimeOfDayCustom _start =
      widget.initial?.startTime ?? const TimeOfDayCustom(hour: 10, minute: 0);
  late int _duration = _durations.contains(widget.initial?.durationMinutes)
      ? widget.initial!.durationMinutes
      : 60;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_weekdays.isEmpty) _weekdays = {1};
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _start.hour, minute: _start.minute),
    );
    if (picked == null) return;
    setState(() {
      _start = TimeOfDayCustom(hour: picked.hour, minute: picked.minute);
    });
  }

  void _toggleDay(int day) {
    setState(() {
      _error = null;
      if (_weekdays.contains(day)) {
        _weekdays.remove(day);
      } else {
        _weekdays.add(day);
      }
    });
  }

  void _submit() {
    if (_weekdays.isEmpty) {
      setState(() => _error = 'Выберите хотя бы один день недели');
      return;
    }
    Navigator.pop(
      context,
      GroupScheduleRule(
        id: widget.initial?.id,
        groupId: widget.groupId,
        step: GroupScheduleStep.weekly,
        weekdays: _weekdays.toList()..sort(),
        startTime: _start,
        durationMinutes: _duration,
        isActive: widget.initial?.isActive ?? true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.initial == null ? 'Настроить расписание' : 'Изменить расписание',
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Дни недели'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var day = 1; day <= 7; day++)
                    FilterChip(
                      label: Text(_weekdayName(day)),
                      selected: _weekdays.contains(day),
                      onSelected: (_) => _toggleDay(day),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pickTime,
                      child: Text('Начало: ${_timeText(_start)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      isExpanded: true,
                      initialValue: _duration,
                      decoration: const InputDecoration(
                        labelText: 'Длительность',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final minutes in _durations)
                          DropdownMenuItem(
                            value: minutes,
                            child: Text('$minutes мин'),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _duration = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Сохранить')),
      ],
    );
  }
}

String _weekdayName(int day) {
  const names = [
    '',
    'Понедельник',
    'Вторник',
    'Среда',
    'Четверг',
    'Пятница',
    'Суббота',
    'Воскресенье',
  ];
  return day >= 1 && day <= 7 ? names[day] : '—';
}

String _timeText(TimeOfDayCustom time) {
  return '${time.hour.toString().padLeft(2, '0')}:'
      '${time.minute.toString().padLeft(2, '0')}';
}
