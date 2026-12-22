import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../services/api_service.dart';
import '../../equipment/screens/type/equipment_type_detail_screen.dart';

/// Инвентарь зала целиком — для помещений без зон.
class RoomInventoryTab extends StatefulWidget {
  const RoomInventoryTab({super.key, required this.roomId});

  final String roomId;

  @override
  State<RoomInventoryTab> createState() => _RoomInventoryTabState();
}

class _RoomInventoryTabState extends State<RoomInventoryTab> {
  List<RoomZoneInventory> _inventory = const [];
  List<RoomZoneInventoryCheck> _checks = const [];
  List<EquipmentType> _types = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait<Object>([
        ApiService.getRoomInventory(widget.roomId),
        ApiService.getRoomInventoryChecks(widget.roomId),
        ApiService.getAllEquipmentTypes(isArchived: false),
      ]);
      if (!mounted) return;
      setState(() {
        _inventory = (results[0] as List).cast<RoomZoneInventory>();
        _checks = (results[1] as List).cast<RoomZoneInventoryCheck>();
        _types = (results[2] as List).cast<EquipmentType>();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось загрузить инвентарь: $error')),
      );
    }
  }

  Future<void> _edit({RoomZoneInventory? existing}) async {
    var typeId =
        existing?.equipmentTypeId ?? (_types.isEmpty ? null : _types.first.id);
    final quantity = TextEditingController(text: '${existing?.quantity ?? 1}');
    final notes = TextEditingController(text: existing?.notes ?? '');
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(existing == null ? 'Добавить инвентарь' : 'Изменить'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: typeId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Тип оборудования',
                  suffixIcon: typeId == null
                      ? null
                      : IconButton(
                          tooltip: 'Открыть карточку типа оборудования',
                          icon: const Icon(Icons.search),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => EquipmentTypeDetailScreen(
                                equipmentTypeId: typeId!,
                              ),
                            ),
                          ),
                        ),
                ),
                items: [
                  for (final type in _types)
                    DropdownMenuItem(value: type.id, child: Text(type.name)),
                ],
                onChanged: existing == null
                    ? (value) => setDialog(() => typeId = value)
                    : null,
              ),
              TextField(
                controller: quantity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Количество',
                  suffixText: 'шт.',
                ),
              ),
              TextField(
                controller: notes,
                decoration: const InputDecoration(labelText: 'Примечание'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            ElevatedButton(
              onPressed: () async {
                final value = int.tryParse(quantity.text.trim());
                if (typeId == null || value == null || value < 0) return;
                await ApiService.saveRoomInventory(
                  widget.roomId,
                  equipmentTypeId: typeId!,
                  quantity: value,
                  notes: notes.text.trim(),
                );
                if (context.mounted) Navigator.pop(context, true);
              },
              child: const Text('Сохранить'),
            ),
          ],
        ),
      ),
    );
    quantity.dispose();
    notes.dispose();
    if (saved == true) await _load();
  }

  Future<void> _check() async {
    final controllers = {
      for (final item in _inventory)
        item.equipmentTypeId: TextEditingController(text: '${item.quantity}'),
    };
    final notes = TextEditingController();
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
                for (final item in _inventory)
                  Row(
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
                TextField(
                  controller: notes,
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
              await ApiService.checkRoomInventory(
                widget.roomId,
                items: items,
                notes: notes.text.trim(),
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
    notes.dispose();
    if (saved == true) await _load();
  }

  Future<void> _delete(RoomZoneInventory item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить инвентарь?'),
        content: Text(
          '${item.equipmentTypeName ?? 'Инвентарь'}: ${item.quantity} шт.',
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
    await ApiService.deleteRoomInventory(widget.roomId, item.id);
    await _load();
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
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            const Expanded(child: Text('Инвентарь зала')),
            if (_inventory.isNotEmpty)
              TextButton.icon(
                onPressed: _check,
                icon: const Icon(Icons.fact_check_outlined),
                label: const Text('Проверить'),
              ),
            IconButton(
              tooltip: 'Добавить инвентарь',
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        if (_inventory.isEmpty)
          const Text('Инвентарь не учтён.')
        else
          for (final item in _inventory)
            Card(
              child: ListTile(
                leading: const Icon(Icons.inventory_2_outlined),
                title: Text(item.equipmentTypeName ?? 'Инвентарь'),
                subtitle: Text('${item.quantity} шт.'),
                trailing: PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      _edit(existing: item);
                    } else if (value == 'delete') {
                      _delete(item);
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Изменить')),
                    PopupMenuItem(value: 'delete', child: Text('Удалить')),
                  ],
                ),
              ),
            ),
        if (_checks.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Проверки'),
          for (final check in _checks)
            Card(
              child: ListTile(
                leading: const Icon(Icons.history),
                title: Text(_discrepancyLabel(check)),
                subtitle: Text(
                  [
                    if (check.checkedAt != null)
                      DateFormat(
                        'dd.MM.yyyy HH:mm',
                      ).format(check.checkedAt!.toLocal()),
                    if (check.checkedByName != null) check.checkedByName!,
                  ].join(' · '),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
