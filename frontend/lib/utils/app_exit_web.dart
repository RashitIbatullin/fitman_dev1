import 'package:flutter/services.dart';

Future<void> exitAppImpl() async {
  // Браузер может не разрешить закрыть вкладку без действия пользователя;
  // в этом случае остаётся сообщение «Попытки исчерпаны».
  try {
    await SystemNavigator.pop();
  } catch (_) {
    // На web метод может быть не поддержан — не роняем приложение.
  }
}
