import 'package:flutter/material.dart';

import 'app_color_theme.dart';
import 'app_colors.dart';
import 'app_dimensions.dart';
import 'app_icons.dart';
import 'app_motion.dart';
import 'app_palette.dart';
import 'app_typography.dart';
import 'pushed_view_transitions.dart';

/// Fixed (non-hue) error colours, the same in every theme (spec §1.1).
abstract final class _ErrorColors {
  static const light = (
    error: Color(0xFFC22826),
    onError: Color(0xFFFFF9F8),
    container: Color(0xFFFFE2DD),
    onContainer: Color(0xFF5C1714),
  );
  static const dark = (
    error: Color(0xFFFF958D),
    onError: Color(0xFF290B09),
    container: Color(0xFF4B1D1B),
    onContainer: Color(0xFFFEDBD7),
  );
}

/// The Material 3 colour scheme for [palette], with roles mapped as spec §1.1 says.
ColorScheme buildAppColorScheme(AppPalette palette) {
  final errors = palette.isDark ? _ErrorColors.dark : _ErrorColors.light;
  return ColorScheme(
    brightness: palette.brightness,
    primary: palette.primary,
    onPrimary: palette.onPrimary,
    primaryContainer: palette.secondaryContainer,
    onPrimaryContainer: palette.onSecondaryContainer,
    // The design has no separate secondary or tertiary accent; both follow primary.
    secondary: palette.primary,
    onSecondary: palette.onPrimary,
    secondaryContainer: palette.secondaryContainer,
    onSecondaryContainer: palette.onSecondaryContainer,
    tertiary: palette.primary,
    onTertiary: palette.onPrimary,
    tertiaryContainer: palette.secondaryContainer,
    onTertiaryContainer: palette.onSecondaryContainer,
    error: errors.error,
    onError: errors.onError,
    errorContainer: errors.container,
    onErrorContainer: errors.onContainer,
    surface: palette.surface,
    onSurface: palette.onSurface,
    onSurfaceVariant: palette.onSurfaceVariant,
    surfaceContainerLowest: palette.surface,
    surfaceContainerLow: palette.surfaceContainer,
    surfaceContainer: palette.surfaceContainer,
    surfaceContainerHigh: palette.surfaceContainerHigh,
    surfaceContainerHighest: palette.surfaceContainerHigh,
    // The design's one outline token is light; outlined buttons and chips use it (spec §2).
    outline: palette.outlineVariant,
    outlineVariant: palette.outlineVariant,
    shadow: palette.shadows.last.color,
    scrim: palette.scrim,
    inverseSurface: palette.inverseSurface,
    onInverseSurface: palette.onInverseSurface,
    inversePrimary: palette.inversePrimary,
    surfaceTint: Colors.transparent,
  );
}

/// The app's [ThemeData] for one colour theme and brightness.
/// [isAmoledBlack] gives the dark theme pure black surfaces; it is ignored for light.
ThemeData buildAppTheme(
  AppColorTheme colorTheme,
  Brightness brightness, {
  double tonalHue = tonalDefaultHue,
  bool isAmoledBlack = false,
}) {
  final palette = colorTheme.palette(brightness, tonalHue: tonalHue);
  return buildAppThemeFromPalette(
    isAmoledBlack && palette.isDark ? palette.toAmoledBlack() : palette,
  );
}

ThemeData buildAppThemeFromPalette(AppPalette palette) {
  final scheme = buildAppColorScheme(palette);
  final textStyles = AppTextStyles.standard();
  final textTheme = buildAppTextTheme().apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  const pushedView = PushedViewTransitionsBuilder();

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: palette.brightness,
    scaffoldBackgroundColor: palette.surface,
    canvasColor: palette.surface,
    fontFamily: AppFonts.body,
    fontFamilyFallback: AppFonts.cjkFallback,
    textTheme: textTheme,
    dividerColor: palette.divider,
    splashFactory: NoSplash.splashFactory,
    highlightColor: palette.onSurface.withValues(alpha: 0.08),
    hoverColor: palette.onSurface.withValues(alpha: 0.05),
    iconTheme: IconThemeData(color: palette.onSurface, size: 24, fill: 0, weight: 400),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: pushedView,
        TargetPlatform.iOS: pushedView,
        TargetPlatform.linux: pushedView,
        TargetPlatform.macOS: pushedView,
        TargetPlatform.windows: pushedView,
        TargetPlatform.fuchsia: pushedView,
      },
    ),
    dividerTheme: DividerThemeData(color: palette.divider, thickness: 1, space: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.surfaceContainer,
      modalBackgroundColor: palette.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: palette.scrim,
      elevation: 0,
      modalElevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.large)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.inverseSurface,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: palette.onInverseSurface),
      actionTextColor: palette.inversePrimary,
      behavior: SnackBarBehavior.floating,
      elevation: 3,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.chipRadius),
      // 8 above the mini player (or the bottom bar), 12 from the sides (design `.snackbar`:
      // bottom = nav + mini + 16, the mini player itself sits 8 above the nav).
      insetPadding: const EdgeInsets.fromLTRB(
        AppSizes.miniPlayerSideMargin,
        0,
        AppSizes.miniPlayerSideMargin,
        AppSizes.snackbarGapAbove,
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: palette.inverseSurface, borderRadius: AppRadii.chipRadius),
      textStyle: textTheme.bodySmall?.copyWith(color: palette.onInverseSurface),
    ),
    filledButtonTheme: FilledButtonThemeData(style: _pillStyle(textTheme)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: _pillStyle(textTheme).copyWith(
        side: WidgetStatePropertyAll(BorderSide(color: palette.outlineVariant)),
        foregroundColor: WidgetStatePropertyAll(palette.onSurface),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.primary,
        textStyle: textTheme.labelLarge?.copyWith(fontWeight: AppFontWeights.semiBoldPlus),
        minimumSize: const Size(AppSizes.minTouchTarget, AppSizes.minTouchTarget),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppSizes.iconButton),
        foregroundColor: palette.onSurface,
      ),
    ),
    actionIconTheme: ActionIconThemeData(
      backButtonIconBuilder: (context) => const Icon(AppIcons.arrowBack),
      closeButtonIconBuilder: (context) => const Icon(AppIcons.close),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: palette.primary,
      linearTrackColor: palette.outlineVariant,
      circularTrackColor: palette.outlineVariant,
    ),
    extensions: [AppColors.fromPalette(palette), textStyles],
  );
}

ButtonStyle _pillStyle(TextTheme textTheme) => ButtonStyle(
  minimumSize: const WidgetStatePropertyAll(Size(0, AppSizes.pillButtonHeight)),
  padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
  shape: const WidgetStatePropertyAll(StadiumBorder()),
  textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
  iconSize: const WidgetStatePropertyAll(20),
  animationDuration: AppMotion.pressDown,
);

/// Shortcut for the design's extra text styles: `context.appText.rowTitle`.
extension AppThemeContext on BuildContext {
  AppTextStyles get appText {
    final styles = Theme.of(this).extension<AppTextStyles>();
    assert(styles != null, 'AppTextStyles missing: build the theme with buildAppTheme().');
    return styles!;
  }

  AppColors get appColors => AppColors.of(this);

  ColorScheme get colors => Theme.of(this).colorScheme;
}
