import 'dart:io';

import 'package:flutter/services.dart';

Future<void> exitAppImpl() async {
  if (Platform.isAndroid || Platform.isIOS) {
    try {
      await SystemNavigator.pop();
    } catch (_) {
      exit(0);
    }
  } else {
    exit(0);
  }
}
