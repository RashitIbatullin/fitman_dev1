import 'dart:typed_data';

import 'package:fitman_app/modules/equipment/screens/maintenance_status_history_screen.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fitman_common/enums/executor_type.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/equipment/providers/maintenance_provider.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../users/providers/auth_provider.dart';

// Helper class to manage existing and new photos
class _PhotoHolder {
  final MaintenancePhoto? existingPhoto;
  final PlatformFile? newFile;
  final Uint8List? newFileBytes;
  final TextEditingController commentController;

  _PhotoHolder({this.existingPhoto, this.newFile, this.newFileBytes})
    : commentController = TextEditingController(
        text: existingPhoto?.comment ?? '',
      ),
      assert(existingPhoto != null || newFile != null);

  bool get isNew => newFile != null;
  String? get url => existingPhoto?.url;
  String get id => existingPhoto?.id ?? newFile!.name;
}

class EquipmentMaintenanceHistoryEditScreen extends ConsumerStatefulWidget {
  final String equipmentItemId;
  final EquipmentMaintenanceHistory? historyRecord;

  const EquipmentMaintenanceHistoryEditScreen({
    super.key,
    required this.equipmentItemId,
    this.historyRecord,
  });

  @override
  ConsumerState<EquipmentMaintenanceHistoryEditScreen> createState() =>
      _EquipmentMaintenanceHistoryEditScreenState();
}

class _EquipmentMaintenanceHistoryEditScreenState
    extends ConsumerState<EquipmentMaintenanceHistoryEditScreen> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _reportedProblemController;
  late TextEditingController _diagnosisNotesController;
  late TextEditingController _workDescriptionController;
  late TextEditingController _notesController;
  late TextEditingController _cancellationReasonController;
  late TextEditingController _executorNameController;
  late TextEditingController _numberController;

  late MaintenanceType _selectedType;
  late MaintenanceStatus _selectedStatus;
  String? _executorId;
  ExecutorType? _executorType;

  final List<_PhotoHolder> _beforePhotos = [];
  final List<_PhotoHolder> _afterPhotos = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final record = widget.historyRecord;
    _reportedProblemController = TextEditingController(
      text: record?.reportedProblem ?? '',
    );
    _diagnosisNotesController = TextEditingController(
      text: record?.diagnosisNotes ?? '',
    );
    _workDescriptionController = TextEditingController(
      text: record?.workDescription ?? '',
    );
    _notesController = TextEditingController(text: record?.notes ?? '');
    _cancellationReasonController = TextEditingController(
      text: record?.cancellationReason ?? '',
    );
    _numberController = TextEditingController(text: record?.number ?? '');

    _selectedType = record?.type ?? MaintenanceType.corrective;
    _selectedStatus = record?.status ?? MaintenanceStatus.reported;

    _executorNameController = TextEditingController(
      text: record?.executorName ?? '',
    );
    _executorId = record?.executorId;
    _executorType = record?.executorType;

    if (record?.photos != null) {
      for (final photo in record!.photos!) {
        final holder = _PhotoHolder(existingPhoto: photo);
        if (photo.timing == PhotoTiming.before) {
          _beforePhotos.add(holder);
        } else if (photo.timing == PhotoTiming.after) {
          _afterPhotos.add(holder);
        }
      }
    }
  }

  @override
  void dispose() {
    _reportedProblemController.dispose();
    _diagnosisNotesController.dispose();
    _workDescriptionController.dispose();
    _notesController.dispose();
    _cancellationReasonController.dispose();
    _executorNameController.dispose();
    _numberController.dispose();
    for (var photo in _beforePhotos) {
      photo.commentController.dispose();
    }
    for (var photo in _afterPhotos) {
      photo.commentController.dispose();
    }
    super.dispose();
  }

  Future<void> _pickFiles(List<_PhotoHolder> photoList) async {
    final result = await FilePicker.pickFiles(type: FileType.image);

    if (result.isEmpty) return;
    final holders = <_PhotoHolder>[];
    for (final file in result) {
      holders.add(
        _PhotoHolder(newFile: file, newFileBytes: await file.readAsBytes()),
      );
    }
    if (!mounted) return;
    setState(() {
      photoList.addAll(holders);
    });
  }

  EquipmentStatus _getEquipmentStatusForMaintenanceStatus(
    MaintenanceStatus maintenanceStatus,
  ) {
    switch (maintenanceStatus) {
      case MaintenanceStatus.reported:
      case MaintenanceStatus.diagnosing:
        return EquipmentStatus.outOfOrder;
      case MaintenanceStatus.inProgress:
        return EquipmentStatus.maintenance;
      case MaintenanceStatus.completed:
      case MaintenanceStatus.cancelled:
        return EquipmentStatus.available;
    }
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final isCreating = widget.historyRecord == null;
      EquipmentMaintenanceHistory recordToSave;

      final authState = ref.read(authProvider);
      final userId = authState.valueOrNull?.user?.id;

      if (userId == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ошибка: не удалось определить пользователя'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
        return;
      }

      if (isCreating) {
        recordToSave = EquipmentMaintenanceHistory(
          id: null,
          equipmentItemId: widget.equipmentItemId,
          reportedProblem: _reportedProblemController.text,
          diagnosisNotes: _diagnosisNotesController.text.isNotEmpty
              ? _diagnosisNotesController.text
              : null,
          workDescription: _workDescriptionController.text.isNotEmpty
              ? _workDescriptionController.text
              : null,
          notes: _notesController.text.isNotEmpty
              ? _notesController.text
              : null,
          type: _selectedType,
          status: _selectedStatus,
          reportedBy: userId,
          executorId: _executorId,
          executorType: _executorType,
          cancellationReason: _cancellationReasonController.text,
        );
        recordToSave = await ApiService.createMaintenanceHistory(recordToSave);

        if (_selectedType == MaintenanceType.corrective) {
          final currentItem = await ref.read(
            equipmentItemByIdProvider(widget.equipmentItemId).future,
          );
          final updatedItem = currentItem.copyWith(
            status: EquipmentStatus.outOfOrder,
          );
          await ref.read(equipmentProvider.notifier).updateItem(updatedItem);
        }
      } else {
        recordToSave = widget.historyRecord!.copyWith(
          reportedProblem: _reportedProblemController.text,
          diagnosisNotes: _diagnosisNotesController.text,
          workDescription: _workDescriptionController.text,
          notes: _notesController.text,
          type: _selectedType,
          status: _selectedStatus,
          executorId: _executorId,
          executorType: _executorType,
          cancellationReason: _cancellationReasonController.text,
        );
        recordToSave = await ApiService.updateMaintenanceHistory(
          recordToSave.id!,
          recordToSave,
        );

        final newEquipmentStatus = _getEquipmentStatusForMaintenanceStatus(
          _selectedStatus,
        );
        final currentItem = await ref.read(
          equipmentItemByIdProvider(widget.equipmentItemId).future,
        );

        if (currentItem.status != newEquipmentStatus) {
          final updatedItem = currentItem.copyWith(status: newEquipmentStatus);
          await ref.read(equipmentProvider.notifier).updateItem(updatedItem);
        }
      }

      // --- Photo Upload Logic ---
      final List<Future> photoUploadFutures = [];

      void uploadPhotoList(List<_PhotoHolder> photos, PhotoTiming timing) {
        for (final photoHolder in photos) {
          if (photoHolder.isNew && photoHolder.newFileBytes != null) {
            photoUploadFutures.add(
              ApiService.uploadMaintenancePhoto(
                maintenanceId: recordToSave.id!,
                photoBytes: photoHolder.newFileBytes!,
                fileName: photoHolder.newFile!.name,
                comment: photoHolder.commentController.text,
                timing: timing.name,
              ),
            );
          }
        }
      }

      uploadPhotoList(_beforePhotos, PhotoTiming.before);
      uploadPhotoList(_afterPhotos, PhotoTiming.after);

      if (photoUploadFutures.isNotEmpty) {
        await Future.wait(photoUploadFutures);
      }
      // --- End of Photo Upload Logic ---

      ref.invalidate(allMaintenanceHistoryProvider);
      ref.invalidate(maintenanceHistoryProvider(widget.equipmentItemId));
      if (recordToSave.id != null) {
        ref.invalidate(singleMaintenanceHistoryByIdProvider(recordToSave.id!));
        ref.invalidate(maintenanceStatusHistoryProvider(recordToSave.id!));
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Запись сохранена'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e, st) {
      print('--- SAVE FAILED ---');
      print('ERROR: $e');
      print('STACK TRACE: $st');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка сохранения: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<MaintenanceStatus> _getAvailableStatuses() {
    final initialStatus =
        widget.historyRecord?.status ?? MaintenanceStatus.reported;

    switch (initialStatus) {
      case MaintenanceStatus.reported:
        return [
          MaintenanceStatus.reported,
          MaintenanceStatus.diagnosing,
          MaintenanceStatus.cancelled,
        ];
      case MaintenanceStatus.diagnosing:
        return [
          MaintenanceStatus.diagnosing,
          MaintenanceStatus.inProgress,
          MaintenanceStatus.cancelled,
        ];
      case MaintenanceStatus.inProgress:
        return [
          MaintenanceStatus.inProgress,
          MaintenanceStatus.completed,
          MaintenanceStatus.cancelled,
        ];
      case MaintenanceStatus.completed:
        return [MaintenanceStatus.completed];
      case MaintenanceStatus.cancelled:
        return [MaintenanceStatus.cancelled];
    }
  }

  Future<void> _onStatusChanged(MaintenanceStatus? newValue) async {
    if (newValue == null || newValue == _selectedStatus) return;

    // Validation before changing status
    if (newValue == MaintenanceStatus.diagnosing && _executorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Нельзя начать диагностику без назначения исполнителя.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (newValue == MaintenanceStatus.inProgress &&
        _diagnosisNotesController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Для перехода "В работу" необходимо заполнить "Заметки по диагностике".',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (newValue == MaintenanceStatus.completed &&
        _workDescriptionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Для завершения заявки необходимо заполнить "Описание выполненных работ".',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    if (newValue == MaintenanceStatus.cancelled) {
      final reason = await _promptForCancellationReason();
      if (reason == null || reason.isEmpty) {
        return; // User cancelled the dialog, so we don't change the status
      }
      setState(() {
        _cancellationReasonController.text = reason;
        _selectedStatus = newValue;
      });
    } else {
      setState(() {
        _selectedStatus = newValue;
      });
    }
  }

  Future<String?> _promptForCancellationReason() async {
    final reasonController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Причина отмены'),
          content: TextField(
            controller: reasonController,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Укажите причину...'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Назад'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop(reasonController.text);
              },
              child: const Text('ОК'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // --- Centralized Locking Logic ---
    // A record is permanently locked if it was loaded in a terminal state.
    final isPermanentlyLocked =
        widget.historyRecord != null &&
        (widget.historyRecord!.status == MaintenanceStatus.completed ||
            widget.historyRecord!.status == MaintenanceStatus.cancelled);

    // Individual field lock states based on the plan
    final isTypeLocked = isPermanentlyLocked || widget.historyRecord != null;
    final isExecutorLocked =
        isPermanentlyLocked ||
        !([
          MaintenanceStatus.reported,
          MaintenanceStatus.diagnosing,
        ].contains(_selectedStatus));
    final isProblemLocked = isPermanentlyLocked || widget.historyRecord != null;
    final isDiagnosisLocked =
        isPermanentlyLocked || _selectedStatus != MaintenanceStatus.diagnosing;
    final isWorkDescriptionLocked =
        isPermanentlyLocked || _selectedStatus != MaintenanceStatus.inProgress;
    final isNotesLocked =
        isPermanentlyLocked ||
        _selectedStatus == MaintenanceStatus.completed ||
        _selectedStatus == MaintenanceStatus.cancelled;
    final canAddPhotos =
        !isPermanentlyLocked &&
        !([
          MaintenanceStatus.completed,
          MaintenanceStatus.cancelled,
        ].contains(_selectedStatus));

    final isSaveButtonDisabled = _isLoading || isPermanentlyLocked;

    // --- End of Logic ---

    final equipmentItemAsync = ref.watch(
      equipmentItemByIdProvider(widget.equipmentItemId),
    );

    return Scaffold(
      appBar: AppBar(
        title: equipmentItemAsync.when(
          data: (equipment) {
            return Text(
              widget.historyRecord == null
                  ? 'Новая заявка на ТО: ${equipment.inventoryNumber}'
                  : 'Редактировать заявку № ${widget.historyRecord!.number}: ${equipment.inventoryNumber}',
              overflow: TextOverflow.ellipsis,
            );
          },
          loading: () => Text(
            widget.historyRecord == null
                ? 'Новая заявка на ТО...'
                : 'Редактировать заявку № ${widget.historyRecord!.number}...',
          ),
          error: (e, s) => Text(
            widget.historyRecord == null
                ? 'Новая заявка на ТО'
                : 'Редактировать заявку № ${widget.historyRecord!.number}',
          ),
        ),
        actions: [
          if (widget.historyRecord != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => MaintenanceStatusHistoryScreen(
                        maintenanceId: widget.historyRecord!.id!,
                      ),
                    ),
                  );
                },
                child: const Text('История статусов'),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: isSaveButtonDisabled ? null : _saveForm,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.historyRecord?.number != null) ...[
                TextFormField(
                  controller: _numberController,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Номер заявки',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              // Dropdown for Maintenance Type
              FormField<MaintenanceType>(
                builder: (FormFieldState<MaintenanceType> state) {
                  return InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Тип ТО',
                      border: OutlineInputBorder(),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<MaintenanceType>(
                        value: _selectedType,
                        isDense: true,
                        onChanged: isTypeLocked
                            ? null
                            : (newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _selectedType = newValue;
                                    state.didChange(newValue);
                                  });
                                }
                              },
                        items: MaintenanceType.values.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(type.title),
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              // Dropdown for Maintenance Status
              FormField<MaintenanceStatus>(
                builder: (FormFieldState<MaintenanceStatus> state) {
                  return InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Статус',
                      border: OutlineInputBorder(),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<MaintenanceStatus>(
                        value: _selectedStatus,
                        isDense: true,
                        onChanged: isPermanentlyLocked
                            ? null
                            : _onStatusChanged,
                        items: _getAvailableStatuses().map((status) {
                          return DropdownMenuItem(
                            value: status,
                            child: Text(status.title),
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _executorNameController,
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Исполнитель',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.person_search),
                    onPressed: isExecutorLocked
                        ? null
                        : _showExecutorSelectionDialog,
                  ),
                ),
                onTap: isExecutorLocked ? null : _showExecutorSelectionDialog,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _reportedProblemController,
                readOnly: isProblemLocked,
                decoration: const InputDecoration(
                  labelText: 'Описание проблемы',
                  hintText: 'Минимум 5 символов',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
                validator: (v) {
                  if (v == null || v.trim().length < 5) {
                    return 'Описание должно быть не менее 5 символов.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _diagnosisNotesController,
                readOnly: isDiagnosisLocked,
                decoration: const InputDecoration(
                  labelText: 'Заметки по диагностике',
                  hintText: 'Обязательно для перехода в статус "В работе"',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _workDescriptionController,
                readOnly: isWorkDescriptionLocked,
                decoration: const InputDecoration(
                  labelText: 'Описание выполненных работ',
                  hintText: 'Обязательно для перехода в статус "Завершено"',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                readOnly: isNotesLocked,
                decoration: const InputDecoration(
                  labelText: 'Примечания',
                  border: OutlineInputBorder(),
                ),
                maxLines: 3,
              ),
              if (_selectedStatus == MaintenanceStatus.cancelled)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: TextFormField(
                    controller: _cancellationReasonController,
                    readOnly: true, // Reason is set via dialog
                    decoration: const InputDecoration(
                      labelText: 'Причина отмены',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                ),
              const SizedBox(height: 24),
              _buildPhotoSection(
                context,
                'Фото "До"',
                _beforePhotos,
                canAddPhotos,
              ),
              const SizedBox(height: 16),
              _buildPhotoSection(
                context,
                'Фото "После"',
                _afterPhotos,
                canAddPhotos,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showExecutorSelectionDialog() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const _ExecutorSelectionDialog(),
    );

    if (result != null) {
      setState(() {
        _executorId = result['id'];
        _executorType = result['type'];
        _executorNameController.text = result['name'];
      });
    }
  }

  Widget _buildPhotoSection(
    BuildContext context,
    String title,
    List<_PhotoHolder> photos,
    bool canAdd,
  ) {
    // ... photo section build logic is unchanged
    final baseUrl = dotenv.env['BASE_URL'] ?? 'http://localhost:8080';

    return Container(
      padding: const EdgeInsets.all(12.0), // Padding inside the border
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey, width: 1.0), // The border itself
        borderRadius: BorderRadius.circular(8.0), // Rounded corners
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          SizedBox(
            height: 220,
            child: photos.isEmpty
                ? const Center(child: Text('Нет фото'))
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: photos.length,
                    itemBuilder: (context, index) {
                      final photoHolder = photos[index];

                      ImageProvider? image;
                      if (photoHolder.isNew) {
                        if (photoHolder.newFileBytes != null) {
                          image = MemoryImage(photoHolder.newFileBytes!);
                        }
                      } else {
                        image = NetworkImage('$baseUrl${photoHolder.url}');
                      }

                      return Padding(
                        padding: const EdgeInsets.only(right: 12.0),
                        child: SizedBox(
                          width: 150,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Stack(
                                children: [
                                  if (image != null)
                                    Image(
                                      image: image,
                                      width: 150,
                                      height: 100,
                                      fit: BoxFit.cover,
                                    )
                                  else
                                    Container(
                                      width: 150,
                                      height: 100,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.surfaceContainerHighest,
                                      child: const Icon(
                                        Icons.image_not_supported,
                                      ),
                                    ),
                                  if (canAdd)
                                    Positioned(
                                      top: 0,
                                      right: 0,
                                      child: InkWell(
                                        onTap: () {
                                          setState(
                                            () => photos.removeAt(index),
                                          );
                                        },
                                        child: const CircleAvatar(
                                          radius: 12,
                                          backgroundColor: Colors.red,
                                          child: Icon(
                                            Icons.close,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: TextFormField(
                                  controller: photoHolder.commentController,
                                  maxLines: null, // Allows multiline
                                  expands: true,
                                  textAlignVertical: TextAlignVertical.top,
                                  decoration: InputDecoration(
                                    labelText: 'Примечание',
                                    hintText: photoHolder.isNew
                                        ? 'Мин. 5 символов'
                                        : '',
                                    border: photoHolder.isNew && canAdd
                                        ? const OutlineInputBorder()
                                        : InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 8.0,
                                      vertical: 8.0,
                                    ),
                                  ),
                                  style: const TextStyle(fontSize: 12),
                                  readOnly: !photoHolder.isNew || !canAdd,
                                  validator: (v) {
                                    if (photoHolder.isNew &&
                                        canAdd &&
                                        (v == null || v.trim().length < 5)) {
                                      return 'Мин. 5 симв.';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          if (canAdd)
            ElevatedButton.icon(
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Добавить фото'),
              onPressed: () => _pickFiles(photos),
            ),
        ],
      ),
    );
  }
}

class _ExecutorSelectionDialog extends ConsumerStatefulWidget {
  const _ExecutorSelectionDialog();

  @override
  ConsumerState<_ExecutorSelectionDialog> createState() =>
      __ExecutorSelectionDialogState();
}

class __ExecutorSelectionDialogState
    extends ConsumerState<_ExecutorSelectionDialog> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final executorsAsync = ref.watch(availableExecutorsProvider);

    return AlertDialog(
      title: const Text('Выбор исполнителя'),
      content: SizedBox(
        width: double.maxFinite,
        height: 400,
        child: executorsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, stack) => Center(child: Text('Ошибка: $err')),
          data: (data) {
            return DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      labelText: 'Поиск...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) =>
                        setState(() => _searchQuery = value.toLowerCase()),
                  ),
                  const TabBar(
                    tabs: [
                      Tab(text: 'Сотрудники'),
                      Tab(text: 'Внешний персонал'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _buildExecutorList(data.users, ExecutorType.user),
                        _buildExecutorList(data.staff, ExecutorType.staff),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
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

  Widget _buildExecutorList(List<Executor> executors, ExecutorType type) {
    final filteredList = executors.where((e) {
      final fullName = ('${e.firstName ?? ''} ${e.lastName ?? ''}')
          .toLowerCase()
          .trim();
      return fullName.contains(_searchQuery);
    }).toList();

    return ListView.builder(
      itemCount: filteredList.length,
      itemBuilder: (context, index) {
        final executor = filteredList[index];
        final displayName =
            ('${executor.lastName ?? ''} ${executor.firstName ?? ''}').trim();
        return ListTile(
          title: Text(displayName.isNotEmpty ? displayName : 'Имя не указано'),
          onTap: () {
            Navigator.of(context).pop({
              'id': executor.id,
              'name': displayName.isNotEmpty ? displayName : 'Имя не указано',
              'type': type,
            });
          },
        );
      },
    );
  }
}
