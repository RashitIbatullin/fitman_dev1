import 'package:fitman_common/fitman_common.dart';

/// Колонка шаблона XLSX и допустимые альтернативные заголовки.
///
/// Альтернативы нужны, чтобы администратор мог загрузить не только наш
/// экспорт, но и подготовленную вручную таблицу с привычными названиями.
class DataExchangeColumnDefinition {
  const DataExchangeColumnDefinition({
    required this.key,
    required this.label,
    this.required = false,
    this.note,
    this.aliases = const <String>[],
  });

  final String key;
  final String label;
  final bool required;
  final String? note;
  final List<String> aliases;

  DataExchangeColumnInfo toInfo() {
    return DataExchangeColumnInfo(
      key: key,
      label: label,
      required: required,
      note: note,
    );
  }
}

/// Описание основной таблицы для файлового обмена.
class DataExchangeEntityDefinition {
  const DataExchangeEntityDefinition({
    required this.code,
    required this.title,
    required this.description,
    required this.columns,
    required this.sheetName,
  });

  final DataExchangeEntityCode code;
  final String title;
  final String description;
  final List<DataExchangeColumnDefinition> columns;
  final String sheetName;

  DataExchangeEntityInfo toInfo() {
    return DataExchangeEntityInfo(
      entity: code,
      title: title,
      description: description,
      columns: [for (final column in columns) column.toInfo()],
    );
  }

  DataExchangeColumnDefinition? columnForHeader(String header) {
    final normalized = normalizeHeader(header);
    if (normalized.isEmpty) return null;
    for (final column in columns) {
      if (normalizeHeader(column.key) == normalized ||
          normalizeHeader(column.label) == normalized) {
        return column;
      }
      for (final alias in column.aliases) {
        if (normalizeHeader(alias) == normalized) return column;
      }
    }
    return null;
  }
}

/// Нормализует заголовок: регистр, пробелы, подчёркивания, дефисы и «ё».
String normalizeHeader(String value) {
  return value
      .trim()
      .toLowerCase()
      .replaceAll('ё', 'е')
      .replaceAll(RegExp(r'[\s_\-./]+'), '');
}

const _employeeColumns = <DataExchangeColumnDefinition>[
  DataExchangeColumnDefinition(
    key: 'id',
    label: 'ID',
    note: 'UUID записи. Для новой записи можно не заполнять.',
    aliases: ['uuid', 'Идентификатор'],
  ),
  DataExchangeColumnDefinition(
    key: 'phone',
    label: 'Телефон',
    required: true,
    note: 'Основной идентификатор. Обязателен для новой записи.',
    aliases: ['Телефон', 'phone_number'],
  ),
  DataExchangeColumnDefinition(
    key: 'email',
    label: 'Email',
    aliases: ['Электронная почта', 'e-mail'],
  ),
  DataExchangeColumnDefinition(
    key: 'last_name',
    label: 'Фамилия',
    required: true,
  ),
  DataExchangeColumnDefinition(
    key: 'first_name',
    label: 'Имя',
    required: true,
  ),
  DataExchangeColumnDefinition(key: 'middle_name', label: 'Отчество'),
  DataExchangeColumnDefinition(
    key: 'gender',
    label: 'Пол',
    note: 'мужской или женский',
  ),
  DataExchangeColumnDefinition(
    key: 'birth_date',
    label: 'Дата рождения',
    note: 'ДД.ММ.ГГГГ',
    aliases: ['Дата рождения', 'date_of_birth'],
  ),
  DataExchangeColumnDefinition(
    key: 'created_at',
    label: 'Дата регистрации',
    note: 'Только для чтения, при импорте не изменяется.',
  ),
  DataExchangeColumnDefinition(
    key: 'archived',
    label: 'Архив',
    note: 'Да/Нет',
    aliases: ['В архиве'],
  ),
  DataExchangeColumnDefinition(key: 'archived_reason', label: 'Причина архивации'),
];

/// Реестр основных таблиц файлового обмена.
///
/// Список сознательно небольшой: клиенты, сотрудники и оборудование.
/// Добавление новой сущности требует описания колонок и обработчика в
/// сервисе, экран и API при этом остаются прежними.
abstract final class DataExchangeCatalog {
  static const List<DataExchangeEntityDefinition> all = [
    DataExchangeEntityDefinition(
      code: DataExchangeEntityCode.clients,
      title: 'Клиенты',
      description:
          'Пользователи с ролью «Клиент». Пароли не экспортируются и не '
          'импортируются. Сопоставление: ID → телефон → email.',
      sheetName: 'Клиенты',
      columns: _employeeColumns,
    ),
    DataExchangeEntityDefinition(
      code: DataExchangeEntityCode.employees,
      title: 'Сотрудники',
      description:
          'Пользователи с рабочими ролями. Роли при импорте только '
          'добавляются и никогда не удаляются. Сопоставление: ID → телефон → email.',
      sheetName: 'Сотрудники',
      columns: [
        ..._employeeColumns,
        DataExchangeColumnDefinition(
          key: 'roles',
          label: 'Роли',
          required: true,
          note: 'Через запятую: admin, manager, trainer, instructor, executor. '
              'Для новой записи обязательны.',
          aliases: ['Роль', 'Должности'],
        ),
      ],
    ),
    DataExchangeEntityDefinition(
      code: DataExchangeEntityCode.equipment,
      title: 'Оборудование',
      description:
          'Экземпляры оборудования. Сопоставление: ID → инвентарный номер. '
          'Тип и помещение ищутся по названию или UUID.',
      sheetName: 'Оборудование',
      columns: [
        DataExchangeColumnDefinition(
          key: 'id',
          label: 'ID',
          note: 'UUID экземпляра оборудования.',
          aliases: ['uuid', 'Идентификатор'],
        ),
        DataExchangeColumnDefinition(
          key: 'inventory_number',
          label: 'Инвентарный номер',
          required: true,
          aliases: ['Инвентарный номер', 'inventoryNumber'],
        ),
        DataExchangeColumnDefinition(
          key: 'type_name',
          label: 'Тип оборудования',
          required: true,
          note: 'Название типа из справочника. Обязательно для новой записи.',
          aliases: ['Тип', 'type', 'typeName'],
        ),
        DataExchangeColumnDefinition(
          key: 'type_id',
          label: 'ID типа',
          note: 'Приоритетнее названия типа.',
          aliases: ['typeId'],
        ),
        DataExchangeColumnDefinition(
          key: 'serial_number',
          label: 'Серийный номер',
          aliases: ['serialNumber'],
        ),
        DataExchangeColumnDefinition(key: 'model', label: 'Модель'),
        DataExchangeColumnDefinition(
          key: 'manufacturer',
          label: 'Производитель',
        ),
        DataExchangeColumnDefinition(
          key: 'room_name',
          label: 'Помещение',
          note: 'Название помещения. При неоднозначности укажите room_id.',
          aliases: ['roomName', 'Зал'],
        ),
        DataExchangeColumnDefinition(
          key: 'room_id',
          label: 'ID помещения',
          aliases: ['roomId'],
        ),
        DataExchangeColumnDefinition(
          key: 'placement_note',
          label: 'Место размещения',
          aliases: ['placementNote'],
        ),
        DataExchangeColumnDefinition(
          key: 'status',
          label: 'Статус',
          note: 'Доступно, В использовании, Забронировано, На ТО, '
              'Неисправно, На складе или английский код.',
          aliases: ['status'],
        ),
        DataExchangeColumnDefinition(
          key: 'condition_rating',
          label: 'Оценка состояния',
          note: 'Целое от 1 до 5',
          aliases: ['conditionRating'],
        ),
        DataExchangeColumnDefinition(
          key: 'condition_notes',
          label: 'Комментарий о состоянии',
          aliases: ['conditionNotes'],
        ),
        DataExchangeColumnDefinition(
          key: 'bookable',
          label: 'Доступно для бронирования',
          note: 'Да/Нет',
        ),
        DataExchangeColumnDefinition(
          key: 'last_maintenance_date',
          label: 'Дата последнего ТО',
          aliases: ['lastMaintenanceDate'],
        ),
        DataExchangeColumnDefinition(
          key: 'next_maintenance_date',
          label: 'Дата следующего ТО',
          aliases: ['nextMaintenanceDate'],
        ),
        DataExchangeColumnDefinition(
          key: 'maintenance_notes',
          label: 'Комментарий по ТО',
          aliases: ['maintenanceNotes'],
        ),
        DataExchangeColumnDefinition(
          key: 'purchase_date',
          label: 'Дата покупки',
          aliases: ['purchaseDate'],
        ),
        DataExchangeColumnDefinition(
          key: 'purchase_price',
          label: 'Цена покупки',
          note: 'Например, 125000.50',
          aliases: ['purchasePrice'],
        ),
        DataExchangeColumnDefinition(key: 'supplier', label: 'Поставщик'),
        DataExchangeColumnDefinition(
          key: 'warranty_months',
          label: 'Гарантия, мес.',
          aliases: ['warrantyMonths'],
        ),
        DataExchangeColumnDefinition(
          key: 'usage_hours',
          label: 'Нагрузка, ч',
          aliases: ['usageHours'],
        ),
        DataExchangeColumnDefinition(
          key: 'last_used_date',
          label: 'Дата последнего использования',
          aliases: ['lastUsedDate'],
        ),
        DataExchangeColumnDefinition(
          key: 'archived',
          label: 'Архив',
          note: 'Да/Нет',
        ),
        DataExchangeColumnDefinition(key: 'archived_reason', label: 'Причина архивации'),
        DataExchangeColumnDefinition(key: 'note', label: 'Примечание'),
      ],
    ),
  ];

  static DataExchangeEntityDefinition byCode(DataExchangeEntityCode code) {
    return all.firstWhere((item) => item.code == code);
  }

  static DataExchangeEntityDefinition? tryParse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toLowerCase();
    for (final entity in all) {
      if (entity.code.name == normalized ||
          entity.code.wire == normalized ||
          entity.title.toLowerCase() == normalized) {
        return entity;
      }
    }
    return null;
  }
}
