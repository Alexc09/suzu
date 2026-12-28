import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/format/clock_time_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/oklch.dart';
import '../desk_movement.dart';
import '../desk_parts.dart';
import '../desk_play_sign.dart';
import '../desk_progress_bar.dart';
import '../desk_scene.dart';
import '../desk_seek_line.dart';
import '../desk_touch.dart';

/// The cover, a large clock and a slow glow in the cover's colour. Measures: tonal-desk.css.
const calmScene = DeskScene(
  id: 'calm',
  name: _name,
  backdrop: _backdrop,
  build: _build,
  hasOwnControls: true,
);

String _name(AppLocalizations l10n) => l10n.deskSceneCalm;

Decoration _backdrop(DeskSceneData data) => BoxDecoration(color: oklch(0.16, 0.025, data.hue));

Widget _build(BuildContext context, DeskSceneData data) {
  final isUpright = data.isUpright;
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
        top: isUpright ? 148 : 56,
        child: DeskKey(
          // The round button says and does the same.
          label: null,
          onPressed: data.actions.playPause,
          builder: (context, isPressed) => _Cover(data: data, isPressed: isPressed),
        ),
      ),
      Positioned(
        left: isUpright ? 20 : 418,
        right: isUpright ? 20 : 60,
        top: isUpright ? 72 : 34,
        child: _Clock(data: data),
      ),
      Positioned(
        left: isUpright ? 36 : 418,
        right: isUpright ? 36 : 60,
        top: isUpright ? 476 : 110,
        bottom: 24,
        child: _Info(data: data),
      ),
    ],
  );
}

class _Cover extends StatelessWidget {
  const _Cover({required this.data, required this.isPressed});

  static const double _radius = 28;

  final DeskSceneData data;
  final bool isPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(_radius),
      boxShadow: [deskShadow(y: 22, blur: 60, opacity: 0.55)],
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        DeskCover(data: data, size: 300, radius: _radius),
        DeskPlaySign(
          isShown: !data.isPlaying,
          isPressed: isPressed,
          iconColor: oklch(0.97, 0, 0),
          // Not blurred as the top row's glass is: a blur inside the scaled scene is a layer of its
          // own, and some phones draw those with jagged edges.
          face: CustomPaint(
            painter: DeskDiscPainter(
              fill: oklch(0.18, 0.01, 250, 0.52),
              ring: Colors.white.withValues(alpha: 0.14),
              ringWidth: 1,
              shadow: deskShadow(y: 6, blur: 20, opacity: 0.35),
            ),
          ),
        ),
      ],
    ),
  );
}

/// The words, the line, the time and the three keys. Very large text gets smaller, the keys do not.
class _Info extends StatelessWidget {
  const _Info({required this.data});

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) {
    final isUpright = data.isUpright;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: DeskShrinkToFit(
            width: isUpright ? 340 : 437,
            alignment: isUpright ? Alignment.topCenter : Alignment.topLeft,
            child: DeskWords(
              data: data,
              titleColor: oklch(0.95, 0.015, data.hue),
              isCentered: isUpright,
            ),
          ),
        ),
        const SizedBox(height: 8),
        DeskSeekLine(
          data: data,
          bar: DeskProgressBar(
            progress: data.progress,
            height: 4,
            color: oklch(0.82, 0.08, data.hue),
            trackColor: Colors.white.withValues(alpha: 0.14),
            dotColor: oklch(0.9, 0.06, data.hue),
            dotShadow: deskShadow(y: 1, blur: 4, opacity: 0.4),
          ),
        ),
        // The line says the time already.
        ExcludeSemantics(
          child: DeskTime(progress: data.progress, isCentered: isUpright),
        ),
        SizedBox(height: isUpright ? 14 : 10),
        _Keys(data: data),
      ],
    );
  }
}

/// Previous, Play or Pause, Next.
class _Keys extends StatelessWidget {
  const _Keys({required this.data});

  static const double _skipSize = 56;
  static const double _skipIconSize = 30;
  static const double _playIconSize = 40;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hue = data.hue;
    Widget skip(IconData icon, String label, VoidCallback onPressed) => _RoundKey(
      label: label,
      onPressed: onPressed,
      icon: icon,
      size: _skipSize,
      iconSize: _skipIconSize,
      iconColor: oklch(0.94, 0.015, hue),
      color: Colors.white.withValues(alpha: 0.08),
      pressedColor: Colors.white.withValues(alpha: 0.16),
      ring: Colors.white.withValues(alpha: 0.12),
    );
    return Row(
      mainAxisAlignment: data.isUpright ? MainAxisAlignment.center : MainAxisAlignment.start,
      spacing: 20,
      children: [
        skip(AppIcons.skipPrevious, l10n.previous, data.actions.previous),
        _RoundKey(
          label: data.isPlaying ? l10n.pause : l10n.play,
          onPressed: data.actions.playPause,
          icon: data.isPlaying ? AppIcons.pause : AppIcons.playArrow,
          size: data.isUpright ? 72 : 64,
          iconSize: _playIconSize,
          iconColor: oklch(0.18, 0.03, hue),
          color: oklch(0.95, 0.015, hue),
          pressedColor: oklch(0.86, 0.03, hue),
        ),
        skip(AppIcons.skipNext, l10n.next, data.actions.next),
      ],
    );
  }
}

class _RoundKey extends StatelessWidget {
  const _RoundKey({
    required this.label,
    required this.onPressed,
    required this.icon,
    required this.size,
    required this.iconSize,
    required this.iconColor,
    required this.color,
    required this.pressedColor,
    this.ring,
  });

  static const double _pressedScale = 0.93;

  final String label;
  final VoidCallback onPressed;
  final IconData icon;
  final double size;
  final double iconSize;
  final Color iconColor;
  final Color color;
  final Color pressedColor;

  /// A hairline along the edge.
  final Color? ring;

  @override
  Widget build(BuildContext context) => DeskKey(
    label: label,
    onPressed: onPressed,
    cornerRadius: size / 2,
    builder: (context, isPressed) => DeskPressScale(
      isPressed: isPressed,
      pressedScale: _pressedScale,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isPressed ? pressedColor : color,
          border: ring == null ? null : Border.all(color: ring!),
        ),
        child: Icon(icon, size: iconSize, fill: 1, color: iconColor),
      ),
    ),
  );
}

class _Clock extends StatelessWidget {
  const _Clock({required this.data});

  static const double _size = 54;

  /// The clock is large already; with more it would reach the cover or the words below it.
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
