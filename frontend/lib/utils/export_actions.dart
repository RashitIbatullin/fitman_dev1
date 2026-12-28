import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'export_file_format.dart';

/// Системный диалог «Открыть / Поделиться» для уже сформированного файла.
Future<void> shareExportedFile({
  required BuildContext context,
  required Uint8List bytes,
  required ExportFileFormat format,
  required String fileName,
  required String title,
}) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin = box != null && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: format.mimeType, name: fileName)],
      fileNameOverrides: [fileName],
      title: title,
      sharePositionOrigin: origin,
    ),
  );
}

/// Уведомление после сохранения файла с действием «Открыть / Поделиться».
void showExportSavedSnackBar({
  required BuildContext context,
  required String formatLabel,
  required VoidCallback onShare,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      duration: const Duration(seconds: 15),
      content: Text('Файл $formatLabel сохранён'),
      action: SnackBarAction(label: 'Открыть / Поделиться', onPressed: onShare),
    ),
  );
}
