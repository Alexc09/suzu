import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import '../theme/app_typography.dart';
import '../theme/oklch.dart';

/// What a cover shows: the artwork bytes, or the default cover made from [seedKey] and [title].
@immutable
class CoverArt {
  const CoverArt({required this.seedKey, required this.title, this.artworkBytes});

  /// Stable per song (its id), so a song keeps the same default-cover colour everywhere.
  final String seedKey;

  /// The first letter of this goes on the default cover.
  final String title;

  /// Embedded or album art, or null for the default cover.
  final Uint8List? artworkBytes;

  @override
  bool operator ==(Object other) =>
      other is CoverArt &&
      other.seedKey == seedKey &&
      other.title == title &&
      identical(other.artworkBytes, artworkBytes);

  @override
  int get hashCode => Object.hash(seedKey, title, artworkBytes);
}

/// The default cover's hue: 250 + ((hash(key) mod 7) − 3) × 22 (spec §2 "Cover").
/// The hash is FNV-1a over UTF-16 code units, like the prototype, so colours match it.
double defaultCoverHue(String seedKey) {
  const fnvOffset = 2166136261;
  const fnvPrime = 16777619;
  const hueSteps = 7;
  const hueStepDegrees = 22;
  var hash = fnvOffset;
  for (final unit in seedKey.codeUnits) {
    hash ^= unit;
    hash = (hash * fnvPrime) & 0xFFFFFFFF;
  }
  return tonalDefaultHue + ((hash % hueSteps) - (hueSteps ~/ 2)) * hueStepDegrees;
}

final _notALetter = RegExp(r'^[\s\p{P}\p{S}\p{N}\p{Cf}]', unicode: true);

/// The letter on every default cover and letter tile: the first character (a whole grapheme, so
/// combining marks and joined emoji stay whole) that is not a space, punctuation, symbol or digit,
/// upper-cased where the script has case ("3-03. Song" → "S", "أغنية" → "أ"). With no such
/// character it is the first non-space character ("123" → "1"), and "?" for a blank title.
String coverInitial(String title) {
  final characters = title.characters;
  final letter = characters.where((c) => !c.startsWith(_notALetter)).firstOrNull;
  final fallback = characters.where((c) => c.trim().isNotEmpty).firstOrNull;
  return (letter ?? fallback ?? '?').toUpperCase();
}

/// A square cover of [size] with rounded corners: the artwork, or the default cover.
class SongCover extends StatelessWidget {
  const SongCover({
    super.key,
    required this.art,
    required this.size,
    required this.radius,
    this.mostDecodedPixels,
  });

  final CoverArt art;
  final double size;
  final double radius;

  /// Where many covers show at once: decode the picture no bigger than this, to save memory.
  final int? mostDecodedPixels;

  @override
  Widget build(BuildContext context) {
    final bytes = art.artworkBytes;
    final pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    final wanted = (size * pixelRatio).round();
    final decodeSize = math.min(wanted, mostDecodedPixels ?? wanted);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(
        dimension: size,
        child: bytes == null
            ? DefaultCover(art: art)
            : Image.memory(
                bytes,
                fit: BoxFit.cover,
                cacheWidth: decodeSize,
                gaplessPlayback: true,
                excludeFromSemantics: true,
                errorBuilder: (context, error, stackTrace) => DefaultCover(art: art),
              ),
      ),
    );
  }
}

/// The colours of a default cover.
class DefaultCoverColors {
  factory DefaultCoverColors(String seedKey, Brightness brightness) {
    final hue = defaultCoverHue(seedKey);
    return brightness == Brightness.dark
        ? DefaultCoverColors._(
            background: [oklch(0.40, 0.06, hue), oklch(0.29, 0.06, hue + _secondHueShift)],
            disc: [oklch(0.84, 0.09, hue), oklch(0.72, 0.11, hue + _discHueShift)],
            letter: oklch(0.22, 0.05, hue),
          )
        : DefaultCoverColors._(
            background: [oklch(0.90, 0.05, hue), oklch(0.80, 0.09, hue + _secondHueShift)],
            disc: [oklch(0.60, 0.13, hue), oklch(0.46, 0.14, hue + _discHueShift)],
            letter: oklch(0.98, 0.01, hue),
          );
  }

  const DefaultCoverColors._({required this.background, required this.disc, required this.letter});

  static const double _secondHueShift = 38;
  static const double _discHueShift = 20;

  final List<Color> background;
  final List<Color> disc;
  final Color letter;

  /// CSS 145deg: from the top-left area towards the bottom-right.
  LinearGradient get backgroundGradient => LinearGradient(
    begin: const Alignment(-0.57, -1),
    end: const Alignment(0.57, 1),
    colors: background,
  );

  /// [radius] is a share of the disc's shorter side.
  RadialGradient discGradient({double radius = 1}) =>
      RadialGradient(center: const Alignment(-0.3, -0.4), radius: radius, colors: disc);
}

/// A diagonal gradient with a darker disc and the title's first letter (spec §2 and §6.20).
class DefaultCover extends StatelessWidget {
  const DefaultCover({super.key, required this.art});

  final CoverArt art;

  /// The space around the disc, as a share of the side.
  static const double discInset = 0.19;
  static const double _letterSize = 0.30;

  @override
  Widget build(BuildContext context) {
    final coverColors = DefaultCoverColors(art.seedKey, Theme.of(context).brightness);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          return DecoratedBox(
            decoration: BoxDecoration(gradient: coverColors.backgroundGradient),
            child: Padding(
              padding: EdgeInsets.all(side * discInset),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: coverColors.discGradient(),
                ),
                child: Center(
                  child: Text(
                    coverInitial(art.title),
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontFamilyFallback: AppFonts.displayFallback,
                      fontWeight: FontWeight.w700,
                      fontSize: side * _letterSize,
                      height: 1,
                      color: coverColors.letter,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
