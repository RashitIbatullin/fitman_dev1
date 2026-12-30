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
    'payment_status': {'equals'},
    'partner_company': {'equals'},
    'visits_count': {'equals', 'greater_than', 'less_than'},
  };

  /// Проверяет условия до сохранения группы.
  ///
  /// [logic] — `all` (И) или `any` (ИЛИ).
  void validateConditions(
    List<GroupCondition> conditions, {
    String logic = 'all',
  }) {
    if (logic != 'all' && logic != 'any') {
      throw const ValidationException(
        'Логика объединения условий должна быть «И» или «ИЛИ»',
      );
    }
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
        case 'payment_status':
          if (!const {'paid', 'debt', 'none'}.contains(value)) {
            throw const ValidationException(
              'Статус оплаты должен быть «оплачено», «долг» или «нет оплат»',
            );
          }
        case 'partner_company':
          if (value != 'any' &&
              !RegExp(
                r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-'
                r'[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
              ).hasMatch(value)) {
            throw const ValidationException('Выберите компанию-партнёра');
          }
        case 'visits_count':
          final visits = int.tryParse(value);
          if (visits == null || visits < 0) {
            throw const ValidationException(
              'Количество посещений должно быть неотрицательным целым числом',
            );
          }
          if (condition.periodDays < 1 || condition.periodDays > 3650) {
            throw const ValidationException(
              'Период активности должен быть от 1 до 3650 дней',
            );
          }
      }
    }
  }

  /// Пересчитывает состав всех активных автоматических групп.
  Future<void> syncAnalyticGroups() async {
    appLog.info('Starting analytic group synchronization...');
    try {
      final allGroups = await _db.groups.getAllAnalyticGroups(
        isArchived: false,
      );
      for (final group in allGroups.where((g) => g.isAutoUpdate)) {
        try {
          validateConditions(group.conditions, logic: group.conditionLogic);
          final matchingClientIds = await resolveClients(
            group.conditions,
            logic: group.conditionLogic,
          );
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

  /// Возвращает ID клиентов, подходящих под условия.
  ///
  /// [logic] — `all` (И) или `any` (ИЛИ).
  Future<List<String>> resolveClients(
    List<GroupCondition> conditions, {
    String logic = 'all',
  }) async {
    validateConditions(conditions, logic: logic);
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
          ) AS last_visit_date,
          CASE
            WHEN EXISTS (
              SELECT 1 FROM client_club_cards c
              WHERE c.client_id = u.id
                AND c.archived_at IS NULL
                AND c.status <> 6
                AND c.payment_status = 2
            ) OR EXISTS (
              SELECT 1 FROM service_purchases p
              WHERE p.client_id = u.id
                AND p.archived_at IS NULL
                AND p.status NOT IN (0, 5, 6)
                AND p.payment_status = 2
            ) THEN 'debt'
            WHEN EXISTS (
              SELECT 1 FROM client_club_cards c
              WHERE c.client_id = u.id
                AND c.archived_at IS NULL
                AND c.status <> 6
                AND c.payment_status = 1
            ) OR EXISTS (
              SELECT 1 FROM service_purchases p
              WHERE p.client_id = u.id
                AND p.archived_at IS NULL
                AND p.status NOT IN (0, 5, 6)
                AND p.payment_status = 1
            ) THEN 'paid'
            ELSE 'none'
          END AS payment_status,
          COALESCE(
            (
              SELECT ARRAY_AGG(pcc.partner_company_id::text)
              FROM partner_company_clients pcc
              JOIN partner_companies pc ON pc.id = pcc.partner_company_id
              WHERE pcc.client_id = u.id AND pc.archived_at IS NULL
            ),
            ARRAY[]::text[]
          ) AS partner_company_ids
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
    final visitsByPeriod = await _loadVisitCounts(
      conditions.where((c) => c.field == 'visits_count').toSet(),
      now,
    );
    final matchedIds = <String>[];
    for (final row in results) {
      final map = row.toColumnMap();
      for (final entry in visitsByPeriod.entries) {
        map['visits_${entry.key}'] = entry.value[map['id']] ?? 0;
      }
      final matches = matchesClient(conditions, map, now: now, logic: logic);
      if (matches) {
        matchedIds.add(map['id'] as String);
      }
    }
    return matchedIds;
  }

  /// Проверяет, подходит ли клиент под условия с учётом логики объединения.
  ///
  /// Вынесено отдельно, чтобы правила И/ИЛИ и составные критерии проверялись
  /// без подключения к БД.
  bool matchesClient(
    List<GroupCondition> conditions,
    Map<String, dynamic> client, {
    DateTime? now,
    String logic = 'all',
  }) {
    final moment = now ?? DateTime.now();
    return logic == 'any'
        ? conditions.any((condition) => _matches(condition, client, moment))
        : conditions.every((condition) => _matches(condition, client, moment));
  }

  /// Считает посещения за период по каждому клиенту.
  ///
  /// Учитываются завершённые неархивные занятия: индивидуальные без строки
  /// участника и групповые/индивидуальные со статусом «пришёл» или «пробный».
  Future<Map<int, Map<String, int>>> _loadVisitCounts(
    Iterable<GroupCondition> conditions,
    DateTime now,
  ) async {
    final result = <int, Map<String, int>>{};
    if (conditions.isEmpty) return result;
    final conn = await _db.connection;
    for (final days in {for (final c in conditions) c.periodDays}) {
      final rows = await conn.execute(
        Sql.named('''
          SELECT visits.client_id, COUNT(*)::int
          FROM (
            SELECT l.id, l.client_id, l.start_plan_at
            FROM lessons l
            WHERE l.client_id IS NOT NULL
              AND l.complete = 1
              AND l.archived_at IS NULL
              AND NOT EXISTS (
                SELECT 1 FROM lesson_participants lp
                WHERE lp.lesson_id = l.id
                  AND lp.client_id = l.client_id
              )
            UNION
            SELECT l.id, lp.client_id, l.start_plan_at
            FROM lesson_participants lp
            JOIN lessons l ON l.id = lp.lesson_id
            WHERE lp.status IN (1, 4)
              AND l.complete = 1
              AND l.archived_at IS NULL
          ) visits
          WHERE visits.start_plan_at >= @from
            AND visits.start_plan_at <= @to
          GROUP BY visits.client_id
        '''),
        parameters: {
          'from': now.subtract(Duration(days: days)),
          'to': now,
        },
      );
      result[days] = {
        for (final row in rows) row[0].toString(): (row[1] as num).toInt(),
      };
    }
    return result;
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
        return _compareInt(
          actualDay.compareTo(wantedDay),
          condition.operator,
          0,
        );
      case 'payment_status':
        return client['payment_status']?.toString() == expected;
      case 'partner_company':
        final companies = (client['partner_company_ids'] as List? ?? const [])
            .map((id) => id.toString())
            .toList();
        if (expected == 'any') return companies.isNotEmpty;
        return companies.contains(expected);
      case 'visits_count':
        final wanted = int.tryParse(expected);
        final actual = client['visits_${condition.periodDays}'];
        if (actual is! num || wanted == null) return false;
        return _compareInt(actual.toInt(), condition.operator, wanted);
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
