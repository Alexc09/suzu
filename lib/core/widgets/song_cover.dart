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
  const SongCover({super.key, required this.art, required this.size, required this.radius});

  final CoverArt art;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final bytes = art.artworkBytes;
    final pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    final decodeSize = (size * pixelRatio).round();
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

/// A diagonal gradient with a darker disc and the title's first letter (spec §2 and §6.20).
class DefaultCover extends StatelessWidget {
  const DefaultCover({super.key, required this.art});

  final CoverArt art;

  static const double _discInset = 0.19;
  static const double _letterSize = 0.30;
  static const double _secondHueShift = 38;
  static const double _discHueShift = 20;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hue = defaultCoverHue(art.seedKey);
    final background = isDark
        ? [oklch(0.40, 0.06, hue), oklch(0.29, 0.06, hue + _secondHueShift)]
        : [oklch(0.90, 0.05, hue), oklch(0.80, 0.09, hue + _secondHueShift)];
    final disc = isDark
        ? [oklch(0.84, 0.09, hue), oklch(0.72, 0.11, hue + _discHueShift)]
        : [oklch(0.60, 0.13, hue), oklch(0.46, 0.14, hue + _discHueShift)];
    final letterColor = isDark ? oklch(0.22, 0.05, hue) : oklch(0.98, 0.01, hue);

    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.biggest.shortestSide;
          return DecoratedBox(
            decoration: BoxDecoration(
              // CSS 145deg: from the top-left area towards the bottom-right.
              gradient: LinearGradient(
                begin: const Alignment(-0.57, -1),
                end: const Alignment(0.57, 1),
                colors: background,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.all(side * _discInset),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: const Alignment(-0.3, -0.4),
                    radius: 1,
                    colors: disc,
                  ),
                ),
                child: Center(
                  child: Text(
                    coverInitial(art.title),
                    maxLines: 1,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontFamilyFallback: AppFonts.cjkFallback,
                      fontWeight: FontWeight.w700,
                      fontSize: side * _letterSize,
                      height: 1,
                      color: letterColor,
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
