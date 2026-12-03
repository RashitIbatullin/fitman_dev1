import 'package:fitman_app/utils/center_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('время показывается в поясе центра, а не устройства', () {
    CenterTime.configure('Asia/Yekaterinburg');
    final instant = DateTime.utc(2026, 12, 3, 14, 0);

    expect(
      CenterTime.format(instant, 'yyyy-MM-dd HH:mm'),
      '2026-12-03 19:00',
    );
  });

  test('смена пояса меняет отображение того же момента', () {
    final instant = DateTime.utc(2026, 12, 3, 14, 0);
    CenterTime.configure('Europe/Moscow');

    expect(CenterTime.format(instant, 'HH:mm'), '17:00');
  });

  test('граница суток считается в поясе центра', () {
    CenterTime.configure('Asia/Yekaterinburg');
    final instant = DateTime.utc(2026, 12, 3, 20, 0);

    expect(CenterTime.format(instant, 'dd.MM.yyyy HH:mm'), '04.12.2026 01:00');
  });

  test('список зон IANA доступен для настроек', () {
    expect(CenterTime.availableTimezones, contains('Asia/Yekaterinburg'));
    expect(CenterTime.availableTimezones, contains('Europe/Moscow'));
  });
}
