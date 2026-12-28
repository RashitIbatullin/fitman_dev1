import 'package:flutter/services.dart';

/// Шрифт PDF из ассетов приложения или пакета `fitman_app`.
///
/// Корневой runner подключает `fitman_app` как пакет, поэтому у него
/// ассеты лежат по пути `packages/fitman_app/...`; самостоятельный
/// фронтенд и тесты используют обычный путь `assets/...`.
Future<ByteData> loadAppPdfFont(String fileName) async {
  try {
    return await rootBundle.load('packages/fitman_app/assets/fonts/$fileName');
  } catch (_) {
    return rootBundle.load('assets/fonts/$fileName');
  }
}
