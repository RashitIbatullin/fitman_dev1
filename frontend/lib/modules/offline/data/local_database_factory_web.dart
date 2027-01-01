import 'package:sembast_web/sembast_web.dart';

/// Web: IndexedDB. Офлайн-режим на web деградирует до кэша браузера;
/// локальные напоминания и FCM-токены на web не используются.
Future<Database> openOfflineDatabase() {
  return databaseFactoryWeb.openDatabase('fitman_offline');
}
