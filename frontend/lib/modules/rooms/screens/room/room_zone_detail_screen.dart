import 'package:fitman_app/modules/rooms/utils/room_zone_visuals.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/modules/rooms/room_zone.model.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'room_zone_edit_dialog.dart';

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

  @override
  void initState() {
    super.initState();
    _zone = widget.zone;
  }

  Future<void> _edit() async {
    final updated = await showDialog<RoomZone>(
      context: context,
      builder: (context) => RoomZoneEditDialog(
        roomId: widget.roomId,
        zone: _zone,
      ),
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

  @override
  Widget build(BuildContext context) {
    final archived = _zone.archivedAt != null;
    return Scaffold(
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
      ),
      body: _busy
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _ZoneHeader(zone: _zone),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        _row(
                          'Помещение',
                          widget.roomName ?? 'Помещение',
                        ),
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
            ),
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
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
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
