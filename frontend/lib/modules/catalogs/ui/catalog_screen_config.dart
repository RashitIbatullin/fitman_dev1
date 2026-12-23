import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Тип поля формы каталога.
enum CatalogFieldKind {
  text,
  multiline,
  integer,
  decimal,
  boolean,
  select,
  multiSelect,
  exerciseList,
  date,
  dateTime,
}

/// Вариант выпадающего списка.
class CatalogOption {
  const CatalogOption(
    this.value,
    this.label, {
    this.repeatQty,
    this.durationExec,
    this.durationRest,
    this.caloriesOut,
    this.caloriesPerMinute,
    this.calorieMultiplier,
  });

  final String value;
  final String label;

  /// Параметры упражнения из шаблона (для выбора в наборе).
  final int? repeatQty;
  final double? durationExec;
  final double? durationRest;
  final double? caloriesOut;

  /// Ставка расхода калорий (ккал/мин) для этого варианта.
  final double? caloriesPerMinute;

  /// Множитель калорий уровня подготовки для этого варианта.
  final double? calorieMultiplier;
}

typedef CatalogOptionsLoader = List<CatalogOption> Function(WidgetRef ref);

/// Открывает карточку значения поля (аналог lookup в XAF).
typedef CatalogLookupAction =
    Future<void> Function(
      BuildContext context,
      WidgetRef ref,
      String value,
      String label,
    );

/// Дополнительный блок под полями карточки каталога.
typedef CatalogDetailsBuilder<T> =
    Widget Function(BuildContext context, WidgetRef ref, T item);

/// Описание поля формы каталога.
class CatalogFieldSpec {
  const CatalogFieldSpec({
    required this.key,
    required this.label,
    this.kind = CatalogFieldKind.text,
    this.required = false,
    this.options,
    this.allowEmpty = false,
    this.hint,
    this.adminOnly = false,
    this.defaultBool = false,
    this.readOnly = false,
    this.calculatedFrom,
    this.rateFrom,
    this.optionRate,
    this.defaultValue,
    this.lookup,
  });

  final String key;
  final String label;
  final CatalogFieldKind kind;
  final bool required;

  /// Загрузчик вариантов для select/multiSelect.
  final CatalogOptionsLoader? options;

  /// Для select: разрешить пустое значение («Не выбрано»).
  final bool allowEmpty;

  final String? hint;

  /// Поле может менять только администратор; остальным оно показывается
  /// только для чтения.
  final bool adminOnly;

  /// Значение boolean-поля при создании, если данных ещё нет.
  final bool defaultBool;

  /// Поле только для чтения во всех режимах (например, автор записи).
  final bool readOnly;

  /// Ключ поля-длительности, от которого автоматически считается значение.
  final String? calculatedFrom;

  /// Ключ поля выбора, значение которого задаёт ставку ккал/мин.
  final String? rateFrom;

  /// Ставка ккал/мин для выбранного значения поля `rateFrom`.
  final double? Function(WidgetRef ref, String? value)? optionRate;

  /// Значение по умолчанию для select-поля при создании записи.
  final String? defaultValue;

  /// Действие кнопки-лупы у select-поля: открыть карточку значения.
  final CatalogLookupAction? lookup;
}

/// Описание экрана каталога для общего каркаса.
class CatalogScreenConfig<T> {
  const CatalogScreenConfig({
    required this.path,
    required this.resource,
    required this.title,
    required this.singular,
    required this.icon,
    required this.provider,
    required this.parse,
    required this.toJson,
    required this.titleOf,
    required this.groupOf,
    required this.metricOf,
    required this.searchTextOf,
    required this.archivedAtOf,
    required this.createdByOf,
    required this.groupLabel,
    required this.fields,
    required this.extraStatLabel,
    required this.extraStatValue,
    this.trainerOwned = false,
    this.listOnly = false,
    this.cloneable = false,
    this.ownerOf,
    this.createTitle,
    this.groupOptions,
    this.groupHint,
    this.detailsBuilder,
    this.viewTitleOf,
  });

  /// Сегмент `/api/catalog/<path>`.
  final String path;

  /// Код сущности в матрице прав (`catalog.*`).
  final String resource;

  final String title;

  /// Название одной записи («Цель тренировки»).
  final String singular;

  final IconData icon;

  final FutureProviderFamily<List<T>, bool> provider;
  final T Function(Map<String, dynamic> json) parse;
  final Map<String, dynamic> Function(T item) toJson;

  final String Function(T item) titleOf;

  /// Раздел/тип для фильтра и строки списка; пустая строка — без раздела.
  final String Function(T item) groupOf;

  /// Ключевой показатель строки (коэффициент, длительность, дата).
  final String Function(T item) metricOf;

  final String Function(T item) searchTextOf;
  final String? Function(T item) archivedAtOf;
  final String? Function(T item) createdByOf;

  final String groupLabel;
  final List<CatalogFieldSpec> fields;

  final String extraStatLabel;
  final String Function(List<T> all) extraStatValue;

  /// Тренер может менять только созданные им записи.
  final bool trainerOwned;

  /// Показывать только список без плашек показателей и фильтров.
  final bool listOnly;

  /// Можно ли клонировать запись (действие в меню строки).
  final bool cloneable;

  /// Владелец/автор записи для отображения и фильтра; пустая строка — нет.
  final String Function(T item)? ownerOf;

  /// Заголовок экрана создания записи; по умолчанию «Создание».
  final String? createTitle;

  /// Варианты для фильтра по разделу из справочника (например, уровни
  /// подготовки). Если не задано, фильтр строится по загруженным записям.
  final List<String> Function(WidgetRef ref)? groupOptions;

  /// Подсказка под фильтром по разделу (значения и влияние параметра).
  final String? groupHint;

  /// Например, связанные слоты в карточке плана тренировок.
  final CatalogDetailsBuilder<T>? detailsBuilder;

  /// Заголовок карточки просмотра; по умолчанию используется [titleOf].
  final String Function(T item)? viewTitleOf;
}
