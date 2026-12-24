import 'package:fitman_app/modules/rooms/utils/room_zone_visuals.dart';
import 'package:fitman_common/modules/rooms/room_zone.model.dart';
import 'package:flutter/material.dart';

/// Диалог создания и изменения зоны зала.
class RoomZoneEditDialog extends StatefulWidget {
  const RoomZoneEditDialog({super.key, required this.roomId, this.zone});

  final String roomId;
  final RoomZone? zone;

  @override
  State<RoomZoneEditDialog> createState() => _RoomZoneEditDialogState();
}

class _RoomZoneEditDialogState extends State<RoomZoneEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _capacity;
  late final TextEditingController _area;
  late RoomZoneType _type;
  late int _noise;

  @override
  void initState() {
    super.initState();
    final zone = widget.zone;
    _name = TextEditingController(text: zone?.name ?? '');
    _capacity = TextEditingController(text: zone?.capacity?.toString() ?? '');
    _area = TextEditingController(text: zone?.area?.toString() ?? '');
    _type = zone?.zoneType ?? RoomZoneType.functional;
    _noise = zone?.noiseLevel ?? 2;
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
                  isExpanded: true,
                  initialValue: _noise,
                  decoration: const InputDecoration(labelText: 'Уровень шума'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('Тихо')),
                    DropdownMenuItem(value: 2, child: Text('Обычно')),
                    DropdownMenuItem(value: 3, child: Text('Громко')),
                  ],
                  onChanged: (value) => setState(() => _noise = value ?? 2),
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
              ),
            );
          },
          child: const Text('Сохранить'),
        ),
      ],
    );
  }
}
