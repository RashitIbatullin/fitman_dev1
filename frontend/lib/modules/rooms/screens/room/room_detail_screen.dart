import 'package:file_picker/file_picker.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:fitman_app/services/api_service.dart';

import 'package:fitman_app/modules/equipment/screens/item/equipment_item_detail_screen.dart';
import 'package:fitman_app/modules/equipment/screens/item/equipment_item_edit_screen.dart';
import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/rooms/room_type_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitman_app/modules/rooms/providers/room/room_provider.dart';
import 'package:intl/intl.dart'; // Added for DateFormat
import 'package:timezone/timezone.dart' as tz;
import 'package:fitman_common/fitman_common.dart';

import 'package:fitman_app/extensions/equipment_ui_extensions.dart';
import 'room_edit_screen.dart'; // Import the edit screen
import 'room_zones_tab.dart';
import '../building/building_detail_screen.dart';
import '../../widgets/room_inventory_tab.dart';
import 'package:fitman_app/providers/room_schedule_provider.dart';

import '../../../../utils/center_time.dart';
import '../../../schedule/screens/training_slots_screen.dart';

class RoomDetailScreen extends ConsumerWidget {
  const RoomDetailScreen({
    super.key,
    required this.roomId,
    this.initialTabIndex = 0,
  });

  final String roomId;
  final int initialTabIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomAsync = ref.watch(roomByIdProvider(roomId));

    return Scaffold(
      appBar: AppBar(
        title: roomAsync.when(
          data: (room) => Text(room.name),
          loading: () => const Text('Загрузка...'),
          error: (err, stack) => const Text('Ошибка'),
        ),
        actions: [
          roomAsync.when(
            data: (room) => IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () async {
                final result = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => RoomEditScreen(room: room),
                  ),
                );
                if (result == true) {
                  ref.invalidate(roomByIdProvider(roomId));
                  ref.invalidate(roomScheduleProvider(roomId));
                }
              },
              tooltip: 'Редактировать',
            ),
            loading: () => const SizedBox.shrink(),
            error: (err, stack) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: roomAsync.when(
        data: (room) => _buildRoomDetails(context, ref, room),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Ошибка: $err')),
      ),
    );
  }

  Widget _buildRoomDetails(BuildContext context, WidgetRef ref, Room room) {
    return DefaultTabController(
      length: 8, // Number of tabs
      initialIndex: initialTabIndex,
      child: Column(
        children: [
          const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Основное'),
              Tab(text: 'Фото'),
              Tab(text: 'Расписание'),
              Tab(text: 'Загрузка'),
              Tab(text: 'Зоны'),
              Tab(text: 'Инвентарь'),
              Tab(text: 'Оборудование'),
              Tab(text: 'Статистика'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildMainInfoTab(context, room),
                _buildPhotosTab(context, ref, room),
                _buildScheduleTab(context, ref, room),
                _RoomTimelineTab(roomId: room.id),
                RoomZonesTab(roomId: room.id, roomName: room.name),
                RoomInventoryTab(roomId: room.id),
                _buildEquipmentTab(context, ref, room.id),
                const Center(child: Text('Информация о статистике')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getWeekdayName(int day) {
    switch (day) {
      case 1:
        return 'Понедельник';
      case 2:
        return 'Вторник';
      case 3:
        return 'Среда';
      case 4:
        return 'Четверг';
      case 5:
        return 'Пятница';
      case 6:
        return 'Суббота';
      case 7:
        return 'Воскресенье';
      default:
        return '';
    }
  }

  Widget _buildPhotosTab(BuildContext context, WidgetRef ref, Room room) {
    if (room.photoUrls.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Нет фотографий',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _pickAndUploadPhoto(context, ref, room.id),
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Добавить фото'),
            ),
          ],
        ),
      );
    }
    final baseUrl = ApiService.baseUrl;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        children: [
          CarouselSlider.builder(
            itemCount: room.photoUrls.length,
            itemBuilder: (context, index, realIndex) {
              final photoUrl = room.photoUrls[index];
              final fullUrl = photoUrl.startsWith('http')
                  ? photoUrl
                  : '$baseUrl/${photoUrl.startsWith('/') ? photoUrl.substring(1) : photoUrl}';
              return Stack(
                // ADDED STACK FOR OVERLAY ICON
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 5.0),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.all(
                        Radius.circular(8.0),
                      ),
                      child: Image.network(
                        fullUrl,
                        fit: BoxFit.cover,
                        width: 1000,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            const Icon(
                              Icons.error,
                              color: Colors.red,
                              size: 48,
                            ),
                      ),
                    ),
                  ),
                  Positioned(
                    // ADDED DELETE ICON
                    top: 8.0,
                    right: 8.0,
                    child: GestureDetector(
                      onTap: () async {
                        final confirm = await _showDeleteConfirmationDialog(
                          context,
                        );
                        if (confirm == true) {
                          try {
                            await ApiService.removeRoomPhoto(
                              roomId: room.id,
                              photoUrl: photoUrl,
                            );
                            ref.invalidate(
                              roomByIdProvider(room.id),
                            ); // Refresh UI
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Фото успешно удалено'),
                              ),
                            );
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Ошибка удаления фото: $e'),
                              ),
                            );
                          }
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4.0),
                        decoration: BoxDecoration(
                          color: Colors.red.withAlpha((0.7 * 255).round()),
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        child: const Icon(
                          Icons.delete,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
            options: CarouselOptions(
              height: 400.0,
              enlargeCenterPage: true,
              autoPlay: room.photoUrls.length > 1,
              aspectRatio: 16 / 9,
              autoPlayCurve: Curves.fastOutSlowIn,
              enableInfiniteScroll: room.photoUrls.length > 1,
              autoPlayAnimationDuration: const Duration(milliseconds: 800),
              viewportFraction: 0.8,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _pickAndUploadPhoto(context, ref, room.id),
            icon: const Icon(Icons.add_a_photo),
            label: const Text('Добавить фото'),
          ),
        ],
      ),
    );
  }

  // ADDED CONFIRMATION DIALOG METHOD
  Future<bool?> _showDeleteConfirmationDialog(BuildContext context) async {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Удалить фото?'),
          content: const Text('Вы уверены, что хотите удалить это фото?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Удалить'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _pickAndUploadPhoto(
    BuildContext context,
    WidgetRef ref,
    String roomId,
  ) async {
    final result = await FilePicker.pickFiles(type: FileType.image);

    if (result.isNotEmpty) {
      final fileBytes = await result.first.readAsBytes();
      final fileName = result.first.name;

      try {
        await ApiService.uploadRoomPhoto(
          roomId: roomId,
          photoBytes: fileBytes,
          fileName: fileName,
        );
        ref.invalidate(roomByIdProvider(roomId));
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Фото успешно загружено')));
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ошибка загрузки фото: $e')));
      }
    } else {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Выбор фото отменен или файл недоступен.'),
        ),
      );
    }
  }

  Widget _buildScheduleTab(BuildContext context, WidgetRef ref, Room room) {
    // Use room specific schedule
    final roomScheduleAsync = ref.watch(roomScheduleProvider(room.id));
    return roomScheduleAsync.when(
      data: (schedules) {
        return ListView.builder(
          itemCount: schedules.length,
          itemBuilder: (context, index) {
            final schedule = schedules[index];
            return ListTile(
              title: Text(_getWeekdayName(schedule.dayOfWeek)),
              trailing: Text(
                !schedule.isWorkingDay
                    ? 'Выходной'
                    : '${schedule.openTime?.toJson() ?? ''} - ${schedule.closeTime?.toJson() ?? ''}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: !schedule.isWorkingDay ? Colors.red : Colors.green,
                ),
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) =>
          Center(child: Text('Ошибка загрузки расписания: $err')),
    );
  }

  void _showArchiveDialog(
    BuildContext context,
    WidgetRef ref,
    EquipmentItem item,
  ) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Архивировать оборудование'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: reasonController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Причина архивации',
                hintText: 'Укажите причину',
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Причина не может быть пустой.';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Отмена'),
            ),
            TextButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  ref
                      .read(equipmentProvider.notifier)
                      .archiveItem(item.id, reasonController.text.trim());
                  Navigator.of(context).pop();
                  // Invalidate provider to refresh the list
                  ref.invalidate(equipmentInRoomProvider(roomId));
                }
              },
              child: const Text('Архивировать'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildEquipmentTab(
    BuildContext context,
    WidgetRef ref,
    String roomId,
  ) {
    final equipmentAsync = ref.watch(equipmentInRoomProvider(roomId));

    return equipmentAsync.when(
      data: (equipmentList) {
        if (equipmentList.isEmpty) {
          return const Center(
            child: Text(
              'В этом зале нет оборудования.',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(8.0),
          itemCount: equipmentList.length,
          itemBuilder: (context, index) {
            final item = equipmentList[index];
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4.0),
              child: ListTile(
                leading: Icon(item.status.icon, color: item.status.color),
                title: Text(item.model ?? 'Оборудование без модели'),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Инв. №: ${item.inventoryNumber}'),
                    if (item.manufacturer != null)
                      Text('Производитель: ${item.manufacturer}'),
                  ],
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EquipmentItemEditScreen(
                            itemId: item.id,
                            equipmentItem: item,
                          ),
                        ),
                      );
                    } else if (value == 'archive') {
                      _showArchiveDialog(context, ref, item);
                    }
                  },
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<String>>[
                        const PopupMenuItem<String>(
                          value: 'edit',
                          child: ListTile(
                            leading: Icon(Icons.edit_outlined),
                            title: Text('Редактировать'),
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'archive',
                          child: ListTile(
                            leading: Icon(Icons.archive_outlined),
                            title: Text('Архивировать'),
                          ),
                        ),
                      ],
                ),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          EquipmentItemDetailScreen(itemId: item.id),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Ошибка загрузки оборудования: $err',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ),
    );
  }

  Widget _buildMainInfoTab(BuildContext context, Room room) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // TODO: Add Image Carousel
          _buildInfoRow(context, 'Название:', room.name),
          _buildInfoRow(context, 'Тип:', room.type.displayName),
          _buildInfoRow(context, 'Описание:', room.description ?? 'N/A'),
          _buildInfoRow(context, 'Вместимость:', '${room.maxCapacity} чел.'),
          if (room.buildingName?.isNotEmpty == true)
            _buildInfoRow(
              context,
              'Корпус:',
              room.buildingName!,
              onLookup: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      BuildingDetailScreen(buildingId: room.buildingId),
                ),
              ),
            ),
          if (room.floor != null) // Changed from isNotEmpty
            _buildInfoRow(
              context,
              'Этаж:',
              room.floor.toString(),
            ), // Changed to toString()
          if (room.roomNumber?.isNotEmpty == true)
            _buildInfoRow(context, 'Номер комнаты:', room.roomNumber!),
          _buildInfoRow(context, 'Площадь:', '${room.area ?? 'N/A'} м²'),
          _buildInfoRow(
            context,
            'Одновременных занятий:',
            '${room.maxParallelLessons}',
          ),
          _buildInfoRow(
            context,
            'Допустимое заполнение:',
            '${room.maxOccupancyPercent}%',
          ),
          if (room.areaPerPerson != null)
            _buildInfoRow(
              context,
              'Площадь на человека:',
              '${room.areaPerPerson} м²',
            ),
          const SizedBox(height: 16.0),
          _buildInfoRow(
            context,
            'Статус:',
            room.isActive ? 'Активно' : 'Неактивно',
          ),
          _buildInfoRow(
            context,
            'Загрузка центра:',
            room.isLoadTracked ? 'Учитывается' : 'Не учитывается',
          ),

          // Дата, Кто (from archive)
          if (room.archivedAt != null) ...[
            _buildInfoRow(
              context,
              'Архивировано:',
              DateFormat(
                'dd.MM.yyyy HH:mm',
              ).format(room.archivedAt!.toCenter()),
            ),
            if (room.archivedByName?.isNotEmpty == true)
              _buildInfoRow(context, 'Кем архивировано:', room.archivedByName!),
          ],

          // Причина (from deactivation)
          if (!room.isActive && room.deactivateReason?.isNotEmpty == true)
            _buildInfoRow(
              context,
              'Причина деактивации:',
              room.deactivateReason!,
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value, {
    VoidCallback? onLookup,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 220,
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ),
          if (onLookup != null)
            IconButton(
              tooltip: 'Открыть карточку здания',
              icon: const Icon(Icons.search, size: 18),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: onLookup,
            ),
        ],
      ),
    );
  }
}

class _RoomTimelineTab extends StatefulWidget {
  const _RoomTimelineTab({required this.roomId});

  final String roomId;

  @override
  State<_RoomTimelineTab> createState() => _RoomTimelineTabState();
}

class _RoomTimelineTabState extends State<_RoomTimelineTab> {
  late DateTime _date;
  int _days = 7;
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    _date = DateTime(now.year, now.month, now.day);
    _future = _loadTimeline();
  }

  Future<List<Map<String, dynamic>>> _loadTimeline() {
    return Future.wait([
      for (var i = 0; i < _days; i++)
        ApiService.getRoomTimeline(widget.roomId, _date.add(Duration(days: i))),
    ]);
  }

  void _load() {
    setState(() {
      _future = _loadTimeline();
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      locale: const Locale('ru'),
    );
    if (picked == null) return;
    setState(() {
      _date = DateTime(picked.year, picked.month, picked.day);
      _future = _loadTimeline();
    });
  }

  void _shift(int direction) {
    setState(() {
      _date = _date.add(Duration(days: direction * _days));
      _future = _loadTimeline();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Предыдущий период',
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_month, size: 18),
                      label: Text(
                        _days == 1
                            ? DateFormat(
                                'EEEE, d MMMM yyyy',
                                'ru',
                              ).format(_date)
                            : '${DateFormat('d MMM', 'ru').format(_date)} — '
                                  '${DateFormat('d MMM yyyy', 'ru').format(_date.add(Duration(days: _days - 1)))}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Следующий период',
                    onPressed: () => _shift(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              Row(
                children: [
                  const SizedBox(width: 12),
                  DropdownButton<int>(
                    value: _days,
                    underline: const SizedBox.shrink(),
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('День')),
                      DropdownMenuItem(value: 7, child: Text('Неделя')),
                      DropdownMenuItem(value: 30, child: Text('Месяц')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _days = value;
                        _future = _loadTimeline();
                      });
                    },
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (context) =>
                              TrainingSlotsScreen(initialRoomId: widget.roomId),
                        ),
                      );
                    },
                    icon: const Icon(Icons.event_note, size: 18),
                    label: const Text('Слоты занятий'),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Не удалось загрузить загрузку: ${snapshot.error}'),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        onPressed: _load,
                        child: const Text('Повторить'),
                      ),
                    ],
                  ),
                );
              }
              final days = snapshot.data ?? const [];
              if (_days == 1) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  children: [
                    if (days.isNotEmpty) _buildTimeline(context, days.first),
                  ],
                );
              }
              return _buildSummary(context, days);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSummary(BuildContext context, List<Map<String, dynamic>> days) {
    if (days.isEmpty) {
      return const Center(child: Text('Нет данных за период'));
    }
    final zones = (days.first['zones'] as List? ?? const [])
        .whereType<Map>()
        .map((zone) => Map<String, dynamic>.from(zone))
        .toList();
    final weeks = <List<Map<String, dynamic>>>[];
    for (var i = 0; i < days.length; i += 7) {
      weeks.add(days.sublist(i, (i + 7).clamp(0, days.length)));
    }
    final totalLessons = days.fold<int>(
      0,
      (sum, day) => sum + ((day['lessons'] as List? ?? const []).length),
    );
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
      children: [
        Text('Сводка загрузки', style: Theme.of(context).textTheme.titleSmall),
        Text(
          'Занятий за период: $totalLessons. В ячейках — число людей, '
          'цвет — загрузка.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        for (final week in weeks) ...[
          _buildWeekTable(context, week, zones: zones),
          const SizedBox(height: 16),
        ],
      ],
    );
  }

  Widget _buildWeekTable(
    BuildContext context,
    List<Map<String, dynamic>> week, {
    required List<Map<String, dynamic>> zones,
  }) {
    final firstDate = DateTime.parse(week.first['date'].toString());
    final lastDate = DateTime.parse(week.last['date'].toString());
    final capacity = (week.first['max_capacity'] as num?)?.toInt() ?? 0;
    final open = week
        .map((day) => _minutes(day['open_time']?.toString() ?? '08:00'))
        .reduce((a, b) => a < b ? a : b);
    final close = week
        .map((day) => _minutes(day['close_time']?.toString() ?? '22:00'))
        .reduce((a, b) => a > b ? a : b);
    final startHour = open ~/ 60;
    final endHour = (close / 60).ceil().clamp(startHour + 1, 24);
    final color = Theme.of(context).colorScheme.primary;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${DateFormat('d MMM', 'ru').format(firstDate)} — '
              '${DateFormat('d MMM yyyy', 'ru').format(lastDate)}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'Весь зал',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 14,
                horizontalMargin: 8,
                headingRowHeight: 38,
                dataRowMinHeight: 34,
                dataRowMaxHeight: 38,
                columns: [
                  const DataColumn(label: Text('Час')),
                  for (final day in week)
                    DataColumn(
                      label: Text(
                        DateFormat(
                          'EEE d',
                          'ru',
                        ).format(DateTime.parse(day['date'].toString())),
                      ),
                    ),
                ],
                rows: [
                  for (var hour = startHour; hour < endHour; hour++)
                    DataRow(
                      cells: [
                        DataCell(
                          Text(
                            '${hour.toString().padLeft(2, '0')}:00',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        for (final day in week)
                          DataCell(
                            _summaryCell(
                              _hourParticipants(
                                (day['lessons'] as List? ?? const [])
                                    .whereType<Map>()
                                    .map(
                                      (lesson) =>
                                          Map<String, dynamic>.from(lesson),
                                    )
                                    .toList(),
                                hour,
                                day: DateTime.parse(day['date'].toString()),
                              ),
                              capacity,
                              color,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            if (zones.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'По зонам',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              _buildZoneWeekTable(
                context,
                week,
                zones: zones,
                startHour: startHour,
                endHour: endHour,
                capacity: capacity,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildZoneWeekTable(
    BuildContext context,
    List<Map<String, dynamic>> week, {
    required List<Map<String, dynamic>> zones,
    required int startHour,
    required int endHour,
    required int capacity,
  }) {
    final color = Theme.of(context).colorScheme.primary;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        columnSpacing: 14,
        horizontalMargin: 8,
        headingRowHeight: 38,
        dataRowMinHeight: 34,
        dataRowMaxHeight: 38,
        columns: [
          const DataColumn(label: Text('Зона')),
          for (final day in week)
            DataColumn(
              label: Text(
                DateFormat(
                  'EEE d',
                  'ru',
                ).format(DateTime.parse(day['date'].toString())),
              ),
            ),
        ],
        rows: [
          for (final zone in zones)
            DataRow(
              cells: [
                DataCell(
                  Text(
                    zone['name']?.toString() ?? 'Зона',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                for (final day in week)
                  DataCell(
                    _summaryCell(
                      _peakParticipants(
                        (day['lessons'] as List? ?? const [])
                            .whereType<Map>()
                            .map((lesson) => Map<String, dynamic>.from(lesson))
                            .toList(),
                        DateTime.parse(day['date'].toString()),
                        zoneId: zone['id']?.toString(),
                        startHour: startHour,
                        endHour: endHour,
                      ),
                      (zone['capacity'] as num?)?.toInt() ?? capacity,
                      color,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  int _peakParticipants(
    List<Map<String, dynamic>> lessons,
    DateTime day, {
    required String? zoneId,
    required int startHour,
    required int endHour,
  }) {
    var peak = 0;
    for (var hour = startHour; hour < endHour; hour++) {
      final count = _hourParticipants(lessons, hour, zoneId: zoneId, day: day);
      if (count > peak) peak = count;
    }
    return peak;
  }

  Widget _summaryCell(int people, int capacity, Color color) {
    final percent = capacity <= 0
        ? 0.0
        : (people / capacity * 100).clamp(0, 100).toDouble();
    return Tooltip(
      message: capacity <= 0
          ? '$people чел.'
          : '$people чел. · ${percent.round()}%',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: people == 0
              ? Theme.of(context).colorScheme.surfaceContainerHighest
              : color.withAlpha((20 + percent * 0.8).round()),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          people == 0 ? '—' : '$people',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: people == 0 ? Colors.grey : null,
            fontWeight: people == 0 ? null : FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildTimeline(BuildContext context, Map<String, dynamic> data) {
    final open = _minutes(data['open_time']?.toString() ?? '08:00');
    final close = _minutes(data['close_time']?.toString() ?? '22:00');
    final capacity = (data['max_capacity'] as num?)?.toInt() ?? 0;
    final zones = (data['zones'] as List? ?? const [])
        .whereType<Map>()
        .map((zone) => Map<String, dynamic>.from(zone))
        .toList();
    final lessons = (data['lessons'] as List? ?? const [])
        .whereType<Map>()
        .map((lesson) => Map<String, dynamic>.from(lesson))
        .toList();
    final startHour = open ~/ 60;
    final endHour = (close / 60).ceil().clamp(startHour + 1, 24);
    final hours = [for (var hour = startHour; hour < endHour; hour++) hour];
    final working = data['is_working_day'] != false;
    final maxPercent = _maxPercent(lessons, capacity);
    final color = Theme.of(context).colorScheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!working)
          Card(
            color: Colors.orange.shade50,
            child: const ListTile(
              leading: Icon(Icons.event_busy, color: Colors.orange),
              title: Text('В этот день помещение не работает'),
            ),
          ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            Chip(
              avatar: const Icon(Icons.meeting_room, size: 18),
              label: Text(
                'Вместимость: $capacity · '
                'макс. загрузка: ${maxPercent.round()}%',
              ),
            ),
            Chip(
              avatar: const Icon(Icons.event, size: 18),
              label: Text('Занятий: ${lessons.length}'),
            ),
            Chip(
              avatar: const Icon(Icons.schedule, size: 18),
              label: Text(
                '${data['open_time'] ?? '08:00'}–'
                '${data['close_time'] ?? '22:00'}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 18,
              horizontalMargin: 12,
              headingRowHeight: 40,
              dataRowMinHeight: 38,
              dataRowMaxHeight: 42,
              columns: [
                const DataColumn(label: Text('Час')),
                for (final zone in zones)
                  DataColumn(label: Text(zone['name']?.toString() ?? 'Зона')),
                const DataColumn(label: Text('Зал')),
              ],
              rows: [
                for (final hour in hours)
                  DataRow(
                    cells: [
                      DataCell(
                        Text(
                          '${hour.toString().padLeft(2, '0')}:00',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      for (final zone in zones)
                        DataCell(
                          _hourCell(
                            _hourParticipants(
                              lessons,
                              hour,
                              zoneId: zone['id']?.toString(),
                            ),
                            capacity: (zone['capacity'] as num?)?.toInt(),
                            color: color,
                          ),
                        ),
                      DataCell(
                        _hourCell(
                          _hourParticipants(lessons, hour),
                          capacity: capacity,
                          color: color,
                          showPercent: true,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text('Занятия', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        if (lessons.isEmpty)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('Занятий на этот день нет'),
          )
        else
          for (final lesson in lessons)
            Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: ListTile(
                dense: true,
                leading: const Icon(Icons.fitness_center),
                title: Text(
                  '${CenterTime.format(DateTime.parse(lesson['start_at'].toString()), 'HH:mm')}–'
                  '${CenterTime.format(DateTime.parse(lesson['finish_at'].toString()), 'HH:mm')} · '
                  '${lesson['title']}',
                ),
                subtitle: Text(
                  [
                    if (lesson['zone_name'] != null) lesson['zone_name'],
                    if (lesson['trainer_name'] != null)
                      'Тренер: ${lesson['trainer_name']}',
                    if (lesson['group_name'] != null)
                      'Группа: ${lesson['group_name']}',
                    if (lesson['client_name'] != null)
                      'Клиент: ${lesson['client_name']}',
                    'участников: ${lesson['participants'] ?? 0}',
                  ].join(' · '),
                ),
              ),
            ),
      ],
    );
  }

  Widget _hourCell(
    int participants, {
    required int? capacity,
    required Color color,
    bool showPercent = false,
  }) {
    final percent = capacity == null || capacity <= 0
        ? 0.0
        : (participants / capacity * 100).clamp(0, 100).toDouble();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: participants == 0
            ? null
            : color.withAlpha((20 + percent * 0.8).round()),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        participants == 0
            ? '—'
            : showPercent
            ? '$participants · ${percent.round()}%'
            : '$participants',
        style: TextStyle(
          color: participants == 0 ? Colors.grey : null,
          fontWeight: participants == 0 ? null : FontWeight.w600,
        ),
      ),
    );
  }

  int _hourParticipants(
    List<Map<String, dynamic>> lessons,
    int hour, {
    String? zoneId,
    DateTime? day,
  }) {
    final date = day ?? _date;
    final start = tz.TZDateTime(
      CenterTime.location,
      date.year,
      date.month,
      date.day,
      hour,
    );
    final end = start.add(const Duration(hours: 1));
    var total = 0;
    for (final lesson in lessons) {
      if (zoneId != null && lesson['zone_id']?.toString() != zoneId) {
        continue;
      }
      final lessonStart = CenterTime.from(
        DateTime.parse(lesson['start_at'].toString()),
      );
      final lessonEnd = CenterTime.from(
        DateTime.parse(lesson['finish_at'].toString()),
      );
      if (lessonStart.isBefore(end) && lessonEnd.isAfter(start)) {
        total += (lesson['participants'] as num?)?.toInt() ?? 0;
      }
    }
    return total;
  }

  double _maxPercent(List<Map<String, dynamic>> lessons, int capacity) {
    if (capacity <= 0) return 0;
    var max = 0.0;
    for (final lesson in lessons) {
      final count = (lesson['participants'] as num?)?.toInt() ?? 0;
      final percent = (count / capacity * 100).clamp(0, 100).toDouble();
      if (percent > max) max = percent;
    }
    return max;
  }

  int _minutes(String time) {
    final parts = time.split(':');
    return (int.tryParse(parts.first) ?? 0) * 60 +
        (parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0);
  }
}
