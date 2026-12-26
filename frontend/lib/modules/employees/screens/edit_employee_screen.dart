import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitman_common/fitman_common.dart';
import '../../../services/api_service.dart';
import '../../clients/providers/training_catalogs_provider.dart';
import '../../clients/screens/full_screen_photo_editor.dart';
import '../../users/providers/auth_provider.dart';
import '../../users/screens/user_list_screen.dart';
import '../widgets/client_staff_picker_dialog.dart';
import '../widgets/competency_tab.dart';
import '../../catalogs/configs/catalog_configs.dart';
import '../../catalogs/ui/catalog_form_screen.dart';

class EditEmployeeScreen extends ConsumerStatefulWidget {
  final User user;

  const EditEmployeeScreen({super.key, required this.user});

  @override
  ConsumerState<EditEmployeeScreen> createState() => _EditEmployeeScreenState();
}

class _EditEmployeeScreenState extends ConsumerState<EditEmployeeScreen>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  final GlobalKey<CompetencyTabState> _competencyKey =
      GlobalKey<CompetencyTabState>();
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dateOfBirthController = TextEditingController();
  final _specializationController = TextEditingController();
  final _workExperienceController = TextEditingController();
  final _clientNoteController = TextEditingController();

  String? _selectedGender;
  bool _trackCalories = true;
  double _coeffActivity = 1.2;
  String? _selectedGoalId;
  String? _selectedLevelId;
  String? _photoUrl;
  String? _managerId;
  String? _trainerId;
  String? _instructorId;
  List<User> _managers = const [];
  List<User> _trainers = const [];
  List<User> _instructors = const [];

  List<Role> _allRoles = [];
  List<String> _selectedRoleNames = [];
  List<String> _initialRoleNames = [];
  bool _rolesLoading = false;
  String? _rolesError;

  bool _canMaintainEquipment = false;
  QualificationLevel _qualificationLevel = QualificationLevel.experienced;
  bool _isDuty = false;
  bool _canReplaceTrainer = false;
  bool _canCreatePlan = false;

  Matrix4 _currentAvatarTransform = Matrix4.identity();
  String? _avatarUrlWithCacheBust;
  ui.Image? _editedAvatarImage;
  bool _hasUnsavedChanges = false;

  bool _isLoading = false;
  String? _error;

  bool get isEmployee => widget.user.roles.any(
    (r) => ['admin', 'manager', 'trainer', 'instructor'].contains(r.name),
  );

  bool get isClient => widget.user.roles.any((r) => r.name == 'client');

  @override
  void initState() {
    super.initState();
    if (isEmployee) {
      _tabController = TabController(length: 3, vsync: this);
    } else if (!isClient) {
      _tabController = TabController(length: 2, vsync: this);
    }
    final user = widget.user;
    _emailController.text = user.email ?? '';
    _firstNameController.text = user.firstName;
    _lastNameController.text = user.lastName;
    _middleNameController.text = user.middleName ?? '';
    _phoneController.text = user.phone ?? '';
    _dateOfBirthController.text =
        user.dateOfBirth?.toIso8601String().split('T').first ?? '';
    _selectedGender = user.gender;
    _photoUrl = user.photoUrl;

    _trackCalories = user.clientProfile?.trackCalories ?? true;
    _coeffActivity = user.clientProfile?.coeffActivity ?? 1.2;
    _selectedGoalId = user.clientProfile?.goalTrainingId;
    _selectedLevelId = user.clientProfile?.levelTrainingId;
    _clientNoteController.text = user.clientProfile?.note ?? '';
    _managerId = user.clientProfile?.managerId;
    _trainerId = user.clientProfile?.trainerId;
    _instructorId = user.clientProfile?.instructorId;
    if (isClient) {
      _loadStaffOptions();
    }

    _selectedRoleNames = user.roles.map((role) => role.name).toList();
    _initialRoleNames = List<String>.from(_selectedRoleNames);
    if (isEmployee) {
      _rolesLoading = true;
      _loadRoles();
    }

    _specializationController.text = user.employeeProfile?.specialization ?? '';
    _workExperienceController.text =
        user.employeeProfile?.workExperience?.toString() ?? '';
    _canMaintainEquipment = user.employeeProfile?.canMaintainEquipment ?? false;
    _qualificationLevel =
        user.employeeProfile?.qualificationLevel ??
        QualificationLevel.experienced;
    _isDuty =
        (user.instructorProfile?.isDuty ?? user.managerProfile?.isDuty) ??
        false;
    _canReplaceTrainer = user.instructorProfile?.canReplaceTrainer ?? false;
    _canCreatePlan = user.instructorProfile?.canCreatePlan ?? false;

    _updateAvatarUrlForCacheBusting();
  }

  Future<void> _loadRoles() async {
    try {
      final roles = await ApiService.getAllRoles();
      if (!mounted) return;
      setState(() {
        // Роль «Клиент» можно выдать и сотруднику: он сможет выбрать её
        // при входе и записываться на услуги/курсы как клиент.
        _allRoles = roles;
        _rolesLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _rolesError = 'Не удалось загрузить роли: $error';
        _rolesLoading = false;
      });
    }
  }

  /// Загружает списки сотрудников для отображения назначенных клиенту.
  Future<void> _loadStaffOptions() async {
    try {
      final results = await Future.wait<List<User>>([
        ApiService.getUsers(role: 'manager'),
        ApiService.getUsers(role: 'trainer'),
        ApiService.getUsers(role: 'instructor'),
      ]);
      if (!mounted) return;
      setState(() {
        _managers = results[0];
        _trainers = results[1];
        _instructors = results[2];
      });
    } catch (_) {
      // Список не загрузился — назначение можно выбрать в попапе.
    }
  }

  @override
  void dispose() {
    _tabController?.dispose();
    _emailController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _middleNameController.dispose();
    _phoneController.dispose();
    _dateOfBirthController.dispose();
    _specializationController.dispose();
    _workExperienceController.dispose();
    _clientNoteController.dispose();
    super.dispose();
  }

  void _updateAvatarUrlForCacheBusting() {
    if (_photoUrl != null) {
      setState(() {
        _avatarUrlWithCacheBust =
            '${Uri.parse(ApiService.baseUrl).replace(path: _photoUrl!).toString()}?v=${DateTime.now().millisecondsSinceEpoch}';
      });
    }
  }

  Future<void> _uploadAndReplaceAvatar() async {
    final platformFile = await FilePicker.pickFile(type: FileType.image);
    if (platformFile == null) return;
    final fileName = platformFile.name;
    final fileBytes = await platformFile.readAsBytes();

    try {
      final response = await ApiService.uploadAvatar(
        fileBytes,
        fileName,
        widget.user.id,
      );
      if (!mounted) return;

      setState(() {
        _photoUrl = response['photoUrl'];
        _editedAvatarImage = null;
        _hasUnsavedChanges = false;
        _currentAvatarTransform = Matrix4.identity();
        _updateAvatarUrlForCacheBusting();
      });
      ref.invalidate(employeesProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Фото успешно сохранено'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка загрузки нового фото аватара: $e')),
      );
    }
  }

  Future<void> _saveAvatar() async {
    if (_editedAvatarImage == null) return;

    final byteData = await _editedAvatarImage!.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (!mounted) return;
    final imageBytes = byteData?.buffer.asUint8List();

    if (imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось обработать изображение')),
      );
      return;
    }

    try {
      final response = await ApiService.uploadAvatar(
        imageBytes,
        'avatar.png',
        widget.user.id,
      );
      if (!mounted) return;

      setState(() {
        _photoUrl = response['photoUrl'];
        _editedAvatarImage = null;
        _hasUnsavedChanges = false;
        _updateAvatarUrlForCacheBusting();
      });

      ref.invalidate(employeesProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Фото успешно сохранено'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка сохранения фото аватара: $e')),
      );
    }
  }

  Future<void> _editAvatar() async {
    if (_avatarUrlWithCacheBust == null) {
      _uploadAndReplaceAvatar();
      return;
    }

    final result = await Navigator.push<dynamic>(
      context,
      MaterialPageRoute(
        builder: (context) => FullScreenPhotoEditor(
          imageUrl: _avatarUrlWithCacheBust!,
          initialTransform: _currentAvatarTransform,
        ),
      ),
    );

    if (result != null && result is (ui.Image, Matrix4)) {
      setState(() {
        _editedAvatarImage = result.$1;
        _currentAvatarTransform = result.$2;
        _hasUnsavedChanges = true;
      });
    }
  }

  Future<void> _updateUser() async {
    final formState = _formKey.currentState;
    if (formState != null && !formState.validate()) return;
    final willBeClient = _selectedRoleNames.contains('client');
    if (!willBeClient && _selectedRoleNames.isEmpty) {
      setState(() => _error = 'У пользователя должна быть хотя бы одна роль.');
      return;
    }
    if (willBeClient && _managerId == null) {
      setState(() => _error = 'Укажите менеджера клиента.');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Укажите менеджера клиента')));
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      Map<String, dynamic>? clientProfileData;
      if (willBeClient) {
        clientProfileData = {
          'goal_training_id': _selectedGoalId,
          'level_training_id': _selectedLevelId,
          'track_calories': _trackCalories,
          'coeff_activity': _coeffActivity,
          'note': _clientNoteController.text.trim(),
          'manager_id': _managerId,
          'trainer_id': _trainerId,
          'instructor_id': _instructorId,
        };
      }

      Map<String, dynamic>? employeeProfileData;
      Map<String, dynamic>? instructorProfileData;
      Map<String, dynamic>? managerProfileData;
      Map<String, dynamic>? trainerProfileData;

      if (isEmployee) {
        employeeProfileData = {
          'specialization': _specializationController.text.trim(),
          'work_experience': int.tryParse(
            _workExperienceController.text.trim(),
          ),
          'can_maintain_equipment': _canMaintainEquipment,
          'qualification_level': _qualificationLevel.code,
        };

        if (widget.user.roles.any((r) => r.name == 'instructor')) {
          instructorProfileData = {
            'is_duty': _isDuty,
            'can_replace_trainer': _canReplaceTrainer,
            'can_create_plan': _canCreatePlan,
          };
        }
        if (widget.user.roles.any((r) => r.name == 'manager')) {
          managerProfileData = {'is_duty': _isDuty};
        }
        if (widget.user.roles.any((r) => r.name == 'trainer')) {
          trainerProfileData = {};
        }
      }

      final request = UpdateUserRequest(
        id: widget.user.id,
        email: _emailController.text.trim(),
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        middleName: _middleNameController.text.trim(),
        phone: _phoneController.text.trim(),
        gender: _selectedGender,
        dateOfBirth: _dateOfBirthController.text.trim().isNotEmpty
            ? DateTime.parse(_dateOfBirthController.text.trim())
            : null,
        clientProfile: clientProfileData,
        employeeProfile: employeeProfileData,
        instructorProfile: instructorProfileData,
        managerProfile: managerProfileData,
        trainerProfile: trainerProfileData,
      );

      await ApiService.updateUser(request);

      final rolesChanged = !_sameRoleSets(
        _selectedRoleNames,
        _initialRoleNames,
      );
      if (rolesChanged) {
        await ApiService.updateUserRoles(widget.user.id, _selectedRoleNames);
      }

      ref.invalidate(employeesProvider);

      if (!mounted) return;
      setState(() {
        _initialRoleNames = List<String>.from(_selectedRoleNames);
        _error = null;
      });
      final addedClientRole =
          !widget.user.roles.any((role) => role.name == 'client') &&
          _selectedRoleNames.contains('client');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            addedClientRole
                ? 'Изменения сохранены. Сотруднику нужно войти заново и выбрать роль «Клиент»'
                : 'Изменения сохранены',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Не удалось сохранить: $_error')));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  bool _sameRoleSets(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final setA = a.toSet();
    final setB = b.toSet();
    return setA.length == setB.length && setA.containsAll(setB);
  }

  @override
  Widget build(BuildContext context) {
    if (isEmployee) {
      // Build UI with tabs for employees
      return Scaffold(
        appBar: AppBar(
          title: Text('Редактирование: ${widget.user.shortName}'),
          actions: [_buildSaveAction()],
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Основное'),
              Tab(text: 'Компетенции ТО'),
              Tab(text: 'Роли'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildInfoForm(),
            CompetencyTab(
              key: _competencyKey,
              employeeId: widget.user.id.toString(),
            ),
            _buildRolesTab(),
          ],
        ),
      );
    } else if (!isClient) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Редактирование: ${widget.user.shortName}'),
          actions: [_buildSaveAction()],
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Основное'),
              Tab(text: 'Роли'),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [_buildInfoForm(), _buildRolesTab()],
        ),
      );
    } else {
      // Build UI without tabs for clients
      return Scaffold(
        appBar: AppBar(
          title: Text('Редактирование: ${widget.user.shortName}'),
          actions: [_buildSaveAction()],
        ),
        body: _buildInfoForm(),
      );
    }
  }

  Widget _buildSaveAction() {
    return IconButton(
      tooltip: 'Сохранить изменения',
      onPressed: _isLoading ? null : _saveCurrentTab,
      icon: _isLoading
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.save),
    );
  }

  Future<void> _saveCurrentTab() async {
    final competencyState = _competencyKey.currentState;
    if (isEmployee && _tabController?.index == 1 && competencyState != null) {
      await competencyState.saveChanges();
      return;
    }
    await _updateUser();
  }

  Widget _buildInfoForm() {
    final authState = ref.watch(authProvider);
    final currentUser = authState.value?.user;
    final canEditPhoto =
        currentUser != null &&
        !currentUser.roles.any((role) => role.name == 'client');

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: ListView(
          children: [
            if (canEditPhoto) ...[
              _buildAvatarSection(),
              const SizedBox(height: 16),
            ],
            _buildBasicInfoSection(),
            const SizedBox(height: 20),
            if (_selectedRoleNames.contains('client')) ...[
              _buildClientSpecificSection(),
              const SizedBox(height: 20),
            ],
            if (isEmployee) ...[
              _buildEmployeeInfoSection(),
              const SizedBox(height: 20),
            ],
            if (_error != null) ...[
              const SizedBox(height: 16),
              Text(
                _error!,
                style: const TextStyle(color: Colors.red),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarSection() {
    Widget avatarContent;
    if (_hasUnsavedChanges && _editedAvatarImage != null) {
      avatarContent = RawImage(image: _editedAvatarImage!, fit: BoxFit.cover);
    } else if (_photoUrl != null) {
      avatarContent = Image.network(
        _avatarUrlWithCacheBust!,
        fit: BoxFit.cover,
      );
    } else {
      avatarContent = const Icon(Icons.person, size: 50);
    }

    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _hasUnsavedChanges
                ? null
                : (_photoUrl != null ? _editAvatar : _uploadAndReplaceAvatar),
            child: ClipOval(
              child: SizedBox(width: 100, height: 100, child: avatarContent),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.cloud_upload),
                tooltip: 'Загрузить новое фото',
                onPressed: _uploadAndReplaceAvatar,
              ),
              if (_photoUrl != null)
                IconButton(
                  icon: const Icon(Icons.save),
                  tooltip: 'Сохранить изменения',
                  onPressed: _hasUnsavedChanges ? _saveAvatar : null,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Основная информация',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'Телефон',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.phone),
              ),
              keyboardType: TextInputType.phone,
              validator: (value) {
                if (value != null && value.isNotEmpty) {
                  final phoneRegExp = RegExp(
                    r'^(\+7|8)?[\s-]?\(?[489][0-9]{2}\)?[\s-]?[0-9]{3}[\s-]?[0-9]{2}[\s-]?[0-9]{2}$',
                  );
                  if (!phoneRegExp.hasMatch(value)) {
                    return 'Неверный формат телефона';
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) return 'Введите email';
                final emailRegExp = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                if (!emailRegExp.hasMatch(value)) {
                  return 'Неверный формат email';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _lastNameController,
                    decoration: const InputDecoration(
                      labelText: 'Фамилия *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => (value == null || value.isEmpty)
                        ? 'Введите фамилию'
                        : null,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _firstNameController,
                    decoration: const InputDecoration(
                      labelText: 'Имя *',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        (value == null || value.isEmpty) ? 'Введите имя' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _middleNameController,
              decoration: InputDecoration(
                labelText: isEmployee ? 'Отчество *' : 'Отчество',
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (isEmployee && (value == null || value.trim().isEmpty)) {
                  return 'Введите отчество';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              isExpanded: true,
              initialValue: _selectedGender,
              decoration: const InputDecoration(
                labelText: 'Пол',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'мужской', child: Text('Мужской')),
                DropdownMenuItem(value: 'женский', child: Text('Женский')),
              ],
              onChanged: (value) => setState(() => _selectedGender = value),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _dateOfBirthController,
              decoration: const InputDecoration(
                labelText: 'Дата рождения',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.calendar_today),
              ),
              readOnly: true,
              onTap: () async {
                final selectedDate = await showDatePicker(
                  context: context,
                  initialDate: _dateOfBirthController.text.isNotEmpty
                      ? DateTime.parse(_dateOfBirthController.text)
                      : DateTime.now(),
                  firstDate: DateTime(1900),
                  lastDate: DateTime.now(),
                );
                if (selectedDate != null) {
                  _dateOfBirthController.text = selectedDate
                      .toIso8601String()
                      .split('T')
                      .first;
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openGoalCard(List<GoalTraining> goals) {
    GoalTraining? found;
    for (final goal in goals) {
      if (goal.id == _selectedGoalId) {
        found = goal;
        break;
      }
    }
    final goal = found;
    if (goal == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatalogFormScreen<GoalTraining>(
          config: goalsCatalogConfig,
          item: goal,
          mode: CatalogFormMode.view,
        ),
      ),
    );
  }

  void _openLevelCard(List<LevelTraining> levels) {
    LevelTraining? found;
    for (final level in levels) {
      if (level.id == _selectedLevelId) {
        found = level;
        break;
      }
    }
    final level = found;
    if (level == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatalogFormScreen<LevelTraining>(
          config: levelsCatalogConfig,
          item: level,
          mode: CatalogFormMode.view,
        ),
      ),
    );
  }

  Widget _buildClientSpecificSection() {
    final goalsAsync = ref.watch(trainingGoalsProvider);
    final levelsAsync = ref.watch(trainingLevelsProvider);
    const coefficients = [1.2, 1.375, 1.55, 1.725, 1.9];
    final currentCoeff = coefficients.contains(_coeffActivity)
        ? _coeffActivity
        : coefficients.first;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Настройки',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildStaffField(
              label: 'Менеджер *',
              roleName: 'manager',
              roleLabel: 'Менеджер',
              selectedId: _managerId,
              options: _managers,
              onChanged: (id) => _managerId = id,
              required: true,
            ),
            _buildStaffField(
              label: 'Тренер',
              roleName: 'trainer',
              roleLabel: 'Тренер',
              selectedId: _trainerId,
              options: _trainers,
              onChanged: (id) => _trainerId = id,
            ),
            _buildStaffField(
              label: 'Инструктор',
              roleName: 'instructor',
              roleLabel: 'Инструктор',
              selectedId: _instructorId,
              options: _instructors,
              onChanged: (id) => _instructorId = id,
            ),
            const Divider(),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Отслеживать калории'),
              value: _trackCalories,
              onChanged: (value) {
                setState(() {
                  _trackCalories = value;
                });
              },
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<double>(
              isExpanded: true,
              key: ValueKey<String>('client-coeff-$currentCoeff'),
              initialValue: currentCoeff,
              decoration: InputDecoration(
                labelText: 'Коэффициент активности',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: 'Пояснение',
                  icon: const Icon(Icons.info_outline),
                  onPressed: _showActivityCoeffHelp,
                ),
              ),
              items: [
                for (final coeff in coefficients)
                  DropdownMenuItem<double>(
                    value: coeff,
                    child: Text(coeff.toString()),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _coeffActivity = value);
                }
              },
            ),
            const SizedBox(height: 16),
            goalsAsync.when(
              data: (goals) {
                final items = [
                  for (final goal in goals)
                    DropdownMenuItem<String>(
                      value: goal.id,
                      child: Text(goal.name),
                    ),
                ];
                if (_selectedGoalId != null &&
                    !goals.any((goal) => goal.id == _selectedGoalId)) {
                  items.add(
                    DropdownMenuItem<String>(
                      value: _selectedGoalId,
                      child: const Text('Текущее значение'),
                    ),
                  );
                }
                return DropdownButtonFormField<String>(
                  key: ValueKey<String>('edit-goal-$_selectedGoalId'),
                  initialValue: _selectedGoalId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Цель тренировок',
                    border: const OutlineInputBorder(),
                    suffixIcon: _selectedGoalId == null
                        ? null
                        : IconButton(
                            tooltip: 'Открыть карточку цели',
                            icon: const Icon(Icons.search),
                            onPressed: () => _openGoalCard(goals),
                          ),
                  ),
                  items: items,
                  onChanged: (value) => setState(() => _selectedGoalId = value),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Text('Ошибка загрузки целей: $err'),
            ),
            const SizedBox(height: 16),
            levelsAsync.when(
              data: (levels) {
                final items = [
                  for (final level in levels)
                    DropdownMenuItem<String>(
                      value: level.id,
                      child: Text(level.name),
                    ),
                ];
                if (_selectedLevelId != null &&
                    !levels.any((level) => level.id == _selectedLevelId)) {
                  items.add(
                    DropdownMenuItem<String>(
                      value: _selectedLevelId,
                      child: const Text('Текущее значение'),
                    ),
                  );
                }
                return DropdownButtonFormField<String>(
                  key: ValueKey<String>('edit-level-$_selectedLevelId'),
                  initialValue: _selectedLevelId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Уровень подготовки',
                    border: const OutlineInputBorder(),
                    suffixIcon: _selectedLevelId == null
                        ? null
                        : IconButton(
                            tooltip: 'Открыть карточку уровня',
                            icon: const Icon(Icons.search),
                            onPressed: () => _openLevelCard(levels),
                          ),
                  ),
                  items: items,
                  onChanged: (value) =>
                      setState(() => _selectedLevelId = value),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, stack) => Text('Ошибка загрузки уровней: $err'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _clientNoteController,
              minLines: 2,
              maxLines: 4,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'Примечание',
                hintText: 'Внутренняя заметка менеджера',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Поле «Назначенный сотрудник» в карточке клиента.
  Widget _buildStaffField({
    required String label,
    required String roleName,
    required String roleLabel,
    required String? selectedId,
    required List<User> options,
    required ValueChanged<String?> onChanged,
    bool required = false,
  }) {
    User? selected;
    for (final user in options) {
      if (user.id == selectedId) {
        selected = user;
        break;
      }
    }
    final text =
        selected?.fullName ?? (required ? 'Не выбран' : 'Не назначен');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.person_outline),
      title: Text(label),
      subtitle: Text(text),
      trailing: TextButton(
        onPressed: () => _pickStaff(
          title: label,
          roleName: roleName,
          roleLabel: roleLabel,
          currentId: selectedId,
          onChanged: onChanged,
        ),
        child: Text(selectedId == null ? 'Добавить' : 'Изменить'),
      ),
    );
  }

  /// Открывает попап выбора сотрудника и при необходимости создаёт чат.
  Future<void> _pickStaff({
    required String title,
    required String roleName,
    required String roleLabel,
    required String? currentId,
    required ValueChanged<String?> onChanged,
  }) async {
    if (roleName != 'manager' && _managerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Сначала назначьте менеджера клиента')),
      );
      return;
    }
    final result = await showDialog<ClientStaffPickResult>(
      context: context,
      builder: (context) => ClientStaffPickerDialog(
        title: title,
        roleName: roleName,
        roleLabel: roleLabel,
        allowUnassign: roleName != 'manager',
        currentUserId: currentId,
      ),
    );
    if (result == null || !mounted) return;
    final previousId = currentId;
    final createChat = result.createChat && result.user != null;
    setState(() => onChanged(result.user?.id));
    // Назначение и чат сохраняются сразу после выбора в попапе.
    final clientProfileData = <String, dynamic>{
      'manager_id': _managerId,
      'trainer_id': _trainerId,
      'instructor_id': _instructorId,
      if (createChat) 'create_chat_$roleName': true,
    };
    try {
      await ApiService.updateUser(
        UpdateUserRequest(id: widget.user.id, clientProfile: clientProfileData),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            createChat
                ? 'Назначение сохранено, чат с ${result.user!.fullName} создан'
                : 'Назначение сохранено',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => onChanged(previousId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить назначение: $e')),
      );
    }
  }

  void _showActivityCoeffHelp() {
    const helpText = '''Коэффициент физической активности:
1.2 - Сидячий образ жизни (мало или нет физических нагрузок),
1.375 - Легкая активность (1-3 тренировки в неделю),
1.55 - Средняя активность (3-5 тренировок в неделю),
1.725 - Высокая активность (6-7 тренировок в неделю),
1.9 - Экстремальная активность (тяжелые тренировки 2 раза в день)''';
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Коэффициент активности'),
        content: const SelectableText(helpText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmployeeInfoSection() {
    final user = widget.user;
    final isInstructor = user.roles.any((r) => r.name == 'instructor');
    final isManager = user.roles.any((r) => r.name == 'manager');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Данные о работе',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _specializationController,
              decoration: const InputDecoration(
                labelText: 'Специализация',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _workExperienceController,
              decoration: const InputDecoration(
                labelText: 'Опыт работы (лет)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<QualificationLevel>(
              isExpanded: true,
              initialValue: _qualificationLevel,
              decoration: const InputDecoration(
                labelText: 'Уровень квалификации',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final level in QualificationLevel.values)
                  DropdownMenuItem(
                    value: level,
                    child: Text(level.displayName),
                  ),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _qualificationLevel = value);
                }
              },
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Может обслуживать оборудование'),
              value: _canMaintainEquipment,
              onChanged: (value) {
                setState(() {
                  _canMaintainEquipment = value;
                });
              },
            ),
            if (isInstructor || isManager)
              SwitchListTile(
                title: const Text('Дежурный'),
                value: _isDuty,
                onChanged: (value) {
                  setState(() {
                    _isDuty = value;
                  });
                },
              ),
            if (isInstructor) ...[
              SwitchListTile(
                title: const Text('Может заменять тренера'),
                value: _canReplaceTrainer,
                onChanged: (value) {
                  setState(() {
                    _canReplaceTrainer = value;
                  });
                },
              ),
              SwitchListTile(
                title: const Text('Может составлять планы'),
                value: _canCreatePlan,
                onChanged: (value) {
                  setState(() {
                    _canCreatePlan = value;
                  });
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRolesSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Управление ролями',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (_rolesLoading)
              const Center(child: CircularProgressIndicator())
            else if (_allRoles.isNotEmpty) ...[
              for (final role in _allRoles)
                Builder(
                  builder: (context) {
                    final selected = _selectedRoleNames.contains(role.name);
                    final isOnlyRole =
                        selected && _selectedRoleNames.length == 1;
                    return CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(role.title),
                      value: selected,
                      onChanged: isOnlyRole
                          ? null
                          : (value) {
                              setState(() {
                                if (value == true) {
                                  if (!_selectedRoleNames.contains(role.name)) {
                                    _selectedRoleNames.add(role.name);
                                  }
                                  if (role.name == 'client') {
                                    _loadStaffOptions();
                                  }
                                } else {
                                  _selectedRoleNames.remove(role.name);
                                }
                              });
                            },
                    );
                  },
                ),
            ] else ...[
              for (final role in widget.user.roles)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(role.title),
                  value: true,
                  onChanged: null,
                ),
            ],
            if (_rolesError != null) ...[
              const SizedBox(height: 8),
              Text(_rolesError!, style: const TextStyle(color: Colors.red)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRolesTab() {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildRolesSection(),
        if (_selectedRoleNames.contains('client')) ...[
          const SizedBox(height: 12),
          _buildClientRoleReloginHint(),
        ],
      ],
    );
  }

  Widget _buildClientRoleReloginHint() {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              size: 20,
              color: scheme.onPrimaryContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Чтобы сотрудник смог выбрать роль «Клиент», после сохранения ему нужно войти заново. После входа роль можно переключать в меню «Сменить роль».',
                style: TextStyle(color: scheme.onPrimaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
