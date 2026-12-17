import 'dart:convert';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:fitman_app/modules/club_cards/providers/club_card_providers.dart';
import 'package:fitman_app/modules/club_cards/utils/club_card_ui.dart';
import 'package:fitman_app/modules/club_cards/widgets/digital_club_card.dart';
import 'package:fitman_app/theme/app_colors.dart';
import 'package:fitman_app/theme/app_theme.dart';
import 'package:fitman_app/utils/center_time.dart';
import 'package:fitman_app/widgets/veyonex_logo.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

ClientClubCard _card({
  int status = ClubCardStatus.active,
  int visitLimitMode = ClubCardLimitMode.perService,
  String tariffName = 'Полный доступ',
}) {
  return ClientClubCard(
    id: 'card-1',
    clientId: 'client-1',
    clientName: 'Иванов Иван Иванович',
    tariffId: 'tariff-1',
    tariffName: tariffName,
    cardNumber: 'CC-000001',
    status: status,
    purchaseDate: DateTime.utc(2026, 1, 1),
    activationDate: DateTime.utc(2026, 1, 1),
    expiresAt: DateTime.utc(2026, 2, 1, 9),
    price: 5000,
    paymentStatus: ServicePaymentStatus.paid,
    paymentSource: ServicePaymentSource.cash,
    visitLimitMode: visitLimitMode,
    remainingVisits: 5,
    freezeAllowed: true,
    freezeMinDays: 1,
    freezeMaxDays: 30,
    validityDays: 30,
  );
}

ClubCardQrToken _token({required bool allowed}) {
  return ClubCardQrToken(
    cardId: 'card-1',
    token: 'cc1.payload.signature',
    issuedAt: DateTime.utc(2026, 1, 10, 9),
    expiresAt: DateTime.utc(2026, 1, 10, 9, 5),
    accessAllowed: allowed,
    accessReason: allowed ? 'Доступ разрешён' : 'Карта заморожена',
  );
}

LinearGradient _faceGradient(WidgetTester tester) {
  final containers = tester.widgetList<Container>(
    find.descendant(
      of: find.byType(DigitalClubCard),
      matching: find.byType(Container),
    ),
  );
  for (final container in containers) {
    final decoration = container.decoration;
    if (decoration is BoxDecoration && decoration.gradient is LinearGradient) {
      return decoration.gradient! as LinearGradient;
    }
  }
  fail('Не найдена подложка цифровой карты');
}

void main() {
  setUpAll(() {
    CenterTime.configure('Asia/Yekaterinburg');
  });

  test('подписи статусов, лимитов и операций', () {
    expect(clubCardStatusLabel(ClubCardStatus.sold), 'Продана');
    expect(clubCardStatusLabel(ClubCardStatus.active), 'Активна');
    expect(clubCardStatusLabel(ClubCardStatus.frozen), 'Заморожена');
    expect(clubCardStatusLabel(ClubCardStatus.expired), 'Истекла');
    expect(clubCardStatusLabel(ClubCardStatus.exhausted), 'Исчерпана');
    expect(clubCardStatusLabel(ClubCardStatus.blocked), 'Заблокирована');
    expect(clubCardStatusLabel(ClubCardStatus.closed), 'Закрыта');
    expect(
      clubCardStatusLabel(
        ClubCardStatus.closed,
        archivedAt: DateTime.utc(2026, 1, 2),
      ),
      'Архив',
    );
    expect(clubCardLimitModeLabel(ClubCardLimitMode.unlimited), 'Безлимит');
    expect(clubCardLimitModeLabel(ClubCardLimitMode.total), 'Общий лимит');
    expect(clubCardOperationLabel(ClubCardOperationKind.consume), 'Списание');
    expect(clubCardWeekdayShort(1), 'Пн');
    expect(clubCardWeekdayShort(7), 'Вс');
  });

  test('остаток и состав операции', () {
    const service = ClientClubCardServiceBalance(
      serviceId: 'service-1',
      serviceName: 'Тренажёрный зал',
      usageLimitMode: ClubCardServiceLimitMode.limited,
      visitLimit: 8,
      usedCount: 3,
      remainingVisits: 5,
    );
    expect(clubCardServiceLimitLabel(service), 'осталось 5 из 8');
    final operation = ClientClubCardOperation(
      id: 'op-1',
      kind: ClubCardOperationKind.consume,
      serviceName: 'Тренажёрный зал',
      quantity: 1,
      reason: 'Посещение',
      occurredAt: DateTime.utc(2026, 1, 10),
    );
    expect(
      clubCardOperationDetails(operation),
      'Тренажёрный зал · 1 посещ. · Посещение',
    );
  });

  testWidgets('цифровая карта переворачивается и показывает QR', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          staffClubCardQrProvider.overrideWith(
            (ref, id) async => _token(allowed: true),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DigitalClubCard(card: _card(), isOwn: false),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Иванов Иван Иванович'), findsOneWidget);
    expect(find.text('№ CC-000001'), findsOneWidget);
    expect(find.byType(FitSintezLogo), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
    expect(find.byType(BarcodeWidget), findsNothing);

    final formatTitle = tester.widget<Text>(find.text('Полный доступ'));
    expect(formatTitle.style?.fontSize, greaterThanOrEqualTo(22));

    await tester.tap(find.text('Иванов Иван Иванович'));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Доступ разрешён'), findsOneWidget);
    final barcode = tester.widget<BarcodeWidget>(find.byType(BarcodeWidget));
    expect(utf8.decode(barcode.data), 'CC-000001');
  });

  testWidgets('при запрете доступа QR заменяется замком', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          staffClubCardQrProvider.overrideWith(
            (ref, id) async => _token(allowed: false),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DigitalClubCard(
                card: _card(status: ClubCardStatus.frozen),
                isOwn: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Иванов Иван Иванович'));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsNothing);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.text('Карта заморожена'), findsOneWidget);
  });

  testWidgets('Старт, Дневной формат и Премиум имеют разные фоны', (
    tester,
  ) async {
    Future<List<Color>> colorsFor(String tariffName, int visitLimitMode) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            staffClubCardQrProvider.overrideWith(
              (ref, id) async => _token(allowed: true),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.branded,
            home: Scaffold(
              body: SingleChildScrollView(
                child: DigitalClubCard(
                  card: _card(
                    visitLimitMode: visitLimitMode,
                    tariffName: tariffName,
                  ),
                  isOwn: false,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return _faceGradient(tester).colors;
    }

    final unlimited = await colorsFor(
      'Полный доступ',
      ClubCardLimitMode.unlimited,
    );
    final day = await colorsFor('Дневной формат', ClubCardLimitMode.total);
    final start = await colorsFor('Старт', ClubCardLimitMode.total);
    final premium = await colorsFor('Премиум', ClubCardLimitMode.perService);

    expect(unlimited.first, AppColors.ink);
    expect(premium.first, AppColors.gradientStart);
    expect(day, isNot(equals(start)));
    expect(day, isNot(equals(premium)));
    expect(start, isNot(equals(premium)));
    expect(find.byType(FitSintezLogo), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('Премиум')).style?.fontSize,
      greaterThanOrEqualTo(22),
    );
  });

  testWidgets('оборот карты со штрих-кодом помещается на узком экране', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          staffClubCardQrProvider.overrideWith(
            (ref, id) async => _token(allowed: true),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.branded,
          home: Scaffold(
            body: SingleChildScrollView(
              child: DigitalClubCard(card: _card(), isOwn: false),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Иванов Иван Иванович'));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.byType(BarcodeWidget), findsOneWidget);
  });
}
