import 'dart:convert';
import 'dart:typed_data';

import 'package:fitman_common/fitman_common.dart';

import 'base_api.dart';

/// API файлового импорта и экспорта основных таблиц.
class DataExchangeApiService extends BaseApiService {
  DataExchangeApiService({super.client});

  Future<List<DataExchangeEntityInfo>> getEntities() async {
    final data = await get('/api/data-exchange/entities') as Map;
    return (data['items'] as List<dynamic>? ?? const [])
        .map(
          (item) => DataExchangeEntityInfo.fromJson(
            (item as Map).map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .toList();
  }

  Future<Uint8List> exportXlsx(DataExchangeEntityCode entity) async {
    final response = await client.get(
      Uri.parse('${BaseApiService.baseUrl}/api/data-exchange/export')
          .replace(queryParameters: {'entity': entity.wire}),
      headers: BaseApiService.headers,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Не удалось экспортировать данные';
      try {
        final decoded = jsonDecode(response.body) as Map;
        final error = decoded['error'];
        if (error is Map && error['message'] != null) {
          message = error['message'].toString();
        }
      } catch (_) {
        // Оставляем общее сообщение.
      }
      throw ApiException(message, statusCode: response.statusCode);
    }
    return response.bodyBytes;
  }

  Future<DataExchangeImportResult> importXlsx({
    required DataExchangeEntityCode entity,
    required Uint8List bytes,
    required String fileName,
    required bool dryRun,
  }) async {
    final data = await post(
      '/api/data-exchange/import',
      body: {
        'entity': entity.wire,
        'fileName': fileName,
        'contentBase64': base64Encode(bytes),
        'dryRun': dryRun,
      },
    );
    return DataExchangeImportResult.fromJson(
      (data as Map).map((key, value) => MapEntry(key.toString(), value)),
    );
  }
}
