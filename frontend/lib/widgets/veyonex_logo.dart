import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Логотип ФитСинтез из фирменного набора SVG.
class FitSintezLogo extends StatelessWidget {
  const FitSintezLogo({
    super.key,
    this.height = 48,
    this.inverse = false,
    this.horizontal = true,
  });

  final double height;
  final bool inverse;
  final bool horizontal;

  String get _asset {
    if (horizontal) {
      return inverse
          ? 'assets/images/veyonex-horizontal-icons-inverse.svg'
          : 'assets/images/veyonex-horizontal-icons.svg';
    }
    return inverse
        ? 'assets/images/veyonex-symbol-icons-inverse.svg'
        : 'assets/images/veyonex-symbol-icons.svg';
  }

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      _asset,
      // Приложение — отдельная оболочка в корне репозитория, а логотипы
      // лежат в пакете fitman_app. Для ассетов зависимости Flutter
      // использует префикс packages/<имя пакета>/.
      package: 'fitman_app',
      height: height,
      fit: BoxFit.contain,
      semanticsLabel: 'ФитСинтез',
    );
  }
}
