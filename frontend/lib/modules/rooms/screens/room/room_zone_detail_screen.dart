import 'package:fitman_app/modules/rooms/utils/room_zone_visuals.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'room_zone_edit_dialog.dart';
import '../../../equipment/screens/type/equipment_type_detail_screen.dart';

/// Карточка просмотра зоны зала.
class RoomZoneDetailScreen extends StatefulWidget {
  const RoomZoneDetailScreen({
    super.key,
    required this.roomId,
    required this.zone,
    this.roomName,
  });

  final String roomId;
  final RoomZone zone;
  final String? roomName;

  @override
  State<RoomZoneDetailScreen> createState() => _RoomZoneDetailScreenState();
}

class _RoomZoneDetailScreenState extends State<RoomZoneDetailScreen> {
  late RoomZone _zone;
  bool _busy = false;
  List<RoomZoneInventory> _inventory = const [];
  List<RoomZoneInventoryCheck> _checks = const [];
  List<EquipmentType> _equipmentTypes = const [];
  bool _inventoryLoading = true;

  @override
  void initState() {
    super.initState();
    _zone = widget.zone;
    _loadInventory();
  }

  Future<void> _loadInventory() async {
    setState(() => _inventoryLoading = true);
    try {
      final results = await Future.wait<Object>([
        ApiService.getRoomZoneInventory(widget.roomId, _zone.id),
        ApiService.getAllEquipmentTypes(isArchived: false),
        ApiService.getRoomZoneInventoryChecks(widget.roomId, _zone.id),
      ]);
      if (!mounted) return;
      setState(() {
        _inventory = (results[0] as List).cast<RoomZoneInventory>();
        _equipmentTypes = (results[1] as List).cast<EquipmentType>();
        _checks = (results[2] as List).cast<RoomZoneInventoryCheck>();
        _inventoryLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _inventoryLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить инвентарь: $error')),
      );
    }
  }

  Future<void> _edit() async {
    final updated = await showDialog<RoomZone>(
      context: context,
      builder: (context) =>
          RoomZoneEditDialog(roomId: widget.roomId, zone: _zone),
    );
    if (updated == null) return;
    setState(() => _busy = true);
    try {
      final saved = await ApiService.updateRoomZone(
        widget.roomId,
        _zone.id,
        updated,
      );
      if (!mounted) return;
      setState(() {
        _zone = saved;
        _busy = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить зону: $error')),
      );
    }
  }

  Future<void> _archive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Архивировать зону?'),
        content: Text(
          'Зона «${_zone.name}» исчезнет из выбора. '
          'Если в ней есть будущие занятия, архивация будет отклонена.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Архивировать'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      await ApiService.archiveRoomZone(widget.roomId, _zone.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось архивировать зону: $error')),
      );
    }
  }

  Future<void> _showInventoryDialog({RoomZoneInventory? existing}) async {
    var selectedTypeId =
        existing?.equipmentTypeId ??
        (_equipmentTypes.isEmpty ? null : _equipmentTypes.first.id);
    final quantityController = TextEditingController(
      text: '${existing?.quantity ?? 1}',
    );
    final notesController = TextEditingController(text: existing?.notes ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Добавить инвентарь' : 'Изменить количество',
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedTypeId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Тип оборудования',
                    suffixIcon: selectedTypeId == null
                        ? null
                        : IconButton(
                            tooltip: 'Открыть карточку типа оборудования',
                            icon: const Icon(Icons.search),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => EquipmentTypeDetailScreen(
                                  equipmentTypeId: selectedTypeId!,
                                ),
                              ),
                            ),
                          ),
                  ),
                  items: [
                    for (final type in _equipmentTypes)
                      DropdownMenuItem(
                        value: type.id,
                        child: Text(type.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: existing == null
                      ? (value) => setDialogState(() => selectedTypeId = value)
                      : null,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Количество',
                    suffixText: 'шт.',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(labelText: 'Примечание'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () async {
                final quantity = int.tryParse(quantityController.text.trim());
                if (selectedTypeId == null ||
                    quantity == null ||
                    quantity < 0) {
                  return;
                }
                await ApiService.saveRoomZoneInventory(
                  widget.roomId,
                  _zone.id,
                  equipmentTypeId: selectedTypeId!,
                  quantity: quantity,
                  notes: notesController.text.trim(),
                );
                if (context.mounted) Navigator.pop(context, true);
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
    quantityController.dispose();
    notesController.dispose();
    if (saved == true) await _loadInventory();
  }

  Future<void> _deleteInventory(RoomZoneInventory item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить инвентарь?'),
        content: Text(
          '${item.equipmentTypeName ?? 'Инвентарь'}: '
          '${item.quantity} шт. будет удалено из зоны.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService.deleteRoomZoneInventory(
        widget.roomId,
        _zone.id,
        item.id,
      );
      await _loadInventory();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось удалить инвентарь: $error')),
      );
    }
  }

  Future<void> _runCheckDialog() async {
    final controllers = {
      for (final item in _inventory)
        item.equipmentTypeId: TextEditingController(text: '${item.quantity}'),
    };
    final notesController = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Проверка инвентаря'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Укажите фактическое количество. '
                    'Расхождения сохранятся в истории.',
                  ),
                ),
                const SizedBox(height: 12),
                for (final item in _inventory)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${item.equipmentTypeName ?? 'Инвентарь'} '
                            '(ожидается ${item.quantity})',
                          ),
                        ),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: controllers[item.equipmentTypeId],
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Факт',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Примечание к проверке',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              final items = <RoomZoneInventoryCheckItem>[];
              for (final item in _inventory) {
                final actual = int.tryParse(
                  controllers[item.equipmentTypeId]?.text.trim() ?? '',
                );
                if (actual == null || actual < 0) return;
                items.add(
                  RoomZoneInventoryCheckItem(
                    equipmentTypeId: item.equipmentTypeId,
                    expectedQuantity: item.quantity,
                    actualQuantity: actual,
                  ),
                );
              }
              await ApiService.checkRoomZoneInventory(
                widget.roomId,
                _zone.id,
                items: items,
                notes: notesController.text.trim(),
              );
              if (context.mounted) Navigator.pop(context, true);
            },
            child: const Text('Сохранить проверку'),
          ),
        ],
      ),
    );
    for (final controller in controllers.values) {
      controller.dispose();
    }
    notesController.dispose();
    if (saved == true) await _loadInventory();
  }

  String _discrepancyLabel(RoomZoneInventoryCheck check) {
    final diffs = check.items
        .where((item) => item.expectedQuantity != item.actualQuantity)
        .toList();
    if (diffs.isEmpty) return 'Расхождений нет';
    return diffs
        .map(
          (item) =>
              '${item.equipmentTypeName ?? 'Инвентарь'}: '
              '${item.expectedQuantity} → ${item.actualQuantity} '
              '(${item.actualQuantity > item.expectedQuantity ? 'излишек' : 'недостача'} '
              '${(item.actualQuantity - item.expectedQuantity).abs()})',
        )
        .join('; ');
  }

  @override
  Widget build(BuildContext context) {
    final archived = _zone.archivedAt != null;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(_zone.name),
          actions: [
            if (!archived)
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: 'Изменить',
                onPressed: _busy ? null : _edit,
              ),
            if (!archived)
              IconButton(
                icon: const Icon(Icons.archive_outlined),
                tooltip: 'Архивировать',
                onPressed: _busy ? null : _archive,
              ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Основное'),
              Tab(text: 'Инвентарь'),
            ],
          ),
        ),
        body: _busy
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
                children: [_buildInfoTab(), _buildInventoryTab(archived)],
              ),
      ),
    );
  }

  Widget _buildInfoTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _ZoneHeader(zone: _zone),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                _row('Помещение', widget.roomName ?? 'Помещение'),
                _row('Тип зоны', _zone.zoneType.displayName),
                _row(
                  'Вместимость',
                  _zone.capacity == null
                      ? 'не задана'
                      : '${_zone.capacity} чел.',
                ),
                _row(
                  'Площадь',
                  _zone.area == null
                      ? 'не задана'
                      : '${_zone.area!.toStringAsFixed(1)} м²',
                ),
                _row('Уровень шума', _zone.noiseLevel.noiseLabel),
                if (_zone.createdAt != null)
                  _row('Создана', _formatDate(_zone.createdAt!)),
                if (_zone.updatedAt != null)
                  _row('Изменена', _formatDate(_zone.updatedAt!)),
                if (_zone.archivedAt != null)
                  _row('Архивирована', _formatDate(_zone.archivedAt!)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInventoryTab(bool archived) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Инвентарь',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (!archived && _inventory.isNotEmpty)
              TextButton.icon(
                onPressed: _inventoryLoading ? null : _runCheckDialog,
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Проверить'),
              ),
            if (!archived)
              IconButton(
                tooltip: 'Добавить инвентарь',
                onPressed: _inventoryLoading
                    ? null
                    : () => _showInventoryDialog(),
                icon: const Icon(Icons.add),
              ),
          ],
        ),
        if (_inventoryLoading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_inventory.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Инвентарь не учтён.'),
          )
        else
          for (final item in _inventory)
            Card(
              child: ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(item.equipmentTypeName ?? 'Инвентарь'),
                subtitle: Text(
                  [
                    '${item.quantity} шт.',
                    if (item.notes != null && item.notes!.isNotEmpty)
                      item.notes!,
                  ].join(' · '),
                ),
                trailing: archived
                    ? null
                    : PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') {
                            _showInventoryDialog(existing: item);
                          } else if (value == 'delete') {
                            _deleteInventory(item);
                          }
                        },
                        itemBuilder: (context) => const [
                          PopupMenuItem(value: 'edit', child: Text('Изменить')),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Удалить'),
                          ),
                        ],
                      ),
              ),
            ),
        if (_checks.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Проверки', style: Theme.of(context).textTheme.titleMedium),
          for (final check in _checks)
            Card(
              child: ListTile(
                leading: const Icon(Icons.history),
                title: Text(_discrepancyLabel(check)),
                subtitle: Text(
                  [
                    if (check.checkedAt != null)
                      _formatDate(check.checkedAt!.toLocal()),
                    if (check.checkedByName != null) check.checkedByName!,
                    if (check.notes != null && check.notes!.isNotEmpty)
                      check.notes!,
                  ].join(' · '),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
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
        ],
      ),
    );
  }

  String _formatDate(DateTime value) {
    return DateFormat('dd.MM.yyyy HH:mm').format(value.toLocal());
  }
}

class _ZoneHeader extends StatelessWidget {
  const _ZoneHeader({required this.zone});

  final RoomZone zone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                zone.zoneType.icon,
                size: 32,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(zone.name, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    zone.zoneType.displayName,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            if (zone.archivedAt != null)
              const Chip(
                avatar: Icon(Icons.archive_outlined, size: 16),
                label: Text('Архив'),
              ),
          ],
        ),
      ),
    );
  }
}
