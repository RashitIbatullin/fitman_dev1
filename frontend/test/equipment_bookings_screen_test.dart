import 'package:fitman_app/modules/equipment/providers/equipment/equipment_provider.dart';
import 'package:fitman_app/modules/equipment/screens/booking/equipment_bookings_screen.dart';
import 'package:fitman_common/modules/equipment/booking/booking_status.enum.dart';
import 'package:fitman_common/modules/equipment/booking/equipment_booking.model.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_item.model.dart';
import 'package:fitman_common/modules/equipment/equipment/equipment_status.enum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('показывает брони, очередь и открывает форму новой брони', (
    tester,
  ) async {
    const item = EquipmentItem(
      id: 'item',
      typeId: 'type',
      inventoryNumber: 'БАТУТ-002',
      typeName: 'Батут',
      bookable: true,
      status: EquipmentStatus.available,
    );
    final confirmed = EquipmentBooking(
      id: 'booking-1',
      equipmentItemId: 'item',
      bookedById: 'admin',
      startTime: DateTime.utc(2031, 2, 3, 4),
      endTime: DateTime.utc(2031, 2, 3, 5),
      purpose: 'Индивидуальная тренировка',
      status: BookingStatus.confirmed,
      createdAt: DateTime.utc(2031, 1, 1),
    );
    final queued = EquipmentBooking(
      id: 'booking-2',
      equipmentItemId: 'item',
      bookedById: 'admin',
      startTime: DateTime.utc(2031, 2, 3, 4, 30),
      endTime: DateTime.utc(2031, 2, 3, 5, 30),
      purpose: 'Групповое занятие',
      status: BookingStatus.queued,
      createdAt: DateTime.utc(2031, 1, 2),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          equipmentBookingsProvider.overrideWith(
            (ref, itemId) async => [confirmed, queued],
          ),
          allEquipmentItemsProvider.overrideWith((ref) async => [item]),
        ],
        child: const MaterialApp(home: EquipmentBookingsScreen(item: item)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('БАТУТ-002'), findsWidgets);
    expect(find.text('Очередь'), findsOneWidget);
    expect(find.text('Очередь №1'), findsOneWidget);
    expect(find.text('В очереди'), findsOneWidget);
    expect(find.text('Подтверждена'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Бронирование оборудования'), findsOneWidget);
    expect(find.text('Проверить доступность'), findsOneWidget);
  });
}
