import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

import '../../../utils/center_time.dart';

/// Подпись статуса клубной карты.
String clubCardStatusLabel(int status, {DateTime? archivedAt}) {
  if (archivedAt != null) return 'Архив';
  return switch (status) {
    ClubCardStatus.sold => 'Продана',
    ClubCardStatus.active => 'Активна',
    ClubCardStatus.frozen => 'Заморожена',
    ClubCardStatus.expired => 'Истекла',
    ClubCardStatus.exhausted => 'Исчерпана',
    ClubCardStatus.blocked => 'Заблокирована',
    ClubCardStatus.closed => 'Закрыта',
    _ => 'Неизвестно',
  };
}

/// Цвет плашки статуса. Цвета семантические: зелёный, синий, оранжевый и т. д.
Color clubCardStatusColor(int status) {
  return switch (status) {
    ClubCardStatus.active => Colors.green,
    ClubCardStatus.frozen => Colors.blue,
    ClubCardStatus.sold => Colors.teal,
    ClubCardStatus.expired || ClubCardStatus.exhausted => Colors.grey,
    ClubCardStatus.blocked || ClubCardStatus.closed => Colors.redAccent,
    _ => Colors.orange,
  };
}

IconData clubCardStatusIcon(int status) {
  return switch (status) {
    ClubCardStatus.active => Icons.check_circle_outline,
    ClubCardStatus.frozen => Icons.ac_unit,
    ClubCardStatus.sold => Icons.sell_outlined,
    ClubCardStatus.expired => Icons.event_busy,
    ClubCardStatus.exhausted => Icons.block,
    ClubCardStatus.blocked => Icons.lock_outline,
    ClubCardStatus.closed => Icons.cancel_outlined,
    _ => Icons.card_membership,
  };
}

/// Режим общего лимита карты.
String clubCardLimitModeLabel(int mode) {
  return switch (mode) {
    ClubCardLimitMode.unlimited => 'Безлимит',
    ClubCardLimitMode.total => 'Общий лимит',
    ClubCardLimitMode.perService => 'По услугам',
    _ => 'Неизвестно',
  };
}

/// Остаток по услуге или общий остаток карты.
String clubCardServiceLimitLabel(ClientClubCardServiceBalance service) {
  if (service.visitLimit == null) return 'Безлимит';
  return 'осталось ${service.remainingVisits ?? 0} из ${service.visitLimit}';
}

String clubCardTariffServiceLimitLabel(ClubCardIncludedService service) {
  if (service.visitLimit == null) return 'Безлимит';
  return '${service.visitLimit} посещений';
}

String clubCardRemainingLabel(ClientClubCard card) {
  if (card.visitLimitMode == ClubCardLimitMode.unlimited) return 'Безлимит';
  if (card.remainingVisits == null) return 'Безлимит';
  return 'Осталось ${card.remainingVisits} посещений';
}

/// Короткая строка срока действия для списка и лицевой стороны карты.
String clubCardExpiryLabel(ClientClubCard card) {
  final expires = card.expiresAt;
  if (expires == null) return 'Срок не активирован';
  return 'Действует до ${formatClubCardDate(expires)}';
}

String formatClubCardDate(DateTime value) {
  final local = CenterTime.from(value);
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  return '$day.$month.${local.year}';
}

String formatClubCardDateTime(DateTime value) {
  final local = CenterTime.from(value);
  final day = local.day.toString().padLeft(2, '0');
  final month = local.month.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day.$month.${local.year} $hour:$minute';
}

String formatClubCardTime(DateTime value) {
  final local = CenterTime.from(value);
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String clubCardWeekdayLabel(int weekday) {
  return switch (weekday) {
    1 => 'Понедельник',
    2 => 'Вторник',
    3 => 'Среда',
    4 => 'Четверг',
    5 => 'Пятница',
    6 => 'Суббота',
    7 => 'Воскресенье',
    _ => 'День $weekday',
  };
}

String clubCardWeekdayShort(int weekday) {
  return switch (weekday) {
    1 => 'Пн',
    2 => 'Вт',
    3 => 'Ср',
    4 => 'Чт',
    5 => 'Пт',
    6 => 'Сб',
    7 => 'Вс',
    _ => '?',
  };
}

String clubCardOperationLabel(int kind) {
  return switch (kind) {
    ClubCardOperationKind.sale => 'Продажа',
    ClubCardOperationKind.activation => 'Активация',
    ClubCardOperationKind.freeze => 'Заморозка',
    ClubCardOperationKind.unfreeze => 'Разморозка',
    ClubCardOperationKind.extension => 'Продление',
    ClubCardOperationKind.block => 'Блокировка',
    ClubCardOperationKind.unblock => 'Разблокировка',
    ClubCardOperationKind.close => 'Закрытие',
    ClubCardOperationKind.consume => 'Списание',
    ClubCardOperationKind.restore => 'Возврат',
    ClubCardOperationKind.payment => 'Оплата',
    ClubCardOperationKind.archive => 'Архивация',
    ClubCardOperationKind.unarchive => 'Восстановление',
    _ => 'Операция',
  };
}

IconData clubCardOperationIcon(int kind) {
  return switch (kind) {
    ClubCardOperationKind.sale => Icons.sell_outlined,
    ClubCardOperationKind.activation => Icons.play_circle_outline,
    ClubCardOperationKind.freeze => Icons.ac_unit,
    ClubCardOperationKind.unfreeze => Icons.wb_sunny_outlined,
    ClubCardOperationKind.extension => Icons.event_repeat,
    ClubCardOperationKind.block => Icons.lock_outline,
    ClubCardOperationKind.unblock => Icons.lock_open,
    ClubCardOperationKind.close => Icons.cancel_outlined,
    ClubCardOperationKind.consume => Icons.remove_circle_outline,
    ClubCardOperationKind.restore => Icons.undo,
    ClubCardOperationKind.payment => Icons.payments_outlined,
    ClubCardOperationKind.archive => Icons.archive_outlined,
    ClubCardOperationKind.unarchive => Icons.unarchive_outlined,
    _ => Icons.history,
  };
}

String clubCardOperationDetails(ClientClubCardOperation operation) {
  final parts = <String>[];
  if (operation.serviceName != null && operation.serviceName!.isNotEmpty) {
    parts.add(operation.serviceName!);
  }
  if (operation.quantity > 0) {
    parts.add('${operation.quantity} посещ.');
  }
  if (operation.days != null) {
    parts.add('${operation.days} дн.');
  }
  if (operation.amount != null && operation.amount! > 0) {
    parts.add('${operation.amount!.toStringAsFixed(0)} ₽');
  }
  if (operation.reason != null && operation.reason!.trim().isNotEmpty) {
    parts.add(operation.reason!.trim());
  }
  return parts.join(' · ');
}

String clubCardFreezeRulesLabel(ClubCardTariff tariff) {
  if (!tariff.freezeAllowed) return 'Заморозка запрещена';
  return 'Заморозка ${tariff.freezeMinDays}–${tariff.freezeMaxDays} дн.';
}

String clubCardTariffWindowLabel(ClubCardAccessWindow window) {
  return '${clubCardWeekdayShort(window.weekday)} '
      '${window.timeFrom}–${window.timeTo}';
}
