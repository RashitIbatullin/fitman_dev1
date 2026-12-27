/// Общий справочник русских подписей сущностей и полей.
///
/// Используется аудитом и, в будущем, кнопкой «Инфо» на карточках:
/// техническое имя поля + русская подпись. Источник — код, пока в БД
/// нет полноценных `COMMENT ON COLUMN`.
abstract final class EntityLabels {
  static const Map<String, String> tableLabels = {
    'users': 'пользователи',
    'user_roles': 'роли пользователей',
    'user_settings': 'настройки пользователей',
    'client_profiles': 'профили клиентов',
    'employee_profiles': 'профили сотрудников',
    'client_schedule_preferences': 'предпочтения клиентов по времени',
    'calorie_tracking_entries': 'записи учёта калорий',
    'roles': 'роли',
    'rooms': 'помещения',
    'room_zones': 'зоны помещений',
    'buildings': 'здания',
    'room_schedules': 'расписания помещений',
    'work_schedules': 'расписание работы центра',
    'equipment_items': 'оборудование',
    'equipment_types': 'типы оборудования',
    'equipment_bookings': 'брони оборудования',
    'equipment_maintenance_history': 'заявки ТО оборудования',
    'training_groups': 'группы тренировок',
    'training_group_members': 'участники групп',
    'training_group_member_movements': 'перемещения клиентов между группами',
    'group_announcements': 'объявления групп',
    'support_staff': 'вспомогательный персонал',
    'services': 'услуги',
    'service_purchases': 'оформленные услуги',
    'service_usages': 'списания услуг',
    'service_freezes': 'заморозки услуг',
    'service_refunds': 'возвраты услуг',
    'purchase_participants': 'участники покупок',
    'purchase_quota_periods': 'периоды квот',
    'appointments': 'записи на услуги',
    'visits': 'посещения',
    'medical_clearances': 'медицинские допуски',
    'payments': 'оплаты',
    'personal_cards': 'персональные карты',
    'card_scans': 'предъявления карт',
    'training_slots': 'слоты расписания',
    'schedule_slots': 'повторяемость слотов',
    'lessons': 'занятия',
    'lesson_participants': 'участники занятий',
    'lesson_events': 'события занятий',
    'center_closures': 'закрытия центра',
    'room_closures': 'закрытия помещений',
    'specializations': 'специализации',
    'employee_specializations': 'специализации сотрудников',
    'role_permissions': 'права ролей',
    'user_permission_overrides': 'личные права пользователей',
  };

  static const Map<String, String> _commonFieldLabels = {
    'id': 'Идентификатор',
    'name': 'Название',
    'description': 'Описание',
    'code': 'Код',
    'status': 'Статус',
    'company_id': 'Компания',
    'created_at': 'Дата создания',
    'created_by': 'Кто создал',
    'updated_at': 'Дата изменения',
    'updated_by': 'Кто изменил',
    'archived_at': 'Дата архивации',
    'archived_by': 'Кто архивировал',
    'archived_reason': 'Причина архивации',
    'is_active': 'Активна',
  };

  static const Map<String, Map<String, String>> fieldLabels = {
    'users': {
      'email': 'Email',
      'phone': 'Телефон',
      'first_name': 'Имя',
      'last_name': 'Фамилия',
      'middle_name': 'Отчество',
      'photo_url': 'Фото',
      'gender': 'Пол',
      'date_of_birth': 'Дата рождения',
      'send_notification': 'Уведомления',
      'hour_notification': 'Час уведомления',
      'password_hash': 'Пароль',
      'roles': 'Роли',
    },
    'client_profiles': {
      'user_id': 'Клиент',
      'goal_training_id': 'Цель тренировок',
      'level_training_id': 'Уровень подготовки',
      'track_calories': 'Учёт калорий',
      'coeff_activity': 'Коэффициент активности',
    },
    'calorie_tracking_entries': {
      'user_id': 'Клиент',
      'lesson_id': 'Занятие',
      'date': 'Дата',
      'training': 'Тренировка',
      'consumed': 'Потреблено, ккал',
      'burned': 'Затрачено, ккал',
      'balance': 'Баланс, ккал',
      'archived_reason': 'Примечание',
    },
    'employee_profiles': {
      'user_id': 'Сотрудник',
      'specialization': 'Специализация',
      'work_experience': 'Опыт работы',
      'can_maintain_equipment': 'Может обслуживать оборудование',
      'qualification_level': 'Уровень квалификации',
    },
    'user_settings': {
      'user_id': 'Пользователь',
      'send_notifications': 'Уведомления',
      'hour_notification': 'Час уведомления',
    },
    'user_roles': {
      'user_id': 'Пользователь',
      'roles': 'Роли',
    },
    'roles': {
      'name': 'Название',
      'title': 'Подпись',
      'icon': 'Иконка',
    },
    'rooms': {
      'building_id': 'Здание',
      'type': 'Тип помещения',
      'floor': 'Этаж',
      'capacity': 'Вместимость',
      'area': 'Площадь',
      'max_parallel_lessons': 'Одновременных занятий',
      'max_occupancy_percent': 'Заполнение, %',
      'area_per_person': 'Площадь на человека',
      'is_active': 'Активно',
    },
    'room_zones': {
      'room_id': 'Помещение',
      'zone_type': 'Тип зоны',
      'capacity': 'Вместимость',
      'area': 'Площадь',
      'noise_level': 'Уровень шума',
    },
    'equipment_items': {
      'inventory_number': 'Инвентарный номер',
      'type_id': 'Тип оборудования',
      'room_id': 'Помещение',
      'serial_number': 'Серийный номер',
      'model': 'Модель',
      'manufacturer': 'Производитель',
      'status': 'Статус',
      'purchase_date': 'Дата покупки',
      'warranty_until': 'Гарантия до',
      'condition_rating': 'Состояние',
    },
    'equipment_types': {
      'category': 'Категория',
      'schematic_icon': 'Схематичная иконка',
      'weight_range': 'Диапазон веса',
      'dimensions': 'Габариты',
    },
    'training_groups': {
      'training_group_type_id': 'Тип группы',
      'primary_trainer_id': 'Основной тренер',
      'primary_instructor_id': 'Основной инструктор',
      'responsible_manager_id': 'Ответственный менеджер',
      'max_participants': 'Максимум участников',
    },
    'support_staff': {
      'first_name': 'Имя',
      'last_name': 'Фамилия',
      'employment_type': 'Тип занятости',
      'category': 'Категория',
      'can_maintain_equipment': 'Может обслуживать оборудование',
      'company_name': 'Компания',
      'contract_number': 'Номер договора',
      'contract_expiry_date': 'Договор действует до',
    },
    'services': {
      'service_type_id': 'Тип услуги',
      'base_price': 'Базовая цена',
      'currency': 'Валюта',
      'duration_days': 'Срок действия, дней',
      'usage_limit_mode': 'Режим ограничения',
      'max_uses': 'Лимит использований',
      'quota_period': 'Период квоты',
      'quota_limit': 'Лимит квоты',
      'duration_minutes': 'Длительность, минут',
      'activation_required': 'Требует активации',
      'allow_stacking': 'Разрешить несколько покупок',
      'grants_access': 'Даёт право доступа',
      'is_active': 'Доступна для продажи',
      'executor_specialization_id': 'Специализация исполнителя',
      'max_visits_per_day': 'Максимум посещений в день',
    },
    'service_purchases': {
      'client_id': 'Клиент',
      'service_id': 'Услуга',
      'purchase_id': 'Покупка',
      'sold_by': 'Кто оформил',
      'purchase_price': 'Цена покупки',
      'discount_percent': 'Скидка, %',
      'discount_amount': 'Скидка, сумма',
      'final_price': 'Итоговая цена',
      'payment_status': 'Статус оплаты',
      'payment_source': 'Источник оплаты',
      'purchase_date': 'Дата оформления',
      'activation_date': 'Дата активации',
      'expiry_date': 'Срок действия',
      'actual_expiry_date': 'Фактический срок',
      'total_uses': 'Всего использований',
      'used_uses': 'Использовано',
    },
    'service_usages': {
      'purchase_id': 'Покупка',
      'client_id': 'Клиент',
      'lesson_id': 'Занятие',
      'visit_id': 'Посещение',
      'status': 'Статус',
      'consumed_at': 'Дата списания',
      'consumed_by': 'Кто списал',
    },
    'purchase_participants': {
      'purchase_id': 'Покупка',
      'client_id': 'Клиент',
      'role': 'Роль участника',
    },
    'purchase_quota_periods': {
      'purchase_id': 'Покупка',
      'period_start': 'Начало периода',
      'period_end': 'Конец периода',
      'quota_limit': 'Лимит квоты',
      'quota_used': 'Использовано квоты',
    },
    'appointments': {
      'client_id': 'Клиент',
      'service_id': 'Услуга',
      'purchase_id': 'Покупка',
      'executor_id': 'Исполнитель',
      'start_at': 'Начало',
      'duration_minutes': 'Длительность, минут',
      'service_description': 'Описание услуги',
      'note': 'Примечание',
      'skip_party': 'Сторона пропуска',
      'skip_reason': 'Причина пропуска',
      'visit_id': 'Посещение',
    },
    'visits': {
      'client_id': 'Клиент',
      'started_at': 'Начало',
      'finished_at': 'Окончание',
      'service_name': 'Услуга',
      'appointment_id': 'Запись',
      'purchase_id': 'Покупка',
      'payment_status': 'Статус оплаты',
      'amount': 'Сумма',
    },
  };

  /// Поля-ссылки на пользователя: их UUID можно заменить на ФИО.
  static const Set<String> userReferenceFields = {
    'user_id',
    'employee_id',
    'client_id',
    'executor_id',
    'trainer_id',
    'instructor_id',
    'manager_id',
    'primary_trainer_id',
    'primary_instructor_id',
    'responsible_manager_id',
    'created_by',
    'updated_by',
    'archived_by',
    'changed_by',
    'sold_by',
    'consumed_by',
    'approved_by',
    'issued_by',
    'revoked_by',
    'registered_by',
  };

  static bool isUserReferenceField(String fieldName) {
    return userReferenceFields.contains(fieldName);
  }

  /// Подпись таблицы: `users (пользователи)`.
  static String table(String tableName) {
    final russian = tableLabels[tableName];
    return russian == null ? tableName : '$tableName ($russian)';
  }

  /// Русская подпись поля; если её нет — технический ключ.
  static String field(String tableName, String fieldName) {
    return fieldLabels[tableName]?[fieldName] ??
        _commonFieldLabels[fieldName] ??
        fieldName;
  }

  /// Все известные поля таблицы — для будущего окна «Инфо».
  static Map<String, String> fieldsFor(String tableName) {
    return fieldLabels[tableName] ?? const {};
  }
}
