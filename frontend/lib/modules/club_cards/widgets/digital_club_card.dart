import 'dart:async';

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
    final palette = _ClubCardPalette.resolve(
      scheme,
      widget.card.visitLimitMode,
    );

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
            final qrSize = (constraints.maxHeight * 0.52).clamp(78.0, 150.0);
            return Column(
              children: [
                Row(
                  children: [
                    FitSintezLogo(height: 20, inverse: palette.logoInverse),
                    const Spacer(),
                    Text(
                      card.cardNumber,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: palette.mutedForeground,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: qrAsync.when(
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
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: palette.foreground),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'QR действует до '
                                  '${formatClubCardTime(qr.expiresAt)}',
                                  maxLines: 2,
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: palette.mutedForeground,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Text(
                  'Нажмите на карту, чтобы вернуться',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: palette.mutedForeground,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Палитра лицевой и оборотной сторон цифровой карты.
///
/// Безлимитный формат сохраняет прежний тёмный градиент темы. Остальные
/// форматы используют светлые фирменные цвета; текст и логотип меняются
/// на тёмный вариант, чтобы оставаться читаемыми.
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

  factory _ClubCardPalette.resolve(ColorScheme scheme, int limitMode) {
    if (limitMode == ClubCardLimitMode.unlimited) {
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
    if (limitMode == ClubCardLimitMode.total) {
      return const _ClubCardPalette(
        gradient: LinearGradient(
          colors: [AppColors.surface, AppColors.accentSoft],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        foreground: AppColors.ink,
        mutedForeground: AppColors.inkMuted,
        logoInverse: false,
      );
    }
    final softAccent = Color.lerp(AppColors.accent, AppColors.surface, 0.72)!;
    return _ClubCardPalette(
      gradient: LinearGradient(
        colors: [AppColors.accentSoft, softAccent],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      foreground: AppColors.ink,
      mutedForeground: AppColors.inkMuted,
      logoInverse: false,
    );
  }
}
