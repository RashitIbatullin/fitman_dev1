import 'package:fitman_app/extensions/equipment_ui_extensions.dart';
import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/equipment/screens/booking/equipment_booking_dialog.dart';
import 'package:fitman_app/services/api_service.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_common/modules/equipment/booking/booking_status.enum.dart';
import 'package:fitman_common/modules/equipment/booking/equipment_booking.model.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_item.model.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_status.enum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Список броней оборудования и очереди ожидания.
class EquipmentBookingsScreen extends ConsumerWidget {
  const EquipmentBookingsScreen({super.key, this.item});

  final EquipmentItem? item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookingsAsync = ref.watch(equipmentBookingsProvider(item?.id));
    final itemsAsync = ref.watch(allEquipmentItemsProvider);
    final items = itemsAsync.valueOrNull ?? const <EquipmentItem>[];
    final byId = {for (final equipment in items) equipment.id: equipment};
    return Scaffold(
      appBar: AppBar(
        title: Text(
          item == null
              ? 'Брони оборудования'
              : 'Брони: ${item!.inventoryNumber}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'Обновить',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(equipmentBookingsProvider(item?.id));
              ref.invalidate(equipmentBookingsProvider(null));
            },
          ),
        ],
      ),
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
        data: (bookings) => _buildBody(context, ref, bookings, byId),
      ),
      floatingActionButton: _canCreate
          ? FloatingActionButton(
              heroTag: 'equipment_booking_fab',
              onPressed: () => _createFor(context, ref, items),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  bool get _canCreate {
    final current = item;
    if (current == null) return true;
    return current.bookable &&
        current.archivedAt == null &&
        current.status != EquipmentStatus.maintenance &&
        current.status != EquipmentStatus.outOfOrder &&
        current.status != EquipmentStatus.storage;
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    List<EquipmentBooking> bookings,
    Map<String, EquipmentItem> byId,
  ) {
    final queued =
        bookings
            .where((booking) => booking.status == BookingStatus.queued)
            .toList()
          ..sort(_compareQueue);
    final regular =
        bookings
            .where((booking) => booking.status != BookingStatus.queued)
            .toList()
          ..sort((a, b) => b.startTime.compareTo(a.startTime));
    final queuePositions = <String, int>{};
    final queueByItem = <String, List<EquipmentBooking>>{};
    for (final booking in queued) {
      queueByItem.putIfAbsent(booking.equipmentItemId, () => []).add(booking);
    }
    for (final list in queueByItem.values) {
      for (var i = 0; i < list.length; i++) {
        queuePositions[list[i].id] = i + 1;
      }
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(equipmentBookingsProvider(item?.id));
        await ref.read(equipmentBookingsProvider(item?.id).future);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        children: [
          if (item != null) ...[
            Text(
              '${item!.inventoryNumber} · ${item!.typeName ?? 'Оборудование'}',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              item!.status.displayName,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: item!.status.color),
            ),
            const SizedBox(height: 8),
          ],
          Text(
            'Брони с пересекающимся временем встают в очередь и '
            'подтверждаются автоматически после освобождения периода.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          if (bookings.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: Text('Броней оборудования пока нет')),
            )
          else ...[
            if (regular.isNotEmpty) ...[
              Text('Брони', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              for (final booking in regular)
                _BookingCard(
                  booking: booking,
                  item: byId[booking.equipmentItemId],
                  queuePosition: null,
                  onEdit: _isEditable(booking)
                      ? () => _edit(context, ref, booking, byId)
                      : null,
                  onComplete: _isCompletable(booking)
                      ? () => _complete(context, ref, booking)
                      : null,
                  onCancel: _isCancellable(booking)
                      ? () => _cancel(context, ref, booking)
                      : null,
                ),
            ],
            if (queued.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Очередь', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              for (final booking in queued)
                _BookingCard(
                  booking: booking,
                  item: byId[booking.equipmentItemId],
                  queuePosition: queuePositions[booking.id],
                  onEdit: _isEditable(booking)
                      ? () => _edit(context, ref, booking, byId)
                      : null,
                  onComplete: null,
                  onCancel: _isCancellable(booking)
                      ? () => _cancel(context, ref, booking)
                      : null,
                ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _createFor(
    BuildContext context,
    WidgetRef ref,
    List<EquipmentItem> items,
  ) async {
    final current = item;
    if (current != null) {
      await showEquipmentBookingDialog(context, ref, item: current);
      return;
    }
    final candidates =
        items
            .where(
              (equipment) =>
                  equipment.bookable &&
                  equipment.archivedAt == null &&
                  equipment.status != EquipmentStatus.maintenance &&
                  equipment.status != EquipmentStatus.outOfOrder &&
                  equipment.status != EquipmentStatus.storage,
            )
            .toList()
          ..sort((a, b) => a.inventoryNumber.compareTo(b.inventoryNumber));
    if (!context.mounted) return;
    final picked = await showModalBottomSheet<EquipmentItem>(
      context: context,
      showDragHandle: true,
      builder: (_) => _EquipmentPickerSheet(items: candidates),
    );
    if (picked == null || !context.mounted) return;
    await showEquipmentBookingDialog(context, ref, item: picked);
  }

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    EquipmentBooking booking,
    Map<String, EquipmentItem> byId,
  ) async {
    final equipment = byId[booking.equipmentItemId];
    if (equipment == null) return;
    await showEquipmentBookingDialog(
      context,
      ref,
      item: equipment,
      booking: booking,
    );
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    EquipmentBooking booking,
  ) async {
    final confirmed = await _confirm(
      context,
      title: 'Отменить бронь?',
      message: 'Бронь «${booking.purpose}» будет отменена.',
      action: 'Отменить бронь',
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ApiService.cancelEquipmentBooking(booking.id);
      _invalidateBooking(ref, booking);
      messenger.showSnackBar(
        const SnackBar(content: Text('Бронь оборудования отменена')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Не удалось отменить бронь: $error')),
      );
    }
  }

  Future<void> _complete(
    BuildContext context,
    WidgetRef ref,
    EquipmentBooking booking,
  ) async {
    final confirmed = await _confirm(
      context,
      title: 'Завершить бронь?',
      message: 'Бронь «${booking.purpose}» будет завершена.',
      action: 'Завершить',
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ApiService.completeEquipmentBooking(booking.id);
      _invalidateBooking(ref, booking);
      messenger.showSnackBar(
        const SnackBar(content: Text('Бронь оборудования завершена')),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Не удалось завершить бронь: $error')),
      );
    }
  }

  void _invalidateBooking(WidgetRef ref, EquipmentBooking booking) {
    ref.invalidate(equipmentBookingsProvider(booking.equipmentItemId));
    ref.invalidate(equipmentBookingsProvider(null));
  }

  Future<bool?> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String action,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Назад'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
  }

  static int _compareQueue(EquipmentBooking a, EquipmentBooking b) {
    final left = a.createdAt;
    final right = b.createdAt;
    if (left != null && right != null) return left.compareTo(right);
    return a.id.compareTo(b.id);
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.item,
    required this.queuePosition,
    required this.onEdit,
    required this.onComplete,
    required this.onCancel,
  });

  final EquipmentBooking booking;
  final EquipmentItem? item;
  final int? queuePosition;
  final VoidCallback? onEdit;
  final VoidCallback? onComplete;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = booking.startTime.toCenter();
    final end = booking.endTime.toCenter();
    final date = DateFormat('dd.MM.yyyy').format(start);
    final interval =
        '$date · ${DateFormat('HH:mm').format(start)}–'
        '${DateFormat('dd.MM HH:mm').format(end)}';
    final title = item == null
        ? booking.purpose
        : '${item!.inventoryNumber} · ${booking.purpose}';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(interval),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Действия',
                  onSelected: (value) {
                    if (value == 'edit') onEdit?.call();
                    if (value == 'complete') onComplete?.call();
                    if (value == 'cancel') onCancel?.call();
                  },
                  itemBuilder: (_) => [
                    if (onEdit != null)
                      const PopupMenuItem(
                        value: 'edit',
                        child: Text('Изменить'),
                      ),
                    if (onComplete != null)
                      const PopupMenuItem(
                        value: 'complete',
                        child: Text('Завершить'),
                      ),
                    if (onCancel != null)
                      const PopupMenuItem(
                        value: 'cancel',
                        child: Text(
                          'Отменить',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StatusChip(status: booking.status),
                if (queuePosition != null)
                  Text(
                    'Очередь №$queuePosition',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.orange.shade800,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = switch (status) {
      BookingStatus.confirmed => Colors.blue,
      BookingStatus.active => Colors.green,
      BookingStatus.completed => Colors.blueGrey,
      BookingStatus.cancelled => Colors.redAccent,
      BookingStatus.queued => Colors.orange,
    };
    return Chip(
      label: Text(_statusLabel(status)),
      visualDensity: VisualDensity.compact,
      backgroundColor: colors.withAlpha(27),
      side: BorderSide(color: colors.withAlpha(100)),
    );
  }
}

class _EquipmentPickerSheet extends StatelessWidget {
  const _EquipmentPickerSheet({required this.items});

  final List<EquipmentItem> items;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Выберите оборудование',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Нет доступного для брони оборудования'),
            )
          else
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final equipment = items[index];
                  return ListTile(
                    title: Text(equipment.inventoryNumber),
                    subtitle: Text(
                      '${equipment.typeName ?? 'Оборудование'} · '
                      '${equipment.status.displayName}',
                    ),
                    onTap: () => Navigator.of(context).pop(equipment),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

bool _isEditable(EquipmentBooking booking) {
  return booking.status != BookingStatus.completed &&
      booking.status != BookingStatus.cancelled;
}

bool _isCompletable(EquipmentBooking booking) {
  return booking.status == BookingStatus.confirmed ||
      booking.status == BookingStatus.active;
}

bool _isCancellable(EquipmentBooking booking) {
  return booking.status != BookingStatus.completed &&
      booking.status != BookingStatus.cancelled;
}

String _statusLabel(BookingStatus status) {
  return switch (status) {
    BookingStatus.confirmed => 'Подтверждена',
    BookingStatus.active => 'Активна',
    BookingStatus.completed => 'Завершена',
    BookingStatus.cancelled => 'Отменена',
    BookingStatus.queued => 'В очереди',
  };
}
