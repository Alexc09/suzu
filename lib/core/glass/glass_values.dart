import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Every number of the liquid glass, in one place (design notes §1a, §1b, §1d, §1f; prototype
/// tonal-glass, tonal-liquid, tonal-controls). Lengths are dp, blurs are Gaussian sigmas.

/// How a piece is drawn.
enum GlassStyle {
  /// Lens, body, and a rim that takes its colour from just outside the edge: the two bars.
  full,

  /// One bent body: the small pieces, and the big sheets and menus.
  light,

  /// No edge of its own: the fade behind the top bar.
  veil,
}

/// The parts of the app that are glass, with the design's numbers for each.
enum GlassKind {
  /// The full-width strip under the tabs, and the action bar while selecting songs.
  bottomBar(
    style: GlassStyle.full,
    radius: 0,
    blur: 16,
    tint: 0.46,
    bezel: 16,
    bend: 10,
    isTopEdgeOnly: true,
  ),
  miniPlayer(
    style: GlassStyle.full,
    radius: 32,
    blur: 10,
    tint: 0.50,
    bezel: 24,
    bend: 20,
    clearEdge: 16,
  ),

  /// Back (a 44 circle), and the 44-high capsule around Search and ⋮.
  topButton(radius: 22, blur: 5, tint: 0.44, bezel: 14, bend: 10),
  menu(radius: 24, blur: 7, tint: 0.62, bezel: 18, bend: 14, isCard: true),
  sheet(radius: 32, blur: 12, tint: 0.84, bezel: 26, bend: 18, clearEdge: 14, isCard: true),
  snackbar(radius: 24, blur: 7, tint: 0.70, bezel: 16, bend: 12, hasSoftEdge: true),
  undoCard(radius: 28, blur: 7, tint: 0.70, bezel: 18, bend: 13),

  /// A message with Undo that fills up, floating or in a list: as clear as the mini player, so that it
  /// still looks like glass under its fill.
  timedUndo(
    style: GlassStyle.full,
    radius: 28,
    blur: 7,
    tint: 0.46,
    bezel: 20,
    bend: 18,
    clearEdge: 14,
    hasSoftEdge: true,
  ),

  /// The capsule around Now playing's buttons.
  playerControls(radius: 36, blur: 7, tint: 0.34, bezel: 22, bend: 16, clearEdge: 14),

  /// The fade behind the top bar once the page has scrolled.
  topVeil(style: GlassStyle.veil, radius: 0, blur: 14, tint: 0.66),

  /// The same behind the bar of a page that covers the shell (Playback, Queue) and behind the
  /// bar while selecting songs.
  pageVeil(style: GlassStyle.veil, radius: 0, blur: 14, tint: 0.78),

  /// The same, upside down, behind buttons that stay at the bottom of a page.
  footVeil(style: GlassStyle.veil, radius: 0, blur: 14, tint: 0.88),

  /// The same behind the Library tabs and the search box, where grey words lie on it.
  tabsVeil(style: GlassStyle.veil, radius: 0, blur: 14, tint: 0.82);

  const GlassKind({
    this.style = GlassStyle.light,
    required this.radius,
    required this.blur,
    required this.tint,
    this.bezel = 1,
    this.bend = 0,
    this.clearEdge = 8,
    this.isTopEdgeOnly = false,
    this.isCard = false,
    this.hasSoftEdge = false,
  });

  final GlassStyle style;
  final double radius;
  final double blur;

  /// Share of the surface colour over what is behind.
  final double tint;

  /// Width of the bent edge.
  final double bezel;

  /// How far the edge shifts what is behind.
  final double bend;

  /// The glass is clearer over this many dp along the edge.
  final double clearEdge;
  final bool isTopEdgeOnly;

  /// No line round it, and only a faint reflection: for messages, which lie over anything. On a screen
  /// with few pixels the lines looked like a rough border there (user, 2026-12-30).
  final bool hasSoftEdge;

  /// Tinted with the card colour instead of the page colour; solid, it is the card colour too.
  final bool isCard;

  /// The mini player has its own colour in a pastel theme, and more of it.
  static const double pastelMiniPlayerTint = 0.78;

  /// The colour over what is behind, with its share as the opacity.
  Color tintColor(ColorScheme colors, AppColors appColors) {
    if (this == miniPlayer && appColors.isPastel) {
      return appColors.miniPlayer.withValues(alpha: pastelMiniPlayerTint);
    }
    return (isCard ? colors.surfaceContainer : colors.surface).withValues(alpha: tint);
  }

  /// The plain surface of "No glass".
  Color solidColor(ColorScheme colors, AppColors appColors) => switch (this) {
    miniPlayer when appColors.isPastel => appColors.miniPlayer,
    _ when style == GlassStyle.veil => colors.surface,
    _ when isCard => colors.surfaceContainer,
    _ => colors.surfaceContainerHigh,
  };
}

/// What light, dark and the pastel themes change in the glass.
enum GlassTone {
  /// Black behind the glass becomes a 29% grey, white stays white.
  light(
    saturation: 2,
    contrast: 0.55,
    brightness: 1.29,
    rimBrightness: 1.15,
    topLight: 0.9,
    edgeLight: 0.35,
  ),

  /// [light] with a calmer edge: on a pastel page the strong one turns neon.
  pastel(
    saturation: 2,
    contrast: 0.55,
    brightness: 1.29,
    lensSaturation: 1.15,
    rimSaturation: 1.4,
    rimBrightness: 1.05,
    topLight: 0.9,
    edgeLight: 0.35,
  ),

  /// White behind the glass becomes a 50% grey, black stays black.
  dark(
    saturation: 1.5,
    contrast: 1,
    brightness: 0.5,
    rimBrightness: 1.5,
    topLight: 0.3,
    edgeLight: 0.1,
  );

  const GlassTone({
    required this.saturation,
    required this.contrast,
    required this.brightness,
    this.lensSaturation = 1.5,
    this.rimSaturation = 2.6,
    required this.rimBrightness,
    required this.topLight,
    required this.edgeLight,
  });

  factory GlassTone.of(Brightness brightness, {bool isPastel = false}) => switch (brightness) {
    Brightness.dark => dark,
    Brightness.light => isPastel ? pastel : light,
  };

  final double saturation;
  final double contrast;
  final double brightness;

  /// The bent edge, and the rim that takes its colour from outside.
  final double lensSaturation;
  final double rimSaturation;
  final double rimBrightness;

  /// Strength of the white reflection along the top edge, and along the others.
  final double topLight;
  final double edgeLight;

  Color get topLightColor => Color.from(alpha: topLight, red: 1, green: 1, blue: 1);
  Color get edgeLightColor => Color.from(alpha: edgeLight, red: 1, green: 1, blue: 1);

  /// The half-dp line around everything that floats.
  Color hairline(ColorScheme colors) =>
      this == dark ? const Color(0x59000000) : colors.onSurface.withValues(alpha: 0.14);
}

/// The layers of §1b that are the same for every piece.
abstract final class GlassLayers {
  static const double lensBlur = 1.4;
  static const double lightSharpBlur = 1;
  static const double rimBlur = 3;
  static const double rimReach = 14.4;
  static const double hairlineWidth = 0.5;

  /// How much of the reflection is left on a piece with [GlassKind.hasSoftEdge].
  static const double softLight = 0.3;
}

/// The fade at the lower edge of the top bar's veil. glass_pane.frag has the same numbers.
abstract final class GlassVeil {
  static const double fadeHeight = 44;
  static const double middleStrength = 0.55;
  static const Duration fade = Duration(milliseconds: 200);
}

/// The picture of the page that the glass reads.
abstract final class GlassCapture {
  /// Texels per screen pixel. Measured on a Galaxy S23 Ultra (2026-12-07): the look is nearly
  /// that of a full-size picture, and the whole app scrolls about as fast as without glass.
  static const double scale = 1 / 3;
}

/// The drop that marks the picked word (bottom bar, Library tabs, choice buttons): its front edge
/// runs ahead and its back edge follows.
abstract final class GlassDropMotion {
  static const front = AppSpring(stiffness: 420, dampingRatio: 0.86, settleDuration: duration);
  static const back = AppSpring(stiffness: 210, dampingRatio: 0.84, settleDuration: duration);
  static const Duration duration = Duration(milliseconds: 720);

  /// The drop is never narrower than this share of its final width on the way.
  static const double minWidthShare = 0.8;

  /// A stretched drop gets a little flatter, so it keeps its volume.
  static const double minHeightShare = 0.78;
  static const double maxHeightShare = 1.06;
}

/// Sizes of the picked-word drop.
abstract final class GlassDropSizes {
  static const double tabHeight = 36;

  /// Room between the bottom bar's word and the drop's end, each side.
  static const double wordRoom = 18;

  static const double choiceInset = 3;
  static const double choicePressedGrowth = 2;
}

/// How a switch's or slider's clear drop bends what is under it.
class GlassLensValues {
  const GlassLensValues({
    required this.size,
    required this.bezel,
    required this.bend,
    this.isRidge = false,
  });

  final Size size;
  final double bezel;
  final double bend;

  /// The bend is strongest half-way into the bezel, so the line does not jump at the outline.
  final bool isRidge;

  static const toggle = GlassLensValues(size: Size(48, 36), bezel: 16, bend: 7);
  static const slider = GlassLensValues(size: Size(44, 30), bezel: 14, bend: 2.6, isRidge: true);
  static const songLength = GlassLensValues(
    size: Size(44, 28),
    bezel: 14,
    bend: 2.6,
    isRidge: true,
  );

  /// What is under a clear drop gets this much brighter.
  static const double brightness = 1.06;
}

abstract final class GlassSwitchValues {
  static const Size track = Size(60, 32);
  static const Size drop = Size(34, 24);
  static const double inset = 4;
  static const double travel = 18;

  /// A finger that only starts to scroll does not swell the drop.
  static const Duration holdBeforeSwell = Duration(milliseconds: 80);
  static const Duration swollenAfterChange = Duration(milliseconds: 300);
  static const Duration trackColorChange = Duration(milliseconds: 240);

  /// Solid look: a pressed drop grows by this much on each side.
  static const double solidPressedGrowth = 2;
}

abstract final class GlassSliderValues {
  static const double lineHeight = 6;
  static const Size drop = Size(28, 20);
}

/// The colours of §1d, mixed from the theme.
class GlassControlColors {
  GlassControlColors.of(BuildContext context)
    : colors = context.colors,
      tone = GlassTone.of(Theme.of(context).brightness);

  final ColorScheme colors;
  final GlassTone tone;

  /// What the choice button's drop lies in.
  Color get well => _ink(0.45).withValues(alpha: 0.11);
  Color get switchOff => _ink(0.35).withValues(alpha: 0.18);

  /// Solid look: the track of a switch that is off.
  Color get switchOffSolid =>
      Color.alphaBlend(colors.onSurface.withValues(alpha: 0.16), colors.surfaceContainer);
  Color get switchRing => colors.onSurfaceVariant.withValues(alpha: 0.86);
  Color get choiceRing => colors.primary.withValues(alpha: 0.34);
  Color get choiceRingSolid => Color.lerp(colors.secondaryContainer, colors.primary, 0.4)!;
  Color get lensRing => colors.onSurface.withValues(alpha: 0.22);
  Color get clearSwitchDrop => const Color(0xFFFFFFFF).withValues(alpha: tone.topLight * 0.12);
  Color get choiceWord => Color.lerp(colors.onSurfaceVariant, colors.onSurface, 0.82)!;

  /// The drop behind the picked word of the bottom bar, and of the Library tabs.
  Color get barDrop => colors.primary.withValues(alpha: 0.13);
  Color get tabsDrop => colors.primary.withValues(alpha: tone == GlassTone.dark ? 0.08 : 0.13);

  Color _ink(double primaryShare) => Color.lerp(colors.onSurface, colors.primary, primaryShare)!;
}
