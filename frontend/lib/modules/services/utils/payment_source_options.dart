import 'package:fitman_common/fitman_common.dart';

/// Подпись источника оплаты для форм и карточек.
class PaymentSourceOption {
  const PaymentSourceOption(this.value, this.label);

  final int value;
  final String label;
}

/// Все источники, включая личный счёт: используется в карточке покупки.
const List<PaymentSourceOption> paymentSourceOptions = [
  PaymentSourceOption(ServicePaymentSource.cash, 'Наличные'),
  PaymentSourceOption(ServicePaymentSource.terminal, 'Карта (терминал)'),
  PaymentSourceOption(ServicePaymentSource.sbp, 'СБП'),
  PaymentSourceOption(ServicePaymentSource.transfer, 'Перевод'),
  PaymentSourceOption(ServicePaymentSource.account, 'Личный счёт'),
  PaymentSourceOption(
    ServicePaymentSource.external1c,
    '1С (внешний учёт)',
  ),
  PaymentSourceOption(
    ServicePaymentSource.none,
    'Оплата не требуется',
  ),
];

/// Источники, доступные при продаже.
///
/// Личный счёт пока не списывается автоматически, поэтому в оформлении его
/// не предлагаем: показывать его можно только в уже созданных покупках.
List<PaymentSourceOption> get salePaymentSourceOptions =>
    paymentSourceOptions
        .where((option) => option.value != ServicePaymentSource.account)
        .toList();

/// Способы оплаты, которые сотрудник выбирает в момент оплаты.
///
/// «1С» и «Оплата не требуется» сюда не входят: первое приходит из
/// интеграции, второе — не оплата.
const List<PaymentSourceOption> manualPaymentSourceOptions = [
  PaymentSourceOption(ServicePaymentSource.cash, 'Наличные'),
  PaymentSourceOption(ServicePaymentSource.terminal, 'Карта (терминал)'),
  PaymentSourceOption(ServicePaymentSource.sbp, 'СБП'),
  PaymentSourceOption(ServicePaymentSource.transfer, 'Перевод'),
];

String paymentSourceLabel(int? source) {
  if (source == null) return 'Не указан';
  for (final option in paymentSourceOptions) {
    if (option.value == source) return option.label;
  }
  return 'Неизвестно';
}
