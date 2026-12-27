import 'package:fitman_app/modules/users/providers/users_provider.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_category.enum.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_type.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/equipment/utils/schematic_icons.dart'; // New import for centralized icons
import 'equipment_type_detail_screen.dart';
import 'equipment_type_edit_screen.dart';

import '../../../../utils/center_time.dart';

class EquipmentTypesListScreen extends ConsumerStatefulWidget {
  const EquipmentTypesListScreen({super.key});

  @override
  ConsumerState<EquipmentTypesListScreen> createState() =>
      _EquipmentTypesListScreenState();
}

class _EquipmentTypesListScreenState
    extends ConsumerState<EquipmentTypesListScreen> {
  String _selectedCategory = '';
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showArchiveDialog(
    BuildContext context,
    WidgetRef ref,
    EquipmentType equipmentType,
  ) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            void validate() {
              setState(() {
                formKey.currentState?.validate();
              });
            }

            reasonController.addListener(validate);

            return AlertDialog(
              title: Text('Архивировать "${equipmentType.name}"'),
              content: Form(
                key: formKey,
                child: TextFormField(
                  controller: reasonController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Причина архивации',
                    hintText: 'Минимум 5 символов',
                  ),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: (value) {
                    if (value == null || value.trim().length < 5) {
                      return 'Причина должна быть не менее 5 символов.';
                    }
                    return null;
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    reasonController.removeListener(validate);
                    Navigator.of(context).pop();
                  },
                  child: const Text('Отмена'),
                ),
                TextButton(
                  onPressed: formKey.currentState?.validate() ?? false
                      ? () {
                          ref
                              .read(equipmentProvider.notifier)
                              .archiveType(
                                equipmentType.id,
                                reasonController.text.trim(),
                              );
                          reasonController.removeListener(validate);
                          Navigator.of(context).pop();
                        }
                      : null,
                  child: const Text('Архивировать'),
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
    final equipmentTypesAsyncValue = ref.watch(allEquipmentTypesProvider);
    final showArchived = ref.watch(equipmentTypeFilterIncludeArchivedProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Типы оборудования',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          Row(
            children: [
              const Text('Архив'), // Reverted label
              Switch(
                value: showArchived,
                onChanged: (value) {
                  ref
                          .read(
                            equipmentTypeFilterIncludeArchivedProvider.notifier,
                          ) // Use specific filter
                          .state =
                      value;
                },
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  const EquipmentTypeEditScreen(), // For creating new
            ),
          );
          if (result == true) {
            ref.invalidate(allEquipmentTypesProvider);
          }
        },
        child: const Icon(Icons.add),
      ),
      body: equipmentTypesAsyncValue.when(
        data: (equipmentTypes) {
          final query = _searchController.text.trim().toLowerCase();
          final filtered = equipmentTypes.where((type) {
            final matchesCategory = _selectedCategory.isEmpty ||
                type.category.name == _selectedCategory;
            if (!matchesCategory) return false;
            if (query.isEmpty) return true;
            final searchText = [
              type.name,
              type.description ?? '',
              type.category.displayName,
              type.weightRange ?? '',
              type.dimensions ?? '',
            ].join(' ').toLowerCase();
            return searchText.contains(query);
          }).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: TextField(
                  key: const ValueKey('equipment-types-search'),
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: 'Поиск по типам оборудования',
                    hintText: 'Название, описание, категория',
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Очистить поиск',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Категория',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('Все категории'),
                    ),
                    ...EquipmentCategory.values.map(
                      (category) => DropdownMenuItem(
                        value: category.name,
                        child: Text(category.displayName),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(
                    () => _selectedCategory = value ?? '',
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          equipmentTypes.isEmpty
                              ? 'Нет типов оборудования'
                              : 'Типы оборудования не найдены',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 120.0),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final equipmentType = filtered[index];
              final isArchived = equipmentType.archivedAt != null;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  color: isArchived
                      ? Theme.of(context).colorScheme.surfaceContainerHighest
                      : null,
                  child: InkWell(
                    mouseCursor: isArchived
                        ? SystemMouseCursors.basic
                        : SystemMouseCursors.click,
                    onTap: isArchived
                        ? null
                        : () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => EquipmentTypeDetailScreen(
                                  equipmentTypeId: equipmentType.id,
                                ),
                              ),
                            );
                          },
                    child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(
                        context,
                      ).primaryColorLight, // Add a background color for visibility
                      child: Icon(
                        getSchematicIcon(
                          equipmentType.schematicIcon,
                        ), // Use schematic icon, handles null/empty
                        color: Theme.of(
                          context,
                        ).primaryColorDark, // Ensure icon color contrasts with background
                      ),
                    ),
                    title: Text(equipmentType.name),
                    subtitle: isArchived
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Архивировано',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.brown,
                                ),
                              ),
                              _buildInfoRow(
                                context,
                                'Когда:',
                                equipmentType.archivedAt
                                        ?.toCenter()
                                        .toString()
                                        .substring(0, 10) ??
                                    'N/A',
                              ),
                              ArchivedByInfo(userId: equipmentType.archivedBy),
                              _buildInfoRow(
                                context,
                                'Причина:',
                                equipmentType.archivedReason ?? 'N/A',
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Категория: ${equipmentType.category.displayName}',
                              ),
                              if (equipmentType.bookable)
                                Text(
                                  'Может бронироваться',
                                  style: TextStyle(
                                    color: Colors.green.shade700,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              if (equipmentType.weightRange != null &&
                                  equipmentType.weightRange!.isNotEmpty)
                                Text('Вес: ${equipmentType.weightRange}'),
                              if (equipmentType.dimensions != null &&
                                  equipmentType.dimensions!.isNotEmpty)
                                Text('Габариты: ${equipmentType.dimensions}'),
                            ],
                          ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'edit') {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => EquipmentTypeEditScreen(
                                    equipmentTypeId: equipmentType.id,
                                  ),
                                ),
                              );
                              if (result == true) {
                                ref.invalidate(allEquipmentTypesProvider);
                              }
                            } else if (value == 'archive') {
                              _showArchiveDialog(context, ref, equipmentType);
                            } else if (value == 'unarchive') {
                              ref
                                  .read(equipmentProvider.notifier)
                                  .unarchiveType(equipmentType.id);
                            }
                          },
                          itemBuilder: (BuildContext context) =>
                              <PopupMenuEntry<String>>[
                                if (!isArchived) ...[
                                  const PopupMenuItem<String>(
                                    value: 'edit',
                                    child: Text('Редактировать'),
                                  ),
                                  const PopupMenuItem<String>(
                                    value: 'archive',
                                    child: Text('Архивировать'),
                                  ),
                                ] else ...[
                                  const PopupMenuItem<String>(
                                    value: 'unarchive',
                                    child: Text('Деархивировать'),
                                  ),
                                ],
                              ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              );
            },
          ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Ошибка: $error')),
      ),
    );
  }
}

class ArchivedByInfo extends ConsumerWidget {
  const ArchivedByInfo({super.key, this.userId});

  final String? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (userId == null) {
      return _buildInfoRow(context, 'Кто:', 'N/A');
    }
    final userAsync = ref.watch(userByIdProvider(userId!));

    return userAsync.when(
      data: (user) => _buildInfoRow(context, 'Кто:', user.shortName),
      loading: () => _buildInfoRow(context, 'Кто:', 'Загрузка...'),
      error: (err, stack) => _buildInfoRow(context, 'Кто:', 'Ошибка'),
    );
  }
}

Widget _buildInfoRow(BuildContext context, String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2.0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label ',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        Expanded(
          child: Text(value, style: Theme.of(context).textTheme.bodySmall),
        ),
      ],
    ),
  );
}
