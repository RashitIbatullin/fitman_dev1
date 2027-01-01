import 'package:sembast/sembast_memory.dart';

/// Платформа без файловой системы и IndexedDB (теоретический fallback).
Future<Database> openOfflineDatabase() {
  return databaseFactoryMemory.openDatabase('fitman_offline');
}
