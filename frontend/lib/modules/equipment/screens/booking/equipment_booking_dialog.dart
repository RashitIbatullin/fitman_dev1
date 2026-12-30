import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/modules/equipment/booking/booking_status.enum.dart';
import 'package:fitman_common/modules/equipment/booking/equipment_booking.model.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_item.model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;

/// Открывает форму брони оборудования и обновляет список после сохранения.
Future<bool> showEquipmentBookingDialog(
  BuildContext context,
  WidgetRef ref, {
  required EquipmentItem item,
  EquipmentBooking? booking,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _EquipmentBookingDialog(item: item, booking: booking),
  );
  if (saved == true) {
    ref.invalidate(equipmentBookingsProvider(item.id));
    ref.invalidate(equipmentBookingsProvider(null));
  }
  return saved == true;
}

class _EquipmentBookingDialog extends ConsumerStatefulWidget {
  const _EquipmentBookingDialog({required this.item, this.booking});

  final EquipmentItem item;
  final EquipmentBooking? booking;

  @override
  ConsumerState<_EquipmentBookingDialog> createState() =>
      _EquipmentBookingDialogState();
}

class _EquipmentBookingDialogState
    extends ConsumerState<_EquipmentBookingDialog> {
  static const _purposes = [
    'Групповое занятие',
    'Индивидуальная тренировка',
    'Техническое обслуживание',
    'Мероприятие',
    'Прочее',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _notesController;
  late DateTime _startTime;
  late DateTime _endTime;
  late String _purpose;
  EquipmentBookingAvailability? _availability;
  bool _checking = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final booking = widget.booking;
    _notesController = TextEditingController(text: booking?.notes ?? '');
    if (booking != null) {
      _startTime = tz.TZDateTime.from(booking.startTime, CenterTime.location);
      _endTime = tz.TZDateTime.from(booking.endTime, CenterTime.location);
      _purpose = _purposes.contains(booking.purpose)
          ? booking.purpose
          : 'Прочее';
    } else {
      final now = CenterTime.now();
      final base = tz.TZDateTime(
        CenterTime.location,
        now.year,
        now.month,
        now.day,
        now.hour,
        0,
      );
      final nextHalfHour = ((now.minute ~/ 30) + 1) * 30;
      _startTime = base.add(Duration(minutes: nextHalfHour));
      _endTime = _startTime.add(const Duration(hours: 1));
      _purpose = _purposes[1];
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _clearAvailability() {
    _availability = null;
    _error = null;
  }

  Future<DateTime?> _pickDateTime(DateTime initial) async {
    final local = initial.toCenter();
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime(local.year, local.month, local.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (!mounted || date == null) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: local.hour, minute: local.minute),
    );
    if (time == null) return null;
    return tz.TZDateTime(
      CenterTime.location,
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
  }

  Future<void> _pickStart() async {
    final picked = await _pickDateTime(_startTime);
    if (picked == null || !mounted) return;
    setState(() {
      final duration = _endTime.difference(_startTime);
      _startTime = picked;
      if (!_endTime.isAfter(_startTime)) {
        _endTime = _startTime.add(
          duration.isNegative ? const Duration(hours: 1) : duration,
        );
      }
      _clearAvailability();
    });
  }

  Future<void> _pickEnd() async {
    final picked = await _pickDateTime(_endTime);
    if (picked == null || !mounted) return;
    setState(() {
      _endTime = picked;
      _clearAvailability();
    });
  }

  Future<void> _check() async {
    if (_checking) return;
    if (!_endTime.isAfter(_startTime)) {
      setState(() => _error = 'Окончание должно быть позже начала');
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final availability = await ApiService.checkEquipmentBookingAvailability(
        equipmentItemId: widget.item.id,
        startTime: _startTime.toUtc(),
        endTime: _endTime.toUtc(),
        excludeBookingId: widget.booking?.id,
      );
      if (!mounted) return;
      setState(() => _availability = availability);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = 'Не удалось проверить доступность: $error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    if (!_endTime.isAfter(_startTime)) {
      setState(() => _error = 'Окончание должно быть позже начала');
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final availability = await ApiService.checkEquipmentBookingAvailability(
        equipmentItemId: widget.item.id,
        startTime: _startTime.toUtc(),
        endTime: _endTime.toUtc(),
        excludeBookingId: widget.booking?.id,
      );
      if (!mounted) return;
      setState(() => _availability = availability);
      var allowQueue = false;
      if (!availability.available) {
        if (!availability.canQueue) {
          setState(() {
            _saving = false;
            _error = availability.reasons.isEmpty
                ? 'Выбранное время недоступно'
                : availability.reasons.join('; ');
          });
          return;
        }
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Время уже занято'),
            content: const Text(
              'На выбранный период уже есть подтверждённая бронь. '
              'Встать в очередь? Бронь подтвердится автоматически, '
              'когда время освободится.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Не вставать'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Встать в очередь'),
              ),
            ],
          ),
        );
        if (confirmed != true) {
          if (mounted) setState(() => _saving = false);
          return;
        }
        allowQueue = true;
      }
      final notes = _notesController.text.trim();
      final booking = EquipmentBooking(
        id: widget.booking?.id ?? '',
        equipmentItemId: widget.item.id,
        bookedById: widget.booking?.bookedById ?? '',
        startTime: _startTime,
        endTime: _endTime,
        purpose: _purpose,
        status: widget.booking?.status ?? BookingStatus.confirmed,
        notes: notes.isEmpty ? null : notes,
      );
      final saved = widget.booking == null
          ? await ApiService.createEquipmentBooking(
              booking,
              allowQueue: allowQueue,
            )
          : await ApiService.updateEquipmentBooking(
              booking,
              allowQueue: allowQueue,
            );
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            saved.status == BookingStatus.queued
                ? 'Бронь поставлена в очередь'
                : 'Бронь оборудования сохранена',
          ),
        ),
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Не удалось сохранить бронь: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(
        widget.booking == null ? 'Бронирование оборудования' : 'Изменить бронь',
      ),
      content: SizedBox(
        width: 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${widget.item.inventoryNumber} · '
                  '${widget.item.typeName ?? 'Оборудование'}',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                _fieldButton(
                  label: 'Начало',
                  value: _startTime,
                  onTap: _pickStart,
                ),
                const SizedBox(height: 8),
                _fieldButton(
                  label: 'Окончание',
                  value: _endTime,
                  onTap: _pickEnd,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _purpose,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Цель бронирования',
                    border: OutlineInputBorder(),
                  ),
                  items: _purposes
                      .map(
                        (purpose) => DropdownMenuItem(
                          value: purpose,
                          child: Text(purpose),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _purpose = value;
                      _clearAvailability();
                    });
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _notesController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Комментарий',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _checking || _saving ? null : _check,
                    icon: _checking
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.event_available_outlined),
                    label: const Text('Проверить доступность'),
                  ),
                ),
                if (_availability != null) ...[
                  const SizedBox(height: 8),
                  _availabilityCard(context, _availability!),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _saving || _checking ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.booking == null ? 'Забронировать' : 'Сохранить'),
        ),
      ],
    );
  }

  Widget _fieldButton({
    required String label,
    required DateTime value,
    required VoidCallback onTap,
  }) {
    final local = value.toCenter();
    return OutlinedButton(
      onPressed: onTap,
      child: Row(
        children: [
          const Icon(Icons.schedule, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label: ${DateFormat('dd.MM.yyyy HH:mm').format(local)}',
              textAlign: TextAlign.left,
            ),
          ),
        ],
      ),
    );
  }

  Widget _availabilityCard(
    BuildContext context,
    EquipmentBookingAvailability availability,
  ) {
    final theme = Theme.of(context);
    final color = availability.available
        ? Colors.green.shade700
        : availability.canQueue
        ? Colors.orange.shade800
        : theme.colorScheme.error;
    final text = availability.available
        ? 'Время доступно'
        : availability.canQueue
        ? 'Время занято. Можно встать в очередь.'
        : availability.reasons.join('; ');
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: color.withAlpha(120)),
        borderRadius: BorderRadius.circular(8),
        color: color.withAlpha(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          if (availability.conflicts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Занято: ${availability.conflicts.map((item) => '${DateFormat('dd.MM HH:mm').format(item.startTime.toCenter())}–${DateFormat('HH:mm').format(item.endTime.toCenter())}').join(', ')}',
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}
