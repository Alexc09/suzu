import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../../core/widgets/song_cover.dart';

/// The Blurred cover style's colours (design `.player.st-blur`): light text and controls over a
/// dark, blurred copy of the cover.
abstract final class BlurredCoverColors {
  /// Under the blur, before the cover has loaded (`oklch(0.2 0.02 h)`).
  static const Color base = Color(0xFF24272C);
  static const Color onSurface = Color(0xFFFAFAFA);

  /// `--muted`: oklch(0.9 …) at 82 %.
  static const Color onSurfaceVariant = Color(0xD1E2E2E6);

  /// `--outline`: white at 42 %.
  static const Color outline = Color(0x6BFFFFFF);

  /// `--sc`: white at 13 %; `--sch`: white at 20 %; `--sec`: white at 20 %.
  static const Color surfaceContainer = Color(0x21FFFFFF);
  static const Color surfaceContainerHighest = Color(0x33FFFFFF);
  static const Color secondaryContainer = Color(0x33FFFFFF);
  static const Color onSecondaryContainer = Color(0xFFFCFCFC);

  /// `--primary` light, `--on-primary` dark.
  static const Color primary = Color(0xFFF0F0F6);
  static const Color onPrimary = Color(0xFF2B2D3A);

  /// The scrim over the blur: 42 %, 50 %, 72 % dark from top to bottom.
  static const List<Color> scrim = [Color(0x6B111317), Color(0x80111317), Color(0xB80E1014)];
  static const List<double> scrimStops = [0, 0.45, 1];

  /// `filter: blur(56px)`: a Gaussian sigma of about half the CSS radius.
  static const double blurSigma = 28;

  /// The blurred cover reaches 20 % past each edge (`inset: -20%`).
  static const double overscan = 0.2;

  /// The page's theme for this style.
  static ThemeData theme(ThemeData base) => base.copyWith(
    colorScheme: base.colorScheme.copyWith(
      brightness: Brightness.dark,
      onSurface: onSurface,
      onSurfaceVariant: onSurfaceVariant,
      outline: outline,
      outlineVariant: outline,
      surfaceContainer: surfaceContainer,
      surfaceContainerHigh: surfaceContainerHighest,
      surfaceContainerHighest: surfaceContainerHighest,
      secondaryContainer: secondaryContainer,
      onSecondaryContainer: onSecondaryContainer,
      primary: primary,
      onPrimary: onPrimary,
    ),
    scaffoldBackgroundColor: Colors.transparent,
  );
}

/// The blurred cover behind the Blurred cover style, filling its parent.
class BlurredCoverBackground extends StatelessWidget {
  const BlurredCoverBackground({super.key, required this.art});

  final CoverArt art;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: BlurredCoverColors.base,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.longestSide * (1 + 2 * BlurredCoverColors.overscan);
        return Stack(
          fit: StackFit.expand,
          children: [
            ClipRect(
              child: OverflowBox(
                maxWidth: side,
                maxHeight: side,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: BlurredCoverColors.blurSigma,
                    sigmaY: BlurredCoverColors.blurSigma,
                  ),
                  child: SongCover(art: art, size: side, radius: 0),
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: BlurredCoverColors.scrim,
                  stops: BlurredCoverColors.scrimStops,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
