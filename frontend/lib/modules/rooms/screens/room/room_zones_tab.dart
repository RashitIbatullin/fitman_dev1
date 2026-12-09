import 'package:fitman_app/modules/rooms/utils/room_zone_visuals.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/modules/rooms/room_zone.model.dart';
import 'package:flutter/material.dart';

/// Вкладка «Зоны» в карточке зала: список и управление зонами.
class RoomZonesTab extends StatefulWidget {
  const RoomZonesTab({super.key, required this.roomId});

  final String roomId;

  @override
  State<RoomZonesTab> createState() => _RoomZonesTabState();
}

class _RoomZonesTabState extends State<RoomZonesTab> {
  List<RoomZone> _zones = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final zones = await ApiService.getRoomZones(widget.roomId);
      if (!mounted) return;
      setState(() {
        _zones = zones;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openEditor([RoomZone? zone]) async {
    final result = await showDialog<RoomZone>(
      context: context,
      builder: (context) => _ZoneDialog(roomId: widget.roomId, zone: zone),
    );
    if (result == null) return;
    try {
      if (zone == null) {
        await ApiService.createRoomZone(widget.roomId, result);
      } else {
        await ApiService.updateRoomZone(widget.roomId, zone.id, result);
      }
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось сохранить зону: $error')),
      );
    }
  }

  Future<void> _archive(RoomZone zone) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Архивировать зону?'),
        content: Text(
          'Зона «${zone.name}» исчезнет из выбора. '
          'Будущие занятия в ней архивация заблокирует.',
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
    try {
      await ApiService.archiveRoomZone(widget.roomId, zone.id);
      await _load();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Не удалось архивировать зону: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Не удалось загрузить зоны: $_error', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: const Text('Повторить')),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Зоны делят зал на самостоятельные места. '
                  'Занятие без зоны занимает весь зал.',
                  style: TextStyle(color: Colors.grey.shade700),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => _openEditor(),
                icon: const Icon(Icons.add),
                label: const Text('Зона'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _zones.isEmpty
              ? const Center(
                  child: Text('Зон пока нет — зал используется целиком'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _zones.length,
                  itemBuilder: (context, index) {
                    final zone = _zones[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          zone.zoneType.icon,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(zone.name),
                        subtitle: Text(
                          [
                            zone.zoneType.displayName,
                            if (zone.capacity != null)
                              'до ${zone.capacity} чел.',
                            if (zone.area != null)
                              '${zone.area!.toStringAsFixed(1)} м²',
                            zone.noiseLevel.noiseLabel.toLowerCase(),
                          ].join(' · '),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _openEditor(zone);
                            } else if (value == 'archive') {
                              _archive(zone);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Изменить')),
                            PopupMenuItem(
                              value: 'archive',
                              child: Text('Архивировать'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _ZoneDialog extends StatefulWidget {
  const _ZoneDialog({required this.roomId, this.zone});

  final String roomId;
  final RoomZone? zone;

  @override
  State<_ZoneDialog> createState() => _ZoneDialogState();
}

class _ZoneDialogState extends State<_ZoneDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _capacity;
  late final TextEditingController _area;
  late RoomZoneType _type;
  late int _noise;
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    final zone = widget.zone;
    _name = TextEditingController(text: zone?.name ?? '');
    _capacity = TextEditingController(text: zone?.capacity?.toString() ?? '');
    _area = TextEditingController(text: zone?.area?.toString() ?? '');
    _type = zone?.zoneType ?? RoomZoneType.functional;
    _noise = zone?.noiseLevel ?? 2;
    _isActive = zone?.isActive ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _capacity.dispose();
    _area.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.zone == null ? 'Новая зона' : 'Изменить зону'),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Название *'),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? 'Укажите название'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<RoomZoneType>(
                  initialValue: _type,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Тип зоны'),
                  items: [
                    for (final type in RoomZoneType.values)
                      DropdownMenuItem(
                        value: type,
                        child: Row(
                          children: [
                            Icon(type.icon, size: 20),
                            const SizedBox(width: 8),
                            Text(type.displayName),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => _type = value ?? _type),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _capacity,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Вместимость',
                          suffixText: 'чел.',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) return null;
                          final parsed = int.tryParse(value);
                          if (parsed == null || parsed < 1) {
                            return 'Больше 0';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _area,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Площадь',
                          suffixText: 'м²',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) return null;
                          final parsed = double.tryParse(value);
                          if (parsed == null || parsed <= 0) {
                            return 'Больше 0';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _noise,
                  decoration: const InputDecoration(labelText: 'Уровень шума'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Тихо')),
                    DropdownMenuItem(value: 2, child: Text('Обычно')),
                    DropdownMenuItem(value: 3, child: Text('Громко')),
                  ],
                  onChanged: (value) => setState(() => _noise = value ?? 2),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Активна'),
                  value: _isActive,
                  onChanged: (value) => setState(() => _isActive = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        ElevatedButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(
              context,
              RoomZone(
                id: widget.zone?.id ?? '',
                roomId: widget.roomId,
                name: _name.text.trim(),
                zoneType: _type,
                capacity: int.tryParse(_capacity.text.trim()),
                area: double.tryParse(_area.text.trim()),
                noiseLevel: _noise,
                isActive: _isActive,
              ),
            );
          },
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
