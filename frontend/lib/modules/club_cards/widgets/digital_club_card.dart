import 'dart:async';

import 'package:barcode_widget/barcode_widget.dart';
import 'package:fitman_common/fitman_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../theme/app_colors.dart';
import '../../../widgets/veyonex_logo.dart';
import '../providers/club_card_providers.dart';
import '../utils/club_card_ui.dart';

/// Цифровая клубная карта: лицевая сторона и оборот с QR.
///
/// Переворачивается нажатием. QR перевыпускается раз в несколько минут,
/// а также после действий с картой — экран карточки инвалидирует провайдер.
class DigitalClubCard extends ConsumerStatefulWidget {
  const DigitalClubCard({super.key, required this.card, required this.isOwn});

  final ClientClubCard card;
  final bool isOwn;

  @override
  ConsumerState<DigitalClubCard> createState() => _DigitalClubCardState();
}

class _DigitalClubCardState extends ConsumerState<DigitalClubCard> {
  bool _showBack = false;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(
      const Duration(minutes: 4),
      (_) => _refreshQr(),
    );
  }

  @override
  void didUpdateWidget(covariant DigitalClubCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.card.id != widget.card.id) {
      _showBack = false;
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _refreshQr() {
    if (!mounted) return;
    if (widget.isOwn) {
      ref.invalidate(myClubCardQrProvider(widget.card.id));
    } else {
      ref.invalidate(staffClubCardQrProvider(widget.card.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final qrAsync = widget.isOwn
        ? ref.watch(myClubCardQrProvider(widget.card.id))
        : ref.watch(staffClubCardQrProvider(widget.card.id));
    final scheme = Theme.of(context).colorScheme;
    final palette = _ClubCardPalette.resolve(scheme, widget.card);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: AspectRatio(
          aspectRatio: 1.58,
          child: GestureDetector(
            onTap: () => setState(() => _showBack = !_showBack),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              transitionBuilder: (child, animation) {
                return AnimatedBuilder(
                  animation: animation,
                  builder: (context, child) {
                    final angle = (1 - animation.value) * 1.2;
                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.001)
                        ..rotateY(angle),
                      child: child,
                    );
                  },
                  child: child,
                );
              },
              child: _showBack
                  ? KeyedSubtree(
                      key: const ValueKey('club-card-back'),
                      child: _buildBack(context, palette, qrAsync),
                    )
                  : KeyedSubtree(
                      key: const ValueKey('club-card-front'),
                      child: _buildFront(context, palette),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFront(BuildContext context, _ClubCardPalette palette) {
    final scheme = Theme.of(context).colorScheme;
    final card = widget.card;
    final statusColor = clubCardStatusColor(card.status);
    return Container(
      decoration: BoxDecoration(
        gradient: palette.gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 200;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    FitSintezLogo(
                      height: compact ? 22 : 28,
                      inverse: palette.logoInverse,
                    ),
                    const Spacer(),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      clubCardStatusLabel(card.status),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: palette.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  'КЛУБНАЯ КАРТА',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.mutedForeground,
                    letterSpacing: 2,
                  ),
                ),
                SizedBox(height: compact ? 2 : 4),
                Text(
                  card.tariffName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (compact
                              ? Theme.of(context).textTheme.titleLarge
                              : Theme.of(context).textTheme.headlineSmall)
                          ?.copyWith(
                            color: palette.foreground,
                            fontWeight: FontWeight.w800,
                          ),
                ),
                const SizedBox(height: 2),
                Text(
                  card.clientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (compact
                              ? Theme.of(context).textTheme.bodyLarge
                              : Theme.of(context).textTheme.titleMedium)
                          ?.copyWith(
                            color: palette.foreground.withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                          ),
                ),
                const Spacer(),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '№ ${card.cardNumber}',
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: palette.foreground,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            clubCardExpiryLabel(card),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: palette.mutedForeground),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.flip, color: palette.mutedForeground, size: 20),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBack(
    BuildContext context,
    _ClubCardPalette palette,
    AsyncValue<ClubCardQrToken> qrAsync,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final card = widget.card;
    return Container(
      decoration: BoxDecoration(
        gradient: palette.gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compactBack = constraints.maxHeight < 220;
            return Column(
              children: [
                Row(
                  children: [
                    FitSintezLogo(
                      height: compactBack ? 18 : 20,
                      inverse: palette.logoInverse,
                    ),
                    const Spacer(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Проход по карте',
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: palette.mutedForeground),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.flip,
                          size: compactBack ? 14 : 16,
                          color: palette.mutedForeground,
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: compactBack ? 4 : 8),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, qrConstraints) {
                      final qrSize = qrConstraints.maxHeight.clamp(64.0, 140.0);
                      return qrAsync.when(
                        loading: () => Center(
                          child: CircularProgressIndicator(
                            color: palette.foreground,
                          ),
                        ),
                        error: (error, stackTrace) => Center(
                          child: Text(
                            'QR временно недоступен: $error',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: palette.foreground),
                          ),
                        ),
                        data: (qr) {
                          if (!qr.accessAllowed) {
                            return Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lock_outline,
                                    color: palette.foreground,
                                    size: 42,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    qr.accessReason.isEmpty
                                        ? 'Проход по карте запрещён'
                                        : qr.accessReason,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: palette.foreground,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          final showExpiry = qrConstraints.maxHeight >= 82;
                          final reasonMaxLines = compactBack ? 2 : 3;
                          return Row(
                            children: [
                              Container(
                                width: qrSize,
                                height: qrSize,
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: scheme.surface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: QrImageView(
                                  data: qr.token,
                                  version: QrVersions.auto,
                                  backgroundColor: scheme.surface,
                                  eyeStyle: QrEyeStyle(
                                    eyeShape: QrEyeShape.square,
                                    color: scheme.onSurface,
                                  ),
                                  dataModuleStyle: QrDataModuleStyle(
                                    dataModuleShape: QrDataModuleShape.square,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.check_circle_outline,
                                      color: palette.foreground,
                                      size: 22,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      qr.accessReason.isEmpty
                                          ? 'Доступ разрешён'
                                          : qr.accessReason,
                                      maxLines: reasonMaxLines,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: palette.foreground),
                                    ),
                                    if (showExpiry) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        'QR действует до '
                                        '${formatClubCardTime(qr.expiresAt)}',
                                        maxLines: 2,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: palette.mutedForeground,
                                            ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      );
                    },
                  ),
                ),
                SizedBox(height: compactBack ? 4 : 6),
                _CardBarcode(
                  code: card.cardNumber,
                  scheme: scheme,
                  compact: compactBack,
                ),
                if (!compactBack) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Нажмите на карту, чтобы вернуться',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: palette.mutedForeground,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Штрих-код Code 128 с номером карты на белой подложке.
///
/// Дублирует номер для персонала и ручного сканирования; защищённым
/// проходом остаётся QR. Подложка берётся из темы, чтобы штрих-код
/// читался на любом фоне карты и в тёмной теме.
class _CardBarcode extends StatelessWidget {
  const _CardBarcode({
    required this.code,
    required this.scheme,
    required this.compact,
  });

  final String code;
  final ColorScheme scheme;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: SizedBox(
        height: compact ? 30 : 38,
        child: BarcodeWidget(
          barcode: Barcode.code128(),
          data: code,
          height: compact ? 30 : 38,
          color: scheme.onSurface,
          backgroundColor: scheme.surface,
          padding: EdgeInsets.zero,
          drawText: true,
          textPadding: 1,
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Палитра лицевой и оборотной сторон цифровой карты.
///
/// Безлимитный формат сохраняет прежний тёмный градиент темы. Остальные
/// форматы получают один из светлых фирменных градиентов по названию
/// тарифа, поэтому разные форматы визуально различаются. Текст и логотип
/// на светлом фоне меняются на тёмный вариант.
class _ClubCardPalette {
  const _ClubCardPalette({
    required this.gradient,
    required this.foreground,
    required this.mutedForeground,
    required this.logoInverse,
  });

  final LinearGradient gradient;
  final Color foreground;
  final Color mutedForeground;
  final bool logoInverse;

  static final List<List<Color>> _brandGradients = [
    [AppColors.surface, AppColors.accentSoft],
    [Color.lerp(AppColors.ink, AppColors.surface, 0.82)!, AppColors.accentSoft],
    [
      AppColors.accentSoft,
      Color.lerp(AppColors.accent, AppColors.surface, 0.35)!,
    ],
    [
      AppColors.background,
      Color.lerp(AppColors.accent, AppColors.background, 0.55)!,
    ],
  ];

  /// Стабильный хеш названия формата: цвета не зависят от темы и не
  /// перескакивают при каждом перестроении интерфейса.
  static int _stableHash(String value) {
    var hash = 5381;
    for (final code in value.codeUnits) {
      hash = ((hash * 33) + code) & 0x7FFFFFFF;
    }
    return hash;
  }

  factory _ClubCardPalette.resolve(ColorScheme scheme, ClientClubCard card) {
    if (card.visitLimitMode == ClubCardLimitMode.unlimited) {
      final edge = Color.lerp(scheme.primary, scheme.secondary, 0.28)!;
      final foreground = scheme.onPrimary;
      return _ClubCardPalette(
        gradient: LinearGradient(
          colors: [scheme.primary, edge],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        foreground: foreground,
        mutedForeground: foreground.withValues(alpha: 0.78),
        logoInverse: foreground.computeLuminance() > 0.5,
      );
    }
    final name = card.tariffName.trim().toLowerCase();
    if (name.contains('премиум')) {
      return _ClubCardPalette(
        gradient: const LinearGradient(
          colors: [AppColors.gradientStart, AppColors.panel],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        foreground: AppColors.surface,
        mutedForeground: AppColors.surface.withValues(alpha: 0.78),
        logoInverse: true,
      );
    }
    final colors = _brandGradients[_stableHash(name) % _brandGradients.length];
    return _ClubCardPalette(
      gradient: LinearGradient(
        colors: colors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      foreground: AppColors.ink,
      mutedForeground: AppColors.inkMuted,
      logoInverse: false,
    );
  }
}
