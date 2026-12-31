import 'dart:convert';

import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

String integrationQueueStatusLabel(Integration1CQueueStatus status) {
  return switch (status) {
    Integration1CQueueStatus.pending => 'Ожидает',
    Integration1CQueueStatus.processing => 'В обработке',
    Integration1CQueueStatus.sent => 'Отправлено',
    Integration1CQueueStatus.confirmed => 'Подтверждено',
    Integration1CQueueStatus.failed => 'Ошибка, будет повтор',
    Integration1CQueueStatus.deadLetter => 'Требует вмешательства',
    Integration1CQueueStatus.cancelled => 'Отменено',
    Integration1CQueueStatus.skipped => 'Пропущено',
    Integration1CQueueStatus.conflict => 'Конфликт данных',
  };
}

Color integrationQueueStatusColor(
  BuildContext context,
  Integration1CQueueStatus status,
) {
  final colors = Theme.of(context).colorScheme;
  return switch (status) {
    Integration1CQueueStatus.confirmed => Colors.green.shade700,
    Integration1CQueueStatus.pending || Integration1CQueueStatus.processing => colors.primary,
    Integration1CQueueStatus.sent => Colors.blue.shade700,
    Integration1CQueueStatus.failed => Colors.orange.shade800,
    Integration1CQueueStatus.deadLetter || Integration1CQueueStatus.conflict => colors.error,
    Integration1CQueueStatus.cancelled ||
    Integration1CQueueStatus.skipped =>
      Theme.of(context).disabledColor,
  };
}

String integrationEntityTypeLabel(Integration1CEntityType type) {
  return switch (type) {
    Integration1CEntityType.client => 'Клиент',
    Integration1CEntityType.employee => 'Сотрудник',
    Integration1CEntityType.equipment => 'Оборудование',
    Integration1CEntityType.payment => 'Платёж',
    Integration1CEntityType.refund => 'Возврат',
    Integration1CEntityType.subscription => 'Абонемент / карта',
    Integration1CEntityType.serviceRendered => 'Оказанная услуга',
    Integration1CEntityType.corporateClient => 'Корпоративный клиент',
  };
}

String integrationOperationLabel(Integration1COperation operation) {
  return switch (operation) {
    Integration1COperation.create => 'Создание',
    Integration1COperation.update => 'Изменение',
    Integration1COperation.delete => 'Удаление',
    Integration1COperation.cancel => 'Отмена',
    Integration1COperation.refund => 'Возврат',
  };
}

String integrationMappingTypeLabel(Integration1CMappingEntityType type) {
  return switch (type) {
    Integration1CMappingEntityType.client => 'Клиент',
    Integration1CMappingEntityType.payment => 'Платёж',
    Integration1CMappingEntityType.refund => 'Возврат',
    Integration1CMappingEntityType.subscription => 'Абонемент / карта',
    Integration1CMappingEntityType.serviceRendered => 'Оказанная услуга',
    Integration1CMappingEntityType.corporateClient => 'Корпоративный клиент',
    Integration1CMappingEntityType.service => 'Услуга (номенклатура)',
    Integration1CMappingEntityType.clubCardTariff => 'Вид клубной карты',
    Integration1CMappingEntityType.paymentMethod => 'Способ оплаты',
    Integration1CMappingEntityType.documentType => 'Тип документа',
    Integration1CMappingEntityType.employee => 'Тренер / сотрудник',
    Integration1CMappingEntityType.equipment => 'Оборудование',
    Integration1CMappingEntityType.equipmentType => 'Тип оборудования',
    Integration1CMappingEntityType.room => 'Помещение / зал',
    Integration1CMappingEntityType.trainingGroup => 'Группа',
  };
}

String integrationAuthTypeLabel(Integration1CAuthType type) {
  return switch (type) {
    Integration1CAuthType.apiKey => 'API-ключ',
    Integration1CAuthType.basic => 'Логин и пароль',
    Integration1CAuthType.none => 'Без авторизации',
  };
}

String integrationLogLevelLabel(String level) {
  return switch (level) {
    'info' => 'Информация',
    'warning' => 'Предупреждение',
    'error' => 'Ошибка',
    _ => level,
  };
}

/// Дополнительное маскирование в UI: даже если сервер вернул поле,
/// секреты и контакты не показываются в диалоге очереди.
Object? maskIntegrationData(Object? value) {
  if (value is Map) {
    return {
      for (final entry in value.entries)
        entry.key.toString(): _maskIntegrationValue(
          entry.key.toString(),
          entry.value,
        ),
    };
  }
  if (value is List) return value.map(maskIntegrationData).toList();
  return value;
}

Object? _maskIntegrationValue(String key, Object? value) {
  final normalized = key.toLowerCase().replaceAll(RegExp('[^a-z0-9]'), '');
  if (normalized.contains('password') ||
      normalized.contains('apikey') ||
      normalized.contains('token') ||
      normalized.contains('secret') ||
      normalized == 'authorization' ||
      normalized.contains('credential')) {
    return value == null ? null : '***';
  }
  if (normalized == 'phone' || normalized == 'phonenumber') {
    final text = value?.toString();
    if (text == null || text.isEmpty) return null;
    if (text.length <= 4) return '***';
    return '${text.substring(0, 2)}***${text.substring(text.length - 2)}';
  }
  if (normalized == 'email') {
    final text = value?.toString();
    if (text == null || text.isEmpty) return null;
    final at = text.indexOf('@');
    if (at <= 0) return '***';
    return '${text.substring(0, 1)}***${text.substring(at)}';
  }
  if (normalized == 'birthdate' ||
      normalized == 'dateofbirth' ||
      normalized == 'snils' ||
      normalized == 'inn') {
    return value == null ? null : '***';
  }
  if (value is Map) return maskIntegrationData(value);
  if (value is List) return value.map(maskIntegrationData).toList();
  return value;
}

String integrationPrettyJson(Object? value) {
  if (value == null) return '—';
  const encoder = JsonEncoder.withIndent('  ');
  try {
    return encoder.convert(maskIntegrationData(value));
  } catch (_) {
    return value.toString();
  }
}
