import 'package:fitman_app/modules/rooms/room_type_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_app/modules/rooms/providers/room/room_provider.dart';
import 'package:fitman_app/providers/room_schedule_provider.dart';
import 'package:fitman_common/fitman_common.dart'; // Import RoomType enum
import 'room_detail_screen.dart';
import 'room_create_screen.dart';
import 'room_edit_screen.dart';
import 'package:fitman_app/widgets/filter_popup_menu.dart';
import 'package:fitman_app/services/api_service.dart';

class RoomsListViewScreen extends ConsumerStatefulWidget {
  const RoomsListViewScreen({super.key});

  @override
  ConsumerState<RoomsListViewScreen> createState() => _RoomsListViewScreenState();
}

class _RoomsListViewScreenState extends ConsumerState<RoomsListViewScreen> {
  final TextEditingController _searchQueryController = TextEditingController();
  final TextEditingController _archiveReasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _searchQueryController.addListener(() {
      setState(() {}); // Rebuild to apply search filter
    });
  }

  @override
  void dispose() {
    _searchQueryController.dispose();
    _archiveReasonController.dispose();
    super.dispose();
  }

  // Helper method to filter rooms on the client side based on search query
  List<Room> _filterRooms(List<Room> allRooms) {
    if (_searchQueryController.text.isEmpty) {
      return allRooms;
    }
    return allRooms.where((room) {
      return room.name.toLowerCase().contains(_searchQueryController.text.toLowerCase()) ||
             (room.roomNumber?.toLowerCase().contains(_searchQueryController.text.toLowerCase()) ?? false);
    }).toList();
  }

  Future<void> _performArchive(Room room, String reason) async {
    try {
      await ApiService.updateRoom(
          room.id,
          room.copyWith(
              isActive: false,
              archivedAt: DateTime.now(),
              archivedReason: reason,
              deactivateReason: reason,
              deactivateAt: DateTime.now()));
      ref.invalidate(allRoomsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Помещение архивировано')),
        );
      }
    } catch (e) {
      if (mounted) {
        final errorMessage = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.amber,
          ),
        );
      }
    }
  }

  void _showArchiveRoomDialog(Room room) async {
    _archiveReasonController.clear();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Подтвердите архивацию'),
        content: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Вы уверены, что хотите архивировать помещение "${room.name}"?'),
              TextFormField(
                controller: _archiveReasonController,
                decoration: const InputDecoration(
                  hintText: 'Причина архивации (не менее 5 символов)*',
                ),
                validator: (value) {
                  if (value == null || value.trim().length < 5) {
                    return 'Причина должна содержать не менее 5 символов.';
                  }
                  return null;
                },
                autovalidateMode: AutovalidateMode.onUserInteraction,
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
      await _performArchive(room, _archiveReasonController.text.trim());
    }
  }

  Future<void> _unarchiveRoom(Room room) async {
    try {
      await ApiService.updateRoom(
          room.id,
          room.copyWith(
              isActive: true,
              archivedAt: null,
              archivedReason: null,
              deactivateReason: null,
              deactivateAt: null));
      ref.invalidate(allRoomsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Помещение восстановлено из архива')),
        );
      }
    } catch (e) {
      if (mounted) {
        final errorMessage = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.amber,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roomsAsync = ref.watch(allRoomsProvider);
    final roomTypeFilter = ref.watch(roomTypeFilterProvider);


    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: const Text('Помещения'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight + 56.0), // Extra height for search and filters
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
                  controller: _searchQueryController,
                  decoration: InputDecoration(
                    labelText: 'Поиск по названию или номеру',
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => _searchQueryController.clear(),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                child: Row(
                  children: [
                    Flexible(
                      child: FilterPopupMenuButton<RoomType?>(
                        tooltip: 'Тип помещения',
                        allOptionText: 'Тип: Все',
                        initialValue: roomTypeFilter,
                        avatar: const Icon(Icons.category_outlined),
                        onSelected: (RoomType? value) {
                          ref.read(roomTypeFilterProvider.notifier).state = value;
                        },
                        options: RoomType.values.map((type) => FilterOption(label: type.displayName, value: type, avatar: Icon(type.icon))).toList(),
                        showAllOption: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FilterPopupMenuButton<bool?>(
                        tooltip: 'Статус',
                        allOptionText: 'Статус: Все',
                        initialValue: ref.watch(roomIsActiveFilterProvider),
                        avatar: const Icon(Icons.power_settings_new_outlined),
                        onSelected: (value) {
                          ref.read(roomIsActiveFilterProvider.notifier).state = value;
                        },
                        options: const [
                          FilterOption(label: 'Активные', value: true),
                          FilterOption(label: 'Неактивные', value: false),
                        ],
                        showAllOption: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('Архив'),
                    Switch(
                      value: ref.watch(roomIsArchivedFilterProvider),
                      onChanged: (value) {
                        ref.read(roomIsArchivedFilterProvider.notifier).state = value;
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: roomsAsync.when(
        data: (allRooms) {
          final filteredRooms = _filterRooms(allRooms); // Apply local search filter

          if (filteredRooms.isEmpty) {
            return const Center(child: Text('Помещения не найдены.'));
          }

          return Padding(
            padding: const EdgeInsets.only(bottom: 80.0),
            child: ListView.builder(
              itemCount: filteredRooms.length,
              itemBuilder: (context, index) {
                final room = filteredRooms[index];

              return Card(
                color: room.archivedAt != null ? Colors.grey[200] : null,
                margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                child: ListTile(
                  leading: Icon(room.type.icon, size: 40),
                  title: Text(room.name),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Тип: ${room.type.displayName}'),
                      Row(
                        children: [
                          Text('Статус: '),
                          Chip(
                            label: Text(
                              room.isActive ? 'Активно' : 'Неактивно',
                              style: TextStyle(
                                color: room.isActive ? Colors.green.shade900 : Colors.orange.shade900,
                              ),
                            ),
                            backgroundColor: room.isActive ? Colors.green.shade100 : Colors.orange.shade100,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          if (room.archivedAt != null)
                            const Padding(
                              padding: EdgeInsets.only(left: 8.0),
                              child: Chip(
                                label: Text('В архиве'),
                                backgroundColor: Colors.blueGrey,
                              ),
                            ),
                        ],
                      ),
                      if (!room.isActive && room.deactivateReason != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            'Причина: ${room.deactivateReason}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.red[700]),
                          ),
                        ),
                    ],
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RoomDetailScreen(roomId: room.id),
                      ),
                    );
                  },
                   trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RoomEditScreen(room: room),
                          ),
                        );
                        ref.invalidate(allRoomsProvider);
                        ref.invalidate(roomByIdProvider(room.id));
                        ref.invalidate(roomScheduleProvider(room.id));
                      } else if (value == 'archive') {
                        _showArchiveRoomDialog(room);
                      } else if (value == 'unarchive') {
                        _unarchiveRoom(room);
                      }
                    },
                    itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                      if (room.archivedAt == null) ...[
                        const PopupMenuItem<String>(
                          value: 'edit',
                          child: Text('Изменить'),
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
                    icon: const Icon(Icons.more_vert),
                  ),
                ),
              );
            },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Ошибка: $err')),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_room_fab',
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const RoomCreateScreen()),
          );
          ref.invalidate(allRoomsProvider);
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
