import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

/// Мобильные и desktop-платформы: файл Sembast в приватном каталоге
/// приложения. Это не шифрует БД целиком; политика ПДн и очистки описана
/// в docs/offline-mode.md.
Future<Database> openOfflineDatabase() async {
  final directory = await getApplicationDocumentsDirectory();
  final path = '${directory.path}${Platform.pathSeparator}fitman_offline.db';
  return databaseFactoryIo.openDatabase(path);
}
