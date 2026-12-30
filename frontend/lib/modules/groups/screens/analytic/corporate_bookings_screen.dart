import 'package:fitman_app/modules/employees/screens/assign_trainers_screen.dart';
import 'package:fitman_app/modules/groups/providers/group_providers.dart';
import 'package:fitman_app/modules/rooms/providers/room/room_provider.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Брони слотов компании-партнёра.
class CorporateBookingsScreen extends ConsumerWidget {
  const CorporateBookingsScreen({super.key, required this.company});

  final PartnerCompany company;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(corporateBookingsProvider(company.id!));
    return Scaffold(
      appBar: AppBar(title: const Text('Брони слотов')),
      body: bookingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Не удалось загрузить брони: $error',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        data: (bookings) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(corporateBookingsProvider(company.id!));
              await ref.read(corporateBookingsProvider(company.id!).future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
              children: [
                Text(
                  company.name,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text(
                  'Бронь резервирует помещение целиком и/или тренера на '
                  'выбранные дни и время. Занятия по брони не создаются, '
                  'но время учитывается в проверке конфликтов расписания.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                if (company.contractNumber != null &&
                    company.contractNumber!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('Договор: ${company.contractNumber}'),
                ],
                const SizedBox(height: 12),
                if (bookings.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: Text('Корпоративных броней пока нет')),
                  )
                else
                  for (final booking in bookings)
                    _BookingCard(
                      booking: booking,
                      onEdit: booking.isActive
                          ? () => _openForm(
                              context,
                              ref,
                              company: company,
                              booking: booking,
                            )
                          : null,
                      onCancel: booking.isActive
                          ? () => _cancel(context, ref, booking)
                          : null,
                    ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'corporate_bookings_fab',
        onPressed: () => _openForm(context, ref, company: company),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    required PartnerCompany company,
    CorporateSlotBooking? booking,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _CorporateBookingDialog(company: company, booking: booking),
    );
    if (saved == true && context.mounted) {
      ref.invalidate(corporateBookingsProvider(company.id!));
    }
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    CorporateSlotBooking booking,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Отменить бронь?'),
        content: Text(
          'Бронь «${booking.title}» будет отменена и перестанет занимать '
          'время в расписании.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Не отменять'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Отменить бронь'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ApiService.cancelCorporateBooking(booking.id!);
      ref.invalidate(corporateBookingsProvider(booking.partnerCompanyId));
      messenger.showSnackBar(
        const SnackBar(content: Text('Корпоративная бронь отменена')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Не удалось отменить бронь: $error')),
      );
    }
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.onEdit,
    required this.onCancel,
  });

  final CorporateSlotBooking booking;
  final VoidCallback? onEdit;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weekdays = booking.weekdays.map(_weekdayShort).join(', ');
    final time = '${_two(booking.startHour)}:${_two(booking.startMinute)}';
    final resources = [
      if (booking.roomName != null) booking.roomName!,
      if (booking.trainerName != null) 'тренер ${booking.trainerName}',
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (!booking.isActive)
                  const Chip(
                    label: Text('Отменена'),
                    visualDensity: VisualDensity.compact,
                  ),
                PopupMenuButton<String>(
                  tooltip: 'Действия',
                  onSelected: (value) {
                    if (value == 'edit') onEdit?.call();
                    if (value == 'cancel') onCancel?.call();
                  },
                  itemBuilder: (_) => [
                    if (onEdit != null)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Изменить'),
                      ),
                    if (onCancel != null)
                      const PopupMenuItem(
                        value: 'cancel',
                        child: Text(
                          'Отменить бронь',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            Text(
              '${DateFormat('dd.MM.yyyy').format(booking.periodStart)} — '
              '${DateFormat('dd.MM.yyyy').format(booking.periodEnd)} · '
              '$weekdays · $time · ${booking.durationMinutes} мин',
            ),
            if (resources.isNotEmpty) Text(resources),
            const SizedBox(height: 4),
            Wrap(
              spacing: 12,
              runSpacing: 2,
              children: [
                Text('Мест: ${booking.capacity}'),
                Text('Стоимость: ${_money(booking.pricePerSession)}'),
                Text('Оплата: ${_paymentLabel(booking.paymentStatus)}'),
              ],
            ),
            if (booking.notes != null && booking.notes!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  booking.notes!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CorporateBookingDialog extends ConsumerStatefulWidget {
  const _CorporateBookingDialog({required this.company, this.booking});

  final PartnerCompany company;
  final CorporateSlotBooking? booking;

  @override
  ConsumerState<_CorporateBookingDialog> createState() =>
      _CorporateBookingDialogState();
}

class _CorporateBookingDialogState
    extends ConsumerState<_CorporateBookingDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _durationController;
  late final TextEditingController _capacityController;
  late final TextEditingController _priceController;
  late final TextEditingController _notesController;
  late DateTime _periodStart;
  late DateTime _periodEnd;
  late Set<int> _weekdays;
  late TimeOfDay _startTime;
  String? _roomId;
  String? _trainerId;
  late int _paymentStatus;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final booking = widget.booking;
    final today = DateTime.now();
    _titleController = TextEditingController(text: booking?.title ?? '');
    _durationController = TextEditingController(
      text: (booking?.durationMinutes ?? 60).toString(),
    );
    _capacityController = TextEditingController(
      text: (booking?.capacity ?? 1).toString(),
    );
    _priceController = TextEditingController(
      text: (booking?.pricePerSession ?? 0).toStringAsFixed(0),
    );
    _notesController = TextEditingController(text: booking?.notes ?? '');
    _periodStart =
        booking?.periodStart ?? DateTime(today.year, today.month, today.day);
    _periodEnd =
        booking?.periodEnd ??
        DateTime(
          today.year,
          today.month,
          today.day,
        ).add(const Duration(days: 30));
    _weekdays = {...?booking?.weekdays};
    if (_weekdays.isEmpty) _weekdays.add(_periodStart.weekday);
    _startTime = TimeOfDay(
      hour: booking?.startHour ?? 9,
      minute: booking?.startMinute ?? 0,
    );
    _roomId = booking?.roomId;
    _trainerId = booking?.trainerId;
    _paymentStatus =
        booking?.paymentStatus ?? CorporateBookingPaymentStatus.notRequired;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _durationController.dispose();
    _capacityController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool start}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: start ? _periodStart : _periodEnd,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _periodStart = picked;
      } else {
        _periodEnd = picked;
      }
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked == null) return;
    setState(() => _startTime = picked);
  }

  Future<void> _save() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    if (_weekdays.isEmpty) {
      setState(() => _error = 'Выберите хотя бы один день недели');
      return;
    }
    if (_periodEnd.isBefore(_periodStart)) {
      setState(() => _error = 'Дата окончания раньше даты начала');
      return;
    }
    if (_roomId == null && _trainerId == null) {
      setState(() => _error = 'Выберите помещение или тренера');
      return;
    }
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final booking = CorporateSlotBooking(
        id: widget.booking?.id,
        partnerCompanyId: widget.company.id!,
        roomId: _roomId,
        trainerId: _trainerId,
        title: _titleController.text.trim(),
        periodStart: _periodStart,
        periodEnd: _periodEnd,
        weekdays: _weekdays.toList()..sort(),
        startHour: _startTime.hour,
        startMinute: _startTime.minute,
        durationMinutes: int.parse(_durationController.text.trim()),
        capacity: int.parse(_capacityController.text.trim()),
        pricePerSession:
            double.tryParse(
              _priceController.text.trim().replaceAll(',', '.'),
            ) ??
            0,
        paymentStatus: _paymentStatus,
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      );
      if (booking.id == null) {
        await ApiService.createCorporateBooking(booking);
      } else {
        await ApiService.updateCorporateBooking(booking);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Не удалось сохранить бронь: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rooms = ref.watch(allRoomsProvider).valueOrNull ?? const <Room>[];
    final trainers =
        ref.watch(allTrainersProvider).valueOrNull ?? const <User>[];
    final roomItems = <DropdownMenuItem<String?>>[
      const DropdownMenuItem(value: null, child: Text('Без помещения')),
      for (final room in rooms)
        DropdownMenuItem(value: room.id, child: Text(room.name)),
      if (_roomId != null && !rooms.any((room) => room.id == _roomId))
        DropdownMenuItem(
          value: _roomId,
          child: const Text('Текущее помещение'),
        ),
    ];
    final trainerItems = <DropdownMenuItem<String?>>[
      const DropdownMenuItem(value: null, child: Text('Без тренера')),
      for (final trainer in trainers)
        DropdownMenuItem(value: trainer.id, child: Text(trainer.fullName)),
      if (_trainerId != null &&
          !trainers.any((trainer) => trainer.id == _trainerId))
        DropdownMenuItem(
          value: _trainerId,
          child: const Text('Текущий тренер'),
        ),
    ];
    return AlertDialog(
      title: Text(
        widget.booking == null
            ? 'Новая корпоративная бронь'
            : 'Корпоративная бронь',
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
                TextFormField(
                  controller: _titleController,
                  autofocus: true,
                  maxLength: 255,
                  decoration: const InputDecoration(
                    labelText: 'Название брони',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Укажите название брони'
                      : null,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _dateButton(
                        label: 'Начало',
                        value: _periodStart,
                        onPick: () => _pickDate(start: true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _dateButton(
                        label: 'Окончание',
                        value: _periodEnd,
                        onPick: () => _pickDate(start: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Дни недели',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text(_weekdayShort(day)),
                        selected: _weekdays.contains(day),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _weekdays.add(day);
                            } else {
                              _weekdays.remove(day);
                            }
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _pickTime,
                        icon: const Icon(Icons.schedule),
                        label: Text(
                          'Начало: ${_two(_startTime.hour)}:'
                          '${_two(_startTime.minute)}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _durationController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Минут',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 15 || parsed > 480) {
                            return 'От 15 до 480';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  key: ValueKey('booking-room-${_roomId.hashCode}'),
                  initialValue: _roomId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Помещение',
                    border: OutlineInputBorder(),
                  ),
                  items: roomItems,
                  onChanged: (value) => setState(() => _roomId = value),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  key: ValueKey('booking-trainer-${_trainerId.hashCode}'),
                  initialValue: _trainerId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Тренер',
                    border: OutlineInputBorder(),
                  ),
                  items: trainerItems,
                  onChanged: (value) => setState(() => _trainerId = value),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _capacityController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Мест',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          return parsed == null || parsed < 1
                              ? 'Минимум 1'
                              : null;
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Цена за занятие, ₽',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _paymentStatus,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Оплата',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: CorporateBookingPaymentStatus.notRequired,
                      child: Text('Оплата не требуется'),
                    ),
                    DropdownMenuItem(
                      value: CorporateBookingPaymentStatus.paid,
                      child: Text('Оплачено'),
                    ),
                    DropdownMenuItem(
                      value: CorporateBookingPaymentStatus.debt,
                      child: Text('Есть задолженность'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() => _paymentStatus = value);
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Комментарий',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Сохранить'),
        ),
      ],
    );
  }

  Widget _dateButton({
    required String label,
    required DateTime value,
    required VoidCallback onPick,
  }) {
    return OutlinedButton(
      onPressed: onPick,
      child: Text(
        '$label: ${DateFormat('dd.MM.yyyy').format(value)}',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}

String _two(int value) => value.toString().padLeft(2, '0');

String _weekdayShort(int day) {
  return const {
        1: 'Пн',
        2: 'Вт',
        3: 'Ср',
        4: 'Чт',
        5: 'Пт',
        6: 'Сб',
        7: 'Вс',
      }[day] ??
      day.toString();
}

String _paymentLabel(int status) {
  return const {
        CorporateBookingPaymentStatus.notRequired: 'не требуется',
        CorporateBookingPaymentStatus.paid: 'оплачено',
        CorporateBookingPaymentStatus.debt: 'есть задолженность',
      }[status] ??
      status.toString();
}

String _money(double value) {
  final text = value.toStringAsFixed(0);
  return '${text.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ' ')} ₽';
}
