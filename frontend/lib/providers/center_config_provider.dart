import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_service.dart';
import '../utils/center_time.dart';

/// Часовой пояс центра, полученный с бэкенда.
class CenterConfig {
  const CenterConfig({
    required this.timezone,
    this.bufferMinutes = 0,
    this.serverTimeUtc,
    this.updatedAt,
  });

  final String timezone;
  final int bufferMinutes;
  final DateTime? serverTimeUtc;
  final DateTime? updatedAt;

  factory CenterConfig.fromJson(Map<String, dynamic> json) {
    return CenterConfig(
      timezone: (json['timezone'] as String?) ?? CenterTime.fallbackTimezone,
      bufferMinutes: (json['buffer_minutes'] as num?)?.toInt() ?? 0,
      serverTimeUtc: DateTime.tryParse(
        (json['server_time_utc'] as String?) ?? '',
      ),
      updatedAt: DateTime.tryParse((json['updated_at'] as String?) ?? ''),
    );
  }
}

/// Публичный конфиг: загружается до входа и настраивает [CenterTime].
final centerConfigProvider = FutureProvider<CenterConfig>((ref) async {
  final data = await ApiService.getPublicConfig();
  final config = CenterConfig.fromJson(data);
  CenterTime.configure(config.timezone);
  return config;
});

/// Настройки центра для администратора.
final centerSettingsProvider = FutureProvider<CenterConfig>((ref) async {
  final data = await ApiService.getCenterSettings();
  final config = CenterConfig.fromJson(data);
  CenterTime.configure(config.timezone);
  return config;
});
