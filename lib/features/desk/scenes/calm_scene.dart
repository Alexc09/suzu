import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/format/clock_time_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/oklch.dart';
import '../desk_parts.dart';
import '../desk_scene.dart';

/// The cover, a large clock and a slow glow in the cover's colour. Measures: tonal-desk.css.
const calmScene = DeskScene(id: 'calm', name: _name, backdrop: _backdrop, build: _build);

String _name(AppLocalizations l10n) => l10n.deskSceneCalm;

Decoration _backdrop(DeskSceneData data) => BoxDecoration(color: oklch(0.16, 0.025, data.hue));

Widget _build(BuildContext context, DeskSceneData data) {
  final isUpright = data.isUpright;
  final words = DeskWords(
    data: data,
    titleColor: oklch(0.95, 0.015, data.hue),
    isCentered: isUpright,
    below: [
      const SizedBox(height: 22),
      _ProgressBar(data: data),
      const SizedBox(height: 10),
      DeskTime(progress: data.progress, isCentered: isUpright),
    ],
  );
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fromRect(
        rect: isUpright
            ? const Rect.fromLTWH(-103, 37, 618, 618)
            : const Rect.fromLTWH(-165, -165, 732, 732),
        child: _Glow(data: data),
      ),
      Positioned(
        left: isUpright ? 56 : 64,
        top: isUpright ? 168 : 56,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_coverRadius),
            boxShadow: [deskShadow(y: 22, blur: 60, opacity: 0.55)],
          ),
          child: DeskCover(data: data, size: 300, radius: _coverRadius),
        ),
      ),
      // Large text makes the clock grow upwards, away from the cover and the words.
      if (isUpright)
        Positioned(
          left: 20,
          right: 20,
          bottom: 915 - 146,
          child: _Clock(data: data),
        )
      else
        Positioned(
          left: 418,
          right: 60,
          bottom: 412 - 124,
          child: _Clock(data: data),
        ),
      if (isUpright)
        Positioned(
          left: 36,
          right: 36,
          top: 508,
          bottom: 140,
          child: DeskShrinkToFit(width: 340, alignment: Alignment.topCenter, child: words),
        )
      else
        Positioned(
          left: 418,
          right: 60,
          top: 162,
          bottom: 24,
          child: DeskShrinkToFit(width: 437, alignment: Alignment.topLeft, child: words),
        ),
    ],
  );
}

const double _coverRadius = 28;

class _Clock extends StatelessWidget {
  const _Clock({required this.data});

  static const double _size = 54;

  /// The clock is large already, and more would run into the buttons above it.
  static const double _largestTextScale = 1.4;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ValueListenableBuilder(
      valueListenable: data.clock,
      builder: (context, now, _) => Text(
        formatClockTime(context, now),
        maxLines: 1,
        textAlign: data.isUpright ? TextAlign.center : TextAlign.left,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _largestTextScale),
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontFamilyFallback: AppFonts.displayFallback,
          fontWeight: FontWeight.w500,
          fontSize: _size,
          height: 1,
          leadingDistribution: TextLeadingDistribution.even,
          letterSpacing: -0.02 * _size,
          fontFeatures: AppFonts.tabularFigures,
          color: oklch(0.86, 0.025, data.hue),
        ),
      ),
    ),
  );
}

/// How far the song is; it moves with the time text, about once a second.
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.data});

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: const Size.fromHeight(4),
      painter: _BarPainter(progress: data.progress, color: oklch(0.82, 0.08, data.hue)),
    ),
  );
}

class _BarPainter extends CustomPainter {
  _BarPainter({required this.progress, required this.color}) : super(repaint: progress);

  final ValueListenable<DeskProgress> progress;
  final Color color;

  static final Color _track = Colors.white.withValues(alpha: 0.14);

  @override
  void paint(Canvas canvas, Size size) {
    final round = Radius.circular(size.height / 2);
    final whole = Offset.zero & size;
    canvas.drawRRect(RRect.fromRectAndRadius(whole, round), Paint()..color = _track);
    final done = Rect.fromLTWH(0, 0, size.width * progress.value.share, size.height);
    canvas.drawRRect(RRect.fromRectAndRadius(done, round), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Light in the cover's colour that slowly breathes; paler and still while nothing moves.
class _Glow extends StatelessWidget {
  const _Glow({required this.data});

  /// In and out.
  static const _breath = Duration(seconds: 20);

  /// The edge of the light is so soft that these few steps are not seen.
  static const _stepsPerSecond = 8;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => DeskSteps(
    isMoving: data.isMoving,
    period: _breath,
    stepsPerSecond: _stepsPerSecond,
    builder: (context, share) => RepaintBoundary(
      child: CustomPaint(
        painter: _GlowPainter(share: share, hue: data.hue, isPlaying: data.isPlaying),
      ),
    ),
  );
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.share, required this.hue, required this.isPlaying})
    : super(repaint: share);

  final ValueListenable<double> share;
  final double hue;
  final bool isPlaying;

  /// CSS sizes the gradient to the farthest corner of its square: 0.707 of the side, clear at 62%.
  static const double _clearShare = 0.7071 * 0.62;
  static const double _strength = 0.5;
  static const double _pausedOpacity = 0.55;
  static const double _smallestScale = 0.9;
  static const double _largestScale = 1.06;
  static const double _lowestOpacity = 0.75;

  @override
  void paint(Canvas canvas, Size size) {
    final wave = 1 - (2 * share.value - 1).abs();
    final breath = Curves.easeInOut.transform(wave);
    final scale = _smallestScale + (_largestScale - _smallestScale) * breath;
    final opacity = isPlaying ? _lowestOpacity + (1 - _lowestOpacity) * breath : _pausedOpacity;
    final circle = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width * _clearShare * scale,
    );
    canvas.drawCircle(
      circle.center,
      circle.width / 2,
      Paint()
        ..shader = RadialGradient(
          colors: [oklch(0.46, 0.09, hue, _strength * opacity), oklch(0.46, 0.09, hue, 0)],
        ).createShader(circle),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter oldDelegate) =>
      oldDelegate.share != share || oldDelegate.hue != hue || oldDelegate.isPlaying != isPlaying;
}
