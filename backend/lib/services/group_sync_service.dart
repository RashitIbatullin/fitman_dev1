import 'package:postgres/postgres.dart';
import '../config/database.dart';
import '../errors/app_exception.dart';
import 'package:fitman_common/modules/groups/group_condition.model.dart';
import 'package:fitman_backend/logging/app_logger.dart';

class GroupSyncService {
  final Database _db;

  GroupSyncService(this._db);

  static const Map<String, Set<String>> _allowedOperators = {
    'age': {'equals', 'greater_than', 'less_than'},
    'gender': {'equals'},
    'subscription_type': {'equals', 'contains'},
    'last_visit_date': {'equals', 'greater_than', 'less_than'},
  };

  /// Проверяет условия до сохранения группы. Условия объединяются по «И».
  void validateConditions(List<GroupCondition> conditions) {
    if (conditions.isEmpty) {
      throw const ValidationException(
        'Для автоматической группы добавьте хотя бы одно условие',
      );
    }
    for (final condition in conditions) {
      final allowed = _allowedOperators[condition.field];
      if (allowed == null) {
        throw ValidationException(
          'Неизвестное поле условия: ${condition.field}',
        );
      }
      if (!allowed.contains(condition.operator)) {
        throw ValidationException(
          'Недопустимый оператор для поля ${condition.field}',
        );
      }
      final value = condition.value.trim();
      if (value.isEmpty) {
        throw const ValidationException('Заполните значение условия');
      }
      switch (condition.field) {
        case 'age':
          final age = int.tryParse(value);
          if (age == null || age < 0 || age > 150) {
            throw const ValidationException(
              'Возраст должен быть целым числом от 0 до 150',
            );
          }
        case 'gender':
          if (_normalizeGender(value) == null) {
            throw const ValidationException(
              'Пол должен быть «мужской» или «женский»',
            );
          }
        case 'last_visit_date':
          if (DateTime.tryParse(value) == null) {
            throw const ValidationException('Укажите корректную дату визита');
          }
        case 'subscription_type':
          if (value.isEmpty) {
            throw const ValidationException('Укажите тип абонемента');
          }
      }
    }
  }

  /// Пересчитывает состав всех активных автоматических групп.
  Future<void> syncAnalyticGroups() async {
    appLog.info('Starting analytic group synchronization...');
    try {
      final allGroups = await _db.groups.getAllAnalyticGroups(isArchived: false);
      for (final group in allGroups.where((g) => g.isAutoUpdate)) {
        try {
          validateConditions(group.conditions);
          final matchingClientIds = await resolveClients(group.conditions);
          if (matchingClientIds.isEmpty) {
            appLog.info(
              'Analytic group has no matching clients, skipped: ${group.id}',
            );
            continue;
          }
          final updatedGroup = group.copyWith(
            clientIds: matchingClientIds,
            lastUpdatedAt: DateTime.now(),
          );
          await _db.groups.updateAnalyticGroup(
            updatedGroup,
            group.updatedBy ?? group.createdBy,
          );
          appLog.info(
            'Analytic group updated: ${group.id}, members: '
            '${matchingClientIds.length}',
          );
        } catch (error, stackTrace) {
          appLog.error(
            'Error while updating analytic group ${group.id}',
            error: error,
            stackTrace: stackTrace,
          );
        }
      }
      appLog.info('Analytic group synchronization completed.');
    } catch (error, stackTrace) {
      appLog.error(
        'Error during analytic group synchronization',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Возвращает ID клиентов, подходящих под все условия (логическое «И»).
  Future<List<String>> resolveClients(List<GroupCondition> conditions) async {
    validateConditions(conditions);
    final conn = await _db.connection;
    final results = await conn.execute(
      Sql.named('''
        SELECT
          u.id,
          u.date_of_birth,
          u.gender,
          (
            SELECT c.tariff_name
            FROM client_club_cards c
            WHERE c.client_id = u.id AND c.archived_at IS NULL
            ORDER BY c.purchase_date DESC, c.created_at DESC
            LIMIT 1
          ) AS subscription_type,
          (
            SELECT MAX(l.start_plan_at)
            FROM lessons l
            WHERE l.client_id = u.id
              AND l.archived_at IS NULL
              AND l.complete = 1
          ) AS last_visit_date
        FROM users u
        WHERE u.archived_at IS NULL
          AND EXISTS (
            SELECT 1
            FROM user_roles ur
            JOIN roles r ON r.id = ur.role_id
            WHERE ur.user_id = u.id AND r.name = 'client'
          )
        ORDER BY u.id
      '''),
    );

    final now = DateTime.now();
    final matchedIds = <String>[];
    for (final row in results) {
      final map = row.toColumnMap();
      if (conditions.every((condition) => _matches(condition, map, now))) {
        matchedIds.add(map['id'] as String);
      }
    }
    return matchedIds;
  }

  bool _matches(
    GroupCondition condition,
    Map<String, dynamic> client,
    DateTime now,
  ) {
    final expected = condition.value.trim();
    switch (condition.field) {
      case 'age':
        final birth = _asDateTime(client['date_of_birth']);
        final expectedAge = int.tryParse(expected);
        if (birth == null || expectedAge == null) return false;
        final age = _ageAt(birth, now);
        return _compareInt(age, condition.operator, expectedAge);
      case 'gender':
        final actual = _normalizeGender(client['gender']?.toString());
        final wanted = _normalizeGender(expected);
        return actual != null && wanted != null && actual == wanted;
      case 'subscription_type':
        final actual = client['subscription_type']?.toString().toLowerCase();
        if (actual == null) return false;
        final wanted = expected.toLowerCase();
        if (condition.operator == 'equals') return actual == wanted;
        return actual.contains(wanted);
      case 'last_visit_date':
        final visit = _asDateTime(client['last_visit_date']);
        final wanted = DateTime.tryParse(expected);
        if (visit == null || wanted == null) return false;
        final actualDay = DateTime(visit.year, visit.month, visit.day);
        final wantedDay = DateTime(wanted.year, wanted.month, wanted.day);
        return _compareInt(actualDay.compareTo(wantedDay), condition.operator, 0);
    }
    return false;
  }

  bool _compareInt(int actual, String operator, int expected) {
    switch (operator) {
      case 'equals':
        return actual == expected;
      case 'greater_than':
        return actual > expected;
      case 'less_than':
        return actual < expected;
    }
    return false;
  }

  String? _normalizeGender(String? value) {
    switch (value?.trim().toLowerCase()) {
      case 'мужской':
      case 'male':
      case '0':
        return 'мужской';
      case 'женский':
      case 'female':
      case '1':
        return 'женский';
    }
    return null;
  }

  DateTime? _asDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }

  int _ageAt(DateTime birth, DateTime now) {
    var age = now.year - birth.year;
    if (now.month < birth.month ||
        (now.month == birth.month && now.day < birth.day)) {
      age--;
    }
    return age;
  }

}
