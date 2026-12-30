import 'package:fitman_app/modules/employees/screens/assign_trainers_screen.dart';
import 'package:fitman_app/modules/groups/providers/group_providers.dart';
import 'package:fitman_app/modules/groups/screens/analytic/corporate_bookings_screen.dart';
import 'package:fitman_app/modules/rooms/providers/room/room_provider.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('бронь раскладывается по выбранным дням недели в периоде', () {
    final booking = CorporateSlotBooking(
      partnerCompanyId: 'company',
      title: 'Утренняя йога',
      periodStart: DateTime(2030, 1, 2),
      periodEnd: DateTime(2030, 1, 16),
      weekdays: const [1, 3],
    );
    final dates = booking.occurrences();
    expect(dates.length, 5);
    expect(
      dates.every((date) => date.weekday == 1 || date.weekday == 3),
      isTrue,
    );
  });

  testWidgets('показывает брони компании и открывает форму новой брони', (
    tester,
  ) async {
    const company = PartnerCompany(id: 'company', name: 'ООО Ромашка');
    final booking = CorporateSlotBooking(
      id: 'booking',
      partnerCompanyId: 'company',
      partnerCompanyName: 'ООО Ромашка',
      roomId: 'room',
      roomName: 'Зал групповых программ',
      title: 'Корпоративная йога',
      periodStart: DateTime(2030, 1, 2),
      periodEnd: DateTime(2030, 1, 30),
      weekdays: const [3],
      startHour: 9,
      startMinute: 0,
      durationMinutes: 60,
      capacity: 10,
      pricePerSession: 5000,
      paymentStatus: CorporateBookingPaymentStatus.paid,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          corporateBookingsProvider.overrideWith(
            (ref, companyId) async => [booking],
          ),
          allRoomsProvider.overrideWith((ref) async => const <Room>[]),
          allTrainersProvider.overrideWith((ref) async => const <User>[]),
        ],
        child: const MaterialApp(
          home: CorporateBookingsScreen(company: company),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Корпоративная йога'), findsOneWidget);
    expect(find.textContaining('Зал групповых программ'), findsOneWidget);
    expect(find.text('Оплата: оплачено'), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Новая корпоративная бронь'), findsOneWidget);
  });
}
