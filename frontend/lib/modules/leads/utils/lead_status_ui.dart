import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';

/// Подписи и цвета статусов заявки — только во frontend.
String leadStatusLabel(LoginLeadStatus status) => switch (status) {
  LoginLeadStatus.newLead => 'Новая',
  LoginLeadStatus.contacted => 'Связались',
  LoginLeadStatus.trialBooked => 'Записан на пробное',
  LoginLeadStatus.attended => 'Пришёл',
  LoginLeadStatus.purchased => 'Купил',
  LoginLeadStatus.refused => 'Отказ',
};

Color leadStatusColor(LoginLeadStatus status) => switch (status) {
  LoginLeadStatus.newLead => Colors.blue,
  LoginLeadStatus.contacted => Colors.orange,
  LoginLeadStatus.trialBooked => Colors.purple,
  LoginLeadStatus.attended => Colors.teal,
  LoginLeadStatus.purchased => Colors.green,
  LoginLeadStatus.refused => Colors.red,
};

IconData leadStatusIcon(LoginLeadStatus status) => switch (status) {
  LoginLeadStatus.newLead => Icons.fiber_new_outlined,
  LoginLeadStatus.contacted => Icons.phone_in_talk_outlined,
  LoginLeadStatus.trialBooked => Icons.event_available_outlined,
  LoginLeadStatus.attended => Icons.directions_walk,
  LoginLeadStatus.purchased => Icons.workspace_premium_outlined,
  LoginLeadStatus.refused => Icons.block,
};

String leadEventLabel(LoginLeadEventType type) => switch (type) {
  LoginLeadEventType.created => 'Заявка создана',
  LoginLeadEventType.statusChanged => 'Смена статуса',
  LoginLeadEventType.assigneeChanged => 'Ответственный',
  LoginLeadEventType.comment => 'Комментарий',
  LoginLeadEventType.contactScheduled => 'Следующий контакт',
  LoginLeadEventType.trialBooked => 'Запись на пробное',
  LoginLeadEventType.converted => 'Конверсия в клиента',
  LoginLeadEventType.processed => 'Обработана',
};

IconData leadEventIcon(LoginLeadEventType type) => switch (type) {
  LoginLeadEventType.created => Icons.person_add_alt_1_outlined,
  LoginLeadEventType.statusChanged => Icons.swap_horiz,
  LoginLeadEventType.assigneeChanged => Icons.assignment_ind_outlined,
  LoginLeadEventType.comment => Icons.chat_bubble_outline,
  LoginLeadEventType.contactScheduled => Icons.schedule_outlined,
  LoginLeadEventType.trialBooked => Icons.event_available_outlined,
  LoginLeadEventType.converted => Icons.badge_outlined,
  LoginLeadEventType.processed => Icons.check_circle_outline,
};
