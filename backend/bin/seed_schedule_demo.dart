// CLI-сидирование демо-расписания — исключение из правила avoid_print.
// ignore_for_file: avoid_print

import 'dart:io';

import 'package:args/args.dart';
import 'package:fitman_backend/config/app_config.dart';
import 'package:fitman_backend/seeding/schedule_demo_seeder.dart';

/// Наполняет dev-базу расписанием и занятиями для проверки восстановления
/// после снятия закрытий центра и помещения.
///
/// Запуск из каталога backend:
///   dart run bin/seed_schedule_demo.dart
///   dart run bin/seed_schedule_demo.dart --no-reset
Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addFlag(
      'reset',
      help: 'Удалить прошлый демо-набор перед созданием нового.',
      defaultsTo: true,
    )
    ..addFlag('help', abbr: 'h', help: 'Показать справку.', negatable: false);

  final args = parser.parse(arguments);
  if (args['help'] as bool) {
    print('Демо-расписание для проверки восстановления занятий');
    print(parser.usage);
    return;
  }

  AppConfig.instance;
  final seeder = ScheduleDemoSeeder();
  try {
    final summary = await seeder.run(reset: args['reset'] as bool);
    print('');
    print('Готово. Демо-данные для проверки:');
    print('  первое занятие: ${summary['first_lesson_at']}');
    print('  слотов: ${summary['slots']}');
    print('  занятий демо-слотов: ${summary['lessons']}');
    print('  занятий групп: ${summary['group_lessons']}');
    print(
      '  активное закрытие центра, отменено занятий: '
      '${summary['active_center_closure_lessons']}',
    );
    print(
      '  снятое закрытие центра, готово к восстановлению: '
      '${summary['cancelled_center_closure_lessons']}',
    );
    print(
      '  активное закрытие помещения, отменено занятий: '
      '${summary['active_room_closure_lessons']}',
    );
    print(
      '  снятое закрытие с конфликтом: '
      '${summary['conflict_closure_lessons']} (одно время перезанято)',
    );
  } on Object catch (error) {
    stderr.writeln('Ошибка: $error');
    exitCode = 1;
  } finally {
    await seeder.close();
  }
}
