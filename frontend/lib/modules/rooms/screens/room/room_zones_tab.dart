import 'package:fitman_app/modules/rooms/utils/room_zone_visuals.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/modules/rooms/room_zone.model.dart';
import 'package:flutter/material.dart';

import 'room_zone_detail_screen.dart';
import 'room_zone_edit_dialog.dart';

/// Вкладка «Зоны» в карточке зала: список и управление зонами.
class RoomZonesTab extends StatefulWidget {
  const RoomZonesTab({super.key, required this.roomId, this.roomName});

  final String roomId;
  final String? roomName;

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

  Future<void> _openDetails(RoomZone zone) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => RoomZoneDetailScreen(
          roomId: widget.roomId,
          roomName: widget.roomName,
          zone: zone,
        ),
      ),
    );
    await _load();
  }

  Future<void> _openEditor([RoomZone? zone]) async {
    final result = await showDialog<RoomZone>(
      context: context,
      builder: (context) => RoomZoneEditDialog(
        roomId: widget.roomId,
        zone: zone,
      ),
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
                        onTap: () => _openDetails(zone),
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

