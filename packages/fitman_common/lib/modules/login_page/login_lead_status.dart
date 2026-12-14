/// Статус заявки на пробное занятие.
///
/// Коды — единый контракт backend и frontend. Старые значения 0/1
/// сохраняют смысл: 0 — новая, 1 — связались (ранее «обработана»).
enum LoginLeadStatus {
  newLead(0, 'new'),
  contacted(1, 'contacted'),
  trialBooked(2, 'trial_booked'),
  attended(3, 'attended'),
  purchased(4, 'purchased'),
  refused(5, 'refused');

  const LoginLeadStatus(this.value, this.code);

  /// Числовой код в `login_leads.status`.
  final int value;

  /// Строковый код для API, истории и уведомлений.
  final String code;

  /// Финальные статусы: работу по заявке считаем завершённой.
  bool get isFinal => this == purchased || this == refused;

  static LoginLeadStatus fromValue(int value) {
    return LoginLeadStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => LoginLeadStatus.newLead,
    );
  }

  static LoginLeadStatus fromCode(String code) {
    return LoginLeadStatus.values.firstWhere(
      (status) => status.code == code,
      orElse: () => LoginLeadStatus.newLead,
    );
  }
}

/// Тип события в истории заявки.
enum LoginLeadEventType {
  created('created'),
  statusChanged('status_changed'),
  assigneeChanged('assignee_changed'),
  comment('comment'),
  contactScheduled('contact_scheduled'),
  trialBooked('trial_booked'),
  converted('converted'),
  processed('processed');

  const LoginLeadEventType(this.code);

  final String code;

  static LoginLeadEventType fromCode(String code) {
    return LoginLeadEventType.values.firstWhere(
      (type) => type.code == code,
      orElse: () => LoginLeadEventType.comment,
    );
  }
}
