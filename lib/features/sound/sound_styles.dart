import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/oklch.dart';
import '../../platform/models.dart';

/// Sizes of the Sound page (tonal-sound.css).
abstract final class SoundSizes {
  static const double gap = 12;
  static const double mainCardMinHeight = 76;
  static const double viewSwitchHeight = 48;
  static const double presetChipHeight = 36;
  static const double smallToggleHeight = 32;
  static const double sourceChipHeight = 32;
  static const double sourceRemoveHeight = 28;
  static const double targetButtonHeight = 44;
  static const double iconTile = 48;
  static const double iconTileRadius = 14;
  static const double pointBadge = 28;
  static const double sourceLineMinHeight = 32;
  static const double outlineWidth = 1;

  /// Page end: the design's 8 under the footer plus the page body's 24 (A.css `.opage-body`).
  static const double pageEnd = AppSpacing.xl;
  static const BorderRadius largeRadius = BorderRadius.all(Radius.circular(AppRadii.large));
}

/// The Sound page's text sizes that have no app-wide role (tonal-sound.css). Each is built
/// from a theme role, so the font family and colour rules stay the theme's.
abstract final class SoundText {
  /// Notes and captions: 12 / 17 (`.snd-out-note`, `.snd-cap`, `.snd-foot`, `.credit`).
  static TextStyle caption(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall!.copyWith(height: 17 / 12);

  /// Body text at 13 / 19 (`.snd-hint`, `.snd-clip p`).
  static TextStyle body13(BuildContext context) => context.appText.note.copyWith(height: 19 / 13);

  /// Slider end marks: 11 / 14, tabular (`.snd-sl-ends`).
  static TextStyle sliderEnds(BuildContext context) => Theme.of(context).textTheme.bodySmall!
      .copyWith(fontSize: 11, height: 14 / 11, fontFeatures: AppFonts.tabularFigures);

  /// Slider value: Roboto Flex 600 14 / 20, tabular (`.snd-sl-h output`).
  static TextStyle sliderValue(BuildContext context) => Theme.of(context).textTheme.bodyMedium!
      .copyWith(fontWeight: FontWeight.w600, fontFeatures: AppFonts.tabularFigures);

  /// Small pill labels at 13 (`.snd-auto`, `.snd-tseg button`).
  static TextStyle small13(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium!.copyWith(fontSize: 13, height: 17 / 13);

  /// 12 px labels in the AutoEq chips (`.snd-src-a`, `.snd-applied`).
  static TextStyle chip12(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall!.copyWith(fontWeight: AppFontWeights.semiBoldPlus);

  /// Point number: Figtree 700 13 / 1 (`.snd-pnum`).
  static TextStyle pointBadge(BuildContext context) =>
      Theme.of(context).textTheme.titleLarge!.copyWith(fontSize: 13, height: 1);

  /// Point value: Figtree 650 16 / 22, tabular (`.snd-pchip-v`).
  static TextStyle pointValue(BuildContext context) => Theme.of(context).textTheme.titleSmall!
      .copyWith(fontSize: 16, height: 22 / 16, fontFeatures: AppFonts.tabularFigures);
}

/// The colour of the curve, its fill, the points and the slider fills. Each output has its own
/// hue offset from the theme's hue (design `--gho`, tonal-sound.js `hue`), so switching output
/// shifts the colour.
abstract final class SoundAccent {
  /// The fixed outputs' offsets (design `FIXED`).
  static const double _phoneOffset = 0;
  static const double _wiredOffset = 38;
  static const double _usbOffset = 84;

  /// Offsets for Bluetooth and other devices, picked by the device's id (design `BT`,
  /// `BT_MORE`, `BT_NEW` hues).
  static const List<double> deviceOffsets = [-46, 140, -100, 200, -150, 60, 110, 170];

  /// The hue shift animates over 480 ms (S.css `--gho 480ms cubic-bezier(.2, 0, 0, 1)`).
  static const Duration shiftDuration = Duration(milliseconds: 480);
  static const Curve shiftCurve = Cubic(0.2, 0, 0, 1);

  /// Light `oklch(0.5 0.14 h)`, dark `oklch(0.84 0.11 h)` (S.css `--g-line`).
  static const double _lightLineLightness = 0.5;
  static const double _lightLineChroma = 0.14;
  static const double _darkLineLightness = 0.84;
  static const double _darkLineChroma = 0.11;

  /// AutoEq chip's Remove in the light theme: `oklch(0.4 0.13 h)` (S.css `.snd-src-x`).
  static const double _removeLightness = 0.4;
  static const double _removeChroma = 0.13;

  static double hueOffsetOf(SoundOutput output) => switch (output.kind) {
    SoundOutputKind.phoneSpeaker => _phoneOffset,
    SoundOutputKind.wired => _wiredOffset,
    SoundOutputKind.usb => _usbOffset,
    SoundOutputKind.bluetooth ||
    SoundOutputKind.other => deviceOffsets[_stableHash(output.id) % deviceOffsets.length],
  };

  /// The line colour for the theme whose `primary` is [primary], shifted by [hueOffset].
  static Color lineColor(Color primary, Brightness brightness, double hueOffset) {
    final hue = oklchHueOf(primary) + hueOffset;
    return brightness == Brightness.dark
        ? oklch(_darkLineLightness, _darkLineChroma, hue)
        : oklch(_lightLineLightness, _lightLineChroma, hue);
  }

  /// The AutoEq chip's Remove label: a darker primary in the light theme, `primary` in dark.
  static Color removeColor(ColorScheme colors) => colors.brightness == Brightness.dark
      ? colors.primary
      : oklch(_removeLightness, _removeChroma, oklchHueOf(colors.primary));

  /// The same number for the same id on every run (String.hashCode is not promised to be).
  static int _stableHash(String text) {
    var hash = 0;
    for (final unit in text.codeUnits) {
      hash = (hash * 31 + unit) & 0x7fffffff;
    }
    return hash;
  }
}

/// The OKLCH hue (degrees, 0–360) of [color]: the inverse of `oklch()` (Björn Ottosson's
/// OKLab reference).
double oklchHueOf(Color color) {
  double linear(double encoded) =>
      encoded <= 0.04045 ? encoded / 12.92 : math.pow((encoded + 0.055) / 1.055, 2.4).toDouble();
  final red = linear(color.r);
  final green = linear(color.g);
  final blue = linear(color.b);
  final l = _cubeRoot(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue);
  final m = _cubeRoot(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue);
  final s = _cubeRoot(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue);
  final a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
  final b = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
  final degrees = math.atan2(b, a) * 180 / math.pi;
  return degrees < 0 ? degrees + 360 : degrees;
}

double _cubeRoot(double value) =>
    value < 0 ? -math.pow(-value, 1 / 3).toDouble() : math.pow(value, 1 / 3).toDouble();

/// Hands the output's line colour to the curve, the sliders and the point card.
class SoundAccentScope extends InheritedWidget {
  const SoundAccentScope({super.key, required this.color, required super.child});

  final Color color;

  /// The scope's colour, or the theme's `primary` outside a Sound page.
  static Color of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SoundAccentScope>()?.color ??
      context.colors.primary;

  @override
  bool updateShouldNotify(SoundAccentScope oldWidget) => oldWidget.color != color;
}

/// Animates the hue offset to [hueOffset] when the output changes (480 ms; at once under
/// reduced motion), and provides the colour below.
class SoundAccentAnimator extends StatelessWidget {
  const SoundAccentAnimator({
    super.key,
    required this.hueOffset,
    required this.isReduced,
    required this.child,
  });

  final double hueOffset;
  final bool isReduced;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: hueOffset),
      duration: isReduced ? Duration.zero : SoundAccent.shiftDuration,
      curve: SoundAccent.shiftCurve,
      builder: (context, offset, child) => SoundAccentScope(
        color: SoundAccent.lineColor(colors.primary, colors.brightness, offset),
        child: child!,
      ),
      child: child,
    );
  }
}
