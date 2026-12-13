import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:fitman_app/widgets/filter_popup_menu.dart';

import 'package:fitman_app/modules/rooms/room_type_extensions.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_app/modules/rooms/providers/room/room_provider.dart';
import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/rooms/screens/building/buildings_list_screen.dart';
import 'package:fitman_app/modules/schedule/screens/room_closures_screen.dart';
import 'package:fitman_common/fitman_common.dart';

import '../room/rooms_list_screen.dart';
import '../room/room_detail_screen.dart';

class RoomsDashboardScreen extends ConsumerWidget {
  const RoomsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roomsAsync = ref.watch(allRoomsProvider);
    final equipmentItemsAsync = ref.watch(allEquipmentItemsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Помещения'),
        actions: [
          IconButton(
            tooltip: 'Загрузка центра',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (context) => const CenterLoadScreen(),
                ),
              );
            },
            icon: const Icon(Icons.insights),
          ),
          TextButton.icon(
            icon: const Icon(Icons.business, color: Colors.black),
            label: const Text('Здания', style: TextStyle(color: Colors.black)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const BuildingsListScreen(),
                ),
              );
            },
          ),
          TextButton.icon(
            icon: const Icon(Icons.event_busy, size: 18, color: Colors.black),
            label: const Text(
              'Закрытия помещений',
              style: TextStyle(color: Colors.black, fontSize: 12),
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RoomClosuresScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildKpiSection(context, roomsAsync, equipmentItemsAsync),
          const SizedBox(height: 24.0),
          _buildRoomMap(context, ref, roomsAsync),
          const SizedBox(height: 24.0),
          _buildQuickActions(context),
        ],
      ),
    );
  }

  Widget _buildKpiSection(
    BuildContext context,
    AsyncValue<List<Room>> roomsAsync,
    AsyncValue<List<EquipmentItem>> equipmentItemsAsync,
  ) {
    final totalRooms = roomsAsync.valueOrNull?.length ?? 0;
    final activeRooms =
        roomsAsync.valueOrNull?.where((room) => room.isActive).length ?? 0;
    final inactiveRooms =
        roomsAsync.valueOrNull?.where((room) => !room.isActive).length ?? 0;

    final totalEquipmentItems = equipmentItemsAsync.valueOrNull?.length ?? 0;
    final availableEquipment =
        equipmentItemsAsync.valueOrNull
            ?.where((item) => item.status == EquipmentStatus.available)
            .length ??
        0;
    final equipmentNeedsMaintenance =
        equipmentItemsAsync.valueOrNull
            ?.where((item) => item.status == EquipmentStatus.maintenance)
            .length ??
        0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ключевые показатели',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12.0),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildKpiChip(
                context,
                'Всего помещений',
                totalRooms.toString(),
                roomsAsync,
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                context,
                'Всего оборудования',
                totalEquipmentItems.toString(),
                equipmentItemsAsync,
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                context,
                'Залы в работе',
                activeRooms.toString(),
                roomsAsync,
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                context,
                'Оборудование доступно',
                availableEquipment.toString(),
                equipmentItemsAsync,
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                context,
                'Неактивные',
                inactiveRooms.toString(),
                roomsAsync,
              ),
              const SizedBox(width: 8),
              _buildKpiChip(
                context,
                'Требует ТО',
                equipmentNeedsMaintenance.toString(),
                equipmentItemsAsync,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKpiChip(
    BuildContext context,
    String title,
    String value,
    AsyncValue<dynamic> asyncValue,
  ) {
    return Chip(
      padding: const EdgeInsets.all(8.0),
      label: Text(title),
      avatar: asyncValue.when(
        data: (_) => CircleAvatar(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        loading: () => const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2.0),
        ),
        error: (e, s) => const CircleAvatar(child: Icon(Icons.error, size: 18)),
      ),
    );
  }

  Widget _buildRoomMap(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Room>> roomsAsync,
  ) {
    return Card(
      elevation: 2.0,
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 10,
              children: [
                Text(
                  'Карта залов',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilterPopupMenuButton<bool?>(
                      tooltip: 'Статус',
                      allOptionText: 'Статус: Все',
                      initialValue: ref.watch(roomIsActiveFilterProvider),
                      avatar: const Icon(Icons.power_settings_new_outlined),
                      onSelected: (value) {
                        ref.read(roomIsActiveFilterProvider.notifier).state =
                            value;
                      },
                      options: const [
                        FilterOption(label: 'Активные', value: true),
                        FilterOption(label: 'Неактивные', value: false),
                      ],
                      showAllOption: true,
                    ),
                    const SizedBox(width: 8),
                    Row(
                      children: [
                        const Text('Архив'),
                        Switch(
                          value: ref.watch(roomIsArchivedFilterProvider),
                          onChanged: (value) {
                            ref
                                    .read(roomIsArchivedFilterProvider.notifier)
                                    .state =
                                value;
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12.0),
            roomsAsync.when(
              data: (rooms) {
                if (rooms.isEmpty) {
                  return const SizedBox(
                    height: 100,
                    child: Center(child: Text('Нет доступных залов.')),
                  );
                }
                return Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  children: rooms.map((room) {
                    return SizedBox(
                      width: 120,
                      height: 120,
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  RoomDetailScreen(roomId: room.id),
                            ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: _getRoomColor(room),
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(room.type.icon, size: 40.0),
                              const SizedBox(height: 4.0),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4.0,
                                ),
                                child: Text(
                                  room.name,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
              loading: () => const SizedBox(
                height: 100,
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, stack) => SizedBox(
                height: 100,
                child: Center(child: Text('Ошибка: ${err.toString()}')),
              ),
            ),
            const SizedBox(height: 16.0),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RoomsListViewScreen(),
                    ),
                  );
                },
                child: const Text('Все помещения'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getRoomColor(Room room) {
    if (room.archivedAt != null) return Colors.grey.shade300;
    if (!room.isActive) return Colors.orange.shade100;
    return Colors.green.shade100;
  }

  Widget _buildQuickActions(BuildContext context) {
    return Card(
      elevation: 2.0,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Быстрые действия',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.book),
                  label: const Text('Забронировать'),
                  onPressed: () {
                    /* TODO */
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.calendar_month),
                  label: const Text('Расписание'),
                  onPressed: () {
                    /* TODO */
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.insights),
                  label: const Text('Загрузка центра'),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (context) => const CenterLoadScreen(),
                      ),
                    );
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

class CenterLoadScreen extends StatefulWidget {
  const CenterLoadScreen({super.key});

  @override
  State<CenterLoadScreen> createState() => CenterLoadScreenState();
}

class CenterLoadScreenState extends State<CenterLoadScreen> {
  late DateTime _from;
  int _days = 7;
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    final now = CenterTime.now();
    _from = DateTime(now.year, now.month, now.day);
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() {
    return ApiService.getCenterTimeline(_from, _days);
  }

  void _reload() {
    setState(() => _future = _load());
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _from,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
      locale: const Locale('ru'),
    );
    if (picked == null) return;
    _from = DateTime(picked.year, picked.month, picked.day);
    _reload();
  }

  void _shift(int direction) {
    _from = _from.add(Duration(days: direction * _days));
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Загрузка центра')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
            child: Row(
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
                      _days == 7
                          ? '${DateFormat('d MMM', 'ru').format(_from)} — '
                                '${DateFormat('d MMM yyyy', 'ru').format(_from.add(const Duration(days: 6)))}'
                          : '${DateFormat('d MMM yyyy', 'ru').format(_from)} + $_days дн.',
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
          ),
          Row(
            children: [
              const SizedBox(width: 12),
              DropdownButton<int>(
                value: _days,
                underline: const SizedBox.shrink(),
                items: const [
                  DropdownMenuItem(value: 7, child: Text('Неделя')),
                  DropdownMenuItem(value: 14, child: Text('2 недели')),
                  DropdownMenuItem(value: 30, child: Text('Месяц')),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _days = value;
                    _future = _load();
                  });
                },
              ),
              const Spacer(),
            ],
          ),
          Expanded(
            child: FutureBuilder<Map<String, dynamic>>(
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
                        Text(
                          'Не удалось загрузить загрузку: ${snapshot.error}',
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _reload,
                          child: const Text('Повторить'),
                        ),
                      ],
                    ),
                  );
                }
                return _buildTable(context, snapshot.data ?? const {});
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTable(BuildContext context, Map<String, dynamic> data) {
    final rooms = (data['rooms'] as List? ?? const [])
        .whereType<Map>()
        .map((room) => Map<String, dynamic>.from(room))
        .toList();
    final lessons = (data['lessons'] as List? ?? const [])
        .whereType<Map>()
        .map((lesson) => Map<String, dynamic>.from(lesson))
        .toList();
    final days = [
      for (var i = 0; i < _days; i++)
        DateTime(_from.year, _from.month, _from.day + i),
    ];
    final totalCapacity = rooms.fold<int>(
      0,
      (sum, room) => sum + ((room['capacity'] as num?)?.toInt() ?? 0),
    );
    final color = Theme.of(context).colorScheme.primary;
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
      children: [
        Text(
          'Пиковая загрузка залов, % от вместимости. '
          'Ресепшен, офис и раздевалка не учитываются. '
          'Нажмите на зал, чтобы открыть его загрузку.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 6),
        Card(
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              showCheckboxColumn: false,
              columnSpacing: 14,
              horizontalMargin: 8,
              headingRowHeight: 38,
              dataRowMinHeight: 34,
              dataRowMaxHeight: 38,
              columns: [
                const DataColumn(label: Text('Зал')),
                for (final day in days)
                  DataColumn(
                    label: Text(DateFormat('EEE d', 'ru').format(day)),
                  ),
              ],
              rows: [
                for (final room in rooms)
                  DataRow(
                    onSelectChanged: (_) => _openRoom(room),
                    cells: [
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              room['name']?.toString() ?? 'Зал',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right, size: 16),
                          ],
                        ),
                      ),
                      for (final day in days)
                        DataCell(
                          _loadCell(
                            _peakForRoom(lessons, day, room['id']?.toString()),
                            (room['capacity'] as num?)?.toInt() ?? 0,
                            color,
                          ),
                        ),
                    ],
                  ),
                DataRow(
                  cells: [
                    const DataCell(
                      Text(
                        'Центр (всего)',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    for (final day in days)
                      DataCell(
                        _loadCell(
                          rooms.fold<int>(
                            0,
                            (sum, room) =>
                                sum +
                                _peakForRoom(
                                  lessons,
                                  day,
                                  room['id']?.toString(),
                                ),
                          ),
                          totalCapacity,
                          color,
                          bold: true,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _openRoom(Map<String, dynamic> room) {
    final roomId = room['id']?.toString();
    if (roomId == null) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) =>
            RoomDetailScreen(roomId: roomId, initialTabIndex: 3),
      ),
    );
  }

  Widget _loadCell(int people, int capacity, Color color, {bool bold = false}) {
    final percent = capacity <= 0
        ? 0.0
        : (people / capacity * 100).clamp(0, 100).toDouble();
    return Tooltip(
      message: '$people чел. из $capacity · ${percent.round()}%',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: percent == 0
                ? Theme.of(context).colorScheme.surfaceContainerHighest
              : color.withAlpha((20 + percent * 0.8).round()),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          percent == 0 ? '—' : '${percent.round()}%',
          style: TextStyle(
            fontWeight: bold || percent > 0 ? FontWeight.w600 : null,
            color: percent == 0 ? Colors.grey : null,
          ),
        ),
      ),
    );
  }

  int _peakForRoom(
    List<Map<String, dynamic>> lessons,
    DateTime day,
    String? roomId,
  ) {
    var peak = 0;
    for (var hour = 7; hour < 23; hour++) {
      final start = tz.TZDateTime(
        CenterTime.location,
        day.year,
        day.month,
        day.day,
        hour,
      );
      final end = start.add(const Duration(hours: 1));
      var count = 0;
      for (final lesson in lessons) {
        if (lesson['room_id']?.toString() != roomId) continue;
        final lessonStart = CenterTime.from(
          DateTime.parse(lesson['start_at'].toString()),
        );
        final lessonEnd = CenterTime.from(
          DateTime.parse(lesson['finish_at'].toString()),
        );
        if (lessonStart.isBefore(end) && lessonEnd.isAfter(start)) {
          count += (lesson['participants'] as num?)?.toInt() ?? 0;
        }
      }
      if (count > peak) peak = count;
    }
    return peak;
  }
}
