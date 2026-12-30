import 'package:fitman_backend/config/database.dart';
import 'package:fitman_backend/errors/app_exception.dart';
import 'package:fitman_backend/services/group_sync_service.dart';
import 'package:fitman_common/modules/groups/group_condition.model.dart';
import 'package:test/test.dart';

void main() {
  final service = GroupSyncService(Database());

  group('Условия аналитических групп', () {
    test('объединяет условия по «И» и по «ИЛИ»', () {
      const conditions = [
        GroupCondition(field: 'gender', operator: 'equals', value: 'женский'),
        GroupCondition(field: 'age', operator: 'greater_than', value: '40'),
      ];
      final client = {
        'id': 'client',
        'date_of_birth': DateTime(1990, 1, 1),
        'gender': 'женский',
      };
      final now = DateTime(2026, 1, 1);
      expect(
        service.matchesClient(conditions, client, now: now, logic: 'all'),
        isFalse,
      );
      expect(
        service.matchesClient(conditions, client, now: now, logic: 'any'),
        isTrue,
      );
    });

    test('сравнивает статус оплаты', () {
      const condition = GroupCondition(
        field: 'payment_status',
        operator: 'equals',
        value: 'debt',
      );
      expect(
        service.matchesClient([condition], {'payment_status': 'debt'}),
        isTrue,
      );
      expect(
        service.matchesClient([condition], {'payment_status': 'paid'}),
        isFalse,
      );
    });

    test('ищет клиентов выбранной компании-партнёра', () {
      const condition = GroupCondition(
        field: 'partner_company',
        operator: 'equals',
        value: 'company-id',
      );
      expect(
        service.matchesClient(
          [condition],
          {
            'partner_company_ids': ['company-id', 'other'],
          },
        ),
        isTrue,
      );
      expect(
        service.matchesClient([condition], {'partner_company_ids': []}),
        isFalse,
      );
    });

    test('сравнивает агрегированное число посещений за период', () {
      const condition = GroupCondition(
        field: 'visits_count',
        operator: 'greater_than',
        value: '2',
        periodDays: 30,
      );
      expect(service.matchesClient([condition], {'visits_30': 3}), isTrue);
      expect(service.matchesClient([condition], {'visits_30': 2}), isFalse);
    });

    test('отклоняет неизвестный статус оплаты и период', () {
      expect(
        () => service.validateConditions(const [
          GroupCondition(
            field: 'payment_status',
            operator: 'equals',
            value: 'unknown',
          ),
        ]),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => service.validateConditions(const [
          GroupCondition(
            field: 'visits_count',
            operator: 'equals',
            value: '1',
            periodDays: 0,
          ),
        ]),
        throwsA(isA<ValidationException>()),
      );
      expect(
        () => service.validateConditions(const [
          GroupCondition(field: 'age', operator: 'equals', value: '30'),
        ], logic: 'xor'),
        throwsA(isA<ValidationException>()),
      );
    });
  });
}
