import 'package:flutter/material.dart';

import 'app_palette.dart';

/// Colour tokens that have no Material 3 role: the mini player background, the shadow pair
/// and the row divider (spec §1.1, §1.2, §1.5). Read with `AppColors.of(context)`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.miniPlayerBackground,
    required this.divider,
    required this.shadows,
    required this.pressedOverlay,
  });

  factory AppColors.fromPalette(AppPalette palette) => AppColors(
    miniPlayerBackground: palette.miniPlayerBackground,
    divider: palette.divider,
    shadows: palette.shadows,
    pressedOverlay: palette.onSurface.withValues(alpha: _pressedOverlayOpacity),
  );

  /// Hover and pressed overlays are `--on` at 5–8% (spec §1.1).
  static const double _pressedOverlayOpacity = 0.08;

  final Color miniPlayerBackground;
  final Color divider;
  final List<BoxShadow> shadows;
  final Color pressedOverlay;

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
  }) => AppColors(
    miniPlayerBackground: miniPlayerBackground ?? this.miniPlayerBackground,
    divider: divider ?? this.divider,
    shadows: shadows ?? this.shadows,
    pressedOverlay: pressedOverlay ?? this.pressedOverlay,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      miniPlayerBackground: Color.lerp(miniPlayerBackground, other.miniPlayerBackground, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      shadows: BoxShadow.lerpList(shadows, other.shadows, t) ?? other.shadows,
      pressedOverlay: Color.lerp(pressedOverlay, other.pressedOverlay, t)!,
    );
  }
}
