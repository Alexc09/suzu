import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

/// The two sizes of the speed badge (spec §2 "Speed badge").
enum SpeedBadgeSize {
  /// Now playing head: 28 high, with the `speed` icon.
  regular,

  /// Mini player, before the artist: 18 high (more at large text), text only.
  small,
}

/// A `primary` pill with the changed speed and pitch ("1.25× · +2 st"). Tap opens Speed and
/// pitch. Pops in (scale 0.4 → 1) when it appears, unless animations are off.
class SpeedBadge extends StatelessWidget {
  const SpeedBadge({
    super.key,
    required this.text,
    required this.onTap,
    this.size = SpeedBadgeSize.regular,
    this.isStacked = false,
    this.hasIcon = true,
    this.semanticLabel,
  });

  /// Speed over pitch, without the icon: at large text beside the FX badge (design `.ch-big
  /// .has-fx`).
  final bool isStacked;

  /// The regular badge's `speed` icon ("FX" has none).
  final bool hasIcon;

  /// Null: "Speed and pitch changed: …".
  final String? semanticLabel;

  final String text;
  final VoidCallback onTap;
  final SpeedBadgeSize size;

  static const double _regularHeight = 28;

  /// Above and below the small badge's text together: 18 high at the normal text size.
  static const double _smallTextRoom = 7;

  /// The small badge with the room round it that also takes taps.
  static const double _smallTapHeight = 30;
  static const double _regularIconSize = 16;
  static const double _smallFontSize = 11;
  static const double _popInFromScale = 0.4;
  static const double _stackedMaxWidth = 112;
  static const double _stackedRadius = 16;
  static const String _separator = ' · ';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isSmall = size == SpeedBadgeSize.small;
    final baseStyle = Theme.of(context).textTheme.labelMedium!;
    final style = baseStyle.copyWith(
      color: colors.onPrimary,
      fontWeight: AppFontWeights.semiBoldPlus,
      fontSize: isSmall ? _smallFontSize : null,
      fontFeatures: AppFonts.tabularFigures,
      height: 1,
    );
    final height = isSmall
        ? MediaQuery.textScalerOf(context).scale(_smallFontSize) + _smallTextRoom
        : _regularHeight;
    final pill = Container(
      height: isStacked ? null : height,
      constraints: isStacked
          ? const BoxConstraints(minHeight: _regularHeight, maxWidth: _stackedMaxWidth)
          : null,
      padding: isStacked
          ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2)
          : EdgeInsetsDirectional.only(start: isSmall ? 6 : 8, end: isSmall ? 6 : 10),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(isStacked ? _stackedRadius : _regularHeight),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isSmall && !isStacked && hasIcon) ...[
            Icon(AppIcons.speed, size: _regularIconSize, color: colors.onPrimary),
            const SizedBox(width: 4),
          ],
          if (isStacked)
            Flexible(
              child: Text(
                text.split(_separator).join('\n'),
                textAlign: TextAlign.center,
                style: style.copyWith(height: null),
              ),
            )
          else
            Text(text, maxLines: 1, style: style),
        ],
      ),
    );
    // On its own also inside a bigger button: the mini player opens Now playing.
    final badge = Semantics(
      container: true,
      button: true,
      onTap: onTap,
      label: semanticLabel ?? AppLocalizations.of(context).speedPitchBadgeLabel(text),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        // The pill is smaller than a finger; the padding widens the tap area (design `::after`).
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: isSmall ? math.max(0, (_smallTapHeight - height) / 2) : 10,
            horizontal: 4,
          ),
          child: Center(widthFactor: 1, heightFactor: 1, child: pill),
        ),
      ),
    );
    if (AppMotion.isReduced(context)) return badge;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: _popInFromScale, end: 1),
      duration: AppMotion.bouncy.settleDuration,
      curve: AppMotion.bouncy.curve,
      builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
      child: badge,
    );
  }
}
