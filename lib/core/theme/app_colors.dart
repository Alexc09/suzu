import 'package:flutter/material.dart';

import 'app_palette.dart';
import 'oklch.dart';

/// Colour tokens that have no Material 3 role: the mini player background, the shadow pair,
/// the row divider (spec §1.1, §1.2, §1.5) and the amber caution card. Read with
/// `AppColors.of(context)`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.miniPlayerBackground,
    required this.divider,
    required this.shadows,
    required this.pressedOverlay,
    required this.cautionContainer,
    required this.onCautionContainer,
  });

  factory AppColors.fromPalette(AppPalette palette) => AppColors(
    miniPlayerBackground: palette.miniPlayerBackground,
    divider: palette.divider,
    shadows: palette.shadows,
    pressedOverlay: palette.onSurface.withValues(alpha: _pressedOverlayOpacity),
    cautionContainer: palette.isDark ? _darkCautionContainer : _lightCautionContainer,
    onCautionContainer: palette.isDark ? _darkOnCautionContainer : _lightOnCautionContainer,
  );

  // The amber caution card (tonal-settings.css `.stg-safe.off`: battery use "Optimised",
  // automatic backup off). Fixed hues: they mean "check this", whatever the theme.
  static final Color _lightCautionContainer = oklch(0.93, 0.06, 75);
  static final Color _lightOnCautionContainer = oklch(0.3, 0.06, 60);
  static final Color _darkCautionContainer = oklch(0.32, 0.06, 70);
  static final Color _darkOnCautionContainer = oklch(0.93, 0.04, 80);

  /// Hover and pressed overlays are `--on` at 5–8% (spec §1.1).
  static const double _pressedOverlayOpacity = 0.08;

  final Color miniPlayerBackground;
  final Color divider;
  final List<BoxShadow> shadows;
  final Color pressedOverlay;

  /// Background and text of a caution card: a setting that may stop something working.
  final Color cautionContainer;
  final Color onCautionContainer;

  static AppColors of(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>();
    assert(colors != null, 'AppColors missing: build the theme with buildAppTheme().');
    return colors!;
  }

  @override
  AppColors copyWith({
    Color? miniPlayerBackground,
    Color? divider,
    List<BoxShadow>? shadows,
    Color? pressedOverlay,
    Color? cautionContainer,
    Color? onCautionContainer,
  }) => AppColors(
    miniPlayerBackground: miniPlayerBackground ?? this.miniPlayerBackground,
    divider: divider ?? this.divider,
    shadows: shadows ?? this.shadows,
    pressedOverlay: pressedOverlay ?? this.pressedOverlay,
    cautionContainer: cautionContainer ?? this.cautionContainer,
    onCautionContainer: onCautionContainer ?? this.onCautionContainer,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      miniPlayerBackground: Color.lerp(miniPlayerBackground, other.miniPlayerBackground, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      shadows: BoxShadow.lerpList(shadows, other.shadows, t) ?? other.shadows,
      pressedOverlay: Color.lerp(pressedOverlay, other.pressedOverlay, t)!,
      cautionContainer: Color.lerp(cautionContainer, other.cautionContainer, t)!,
      onCautionContainer: Color.lerp(onCautionContainer, other.onCautionContainer, t)!,
    );
  }
}
