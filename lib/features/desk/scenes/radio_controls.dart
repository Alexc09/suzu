import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/oklch.dart';
import '../desk_held.dart';
import '../desk_movement.dart';
import '../desk_parts.dart';
import '../desk_scene.dart';
import '../desk_touch.dart';
import '../desk_track.dart';

/// The row under the words of the old radio: a knob for off and on, two ivory keys to skip, and a
/// knob that tunes through the song.
class RadioControls extends StatelessWidget {
  const RadioControls({super.key, required this.data});

  static const double _keyGap = 16;
  static const double _sidewaysGap = 18;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final actions = data.actions;
    final gap = SizedBox(width: data.isUpright ? _keyGap : _sidewaysGap);
    return Row(
      mainAxisAlignment: data.isUpright ? MainAxisAlignment.center : MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Labelled(
          label: l10n.deskRadioOffOn,
          child: _PowerKnob(data: data),
        ),
        gap,
        _IvoryKey(icon: AppIcons.fastRewind, label: l10n.previous, onPressed: actions.previous),
        const SizedBox(width: _keyGap),
        _IvoryKey(icon: AppIcons.fastForward, label: l10n.next, onPressed: actions.next),
        gap,
        _Labelled(
          label: l10n.deskRadioTune,
          child: _TuneKnob(data: data),
        ),
      ],
    );
  }
}

const double _knobSize = 64;

/// A knob with the word printed under it. The word is part of the picture: it stays as wide as the
/// knob, and a screen reader leaves it out.
class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child});

  static const double _size = 10;
  static const double _letterSpacing = 0.14;
  static const double _height = 12;
  static const double _gap = 5;

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      child,
      const SizedBox(height: _gap),
      ExcludeSemantics(
        child: SizedBox(
          width: _knobSize,
          height: _height,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: AppFonts.body,
                fontWeight: AppFontWeights.semiBoldPlus,
                fontSize: _size,
                height: 1,
                leadingDistribution: TextLeadingDistribution.even,
                letterSpacing: _size * _letterSpacing,
                color: oklch(0.74, 0.04, 75),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

/// Points to "ON" while the song plays. A tap switches it.
class _PowerKnob extends StatelessWidget {
  const _PowerKnob({required this.data});

  static const double _onDegrees = 40;

  static double _degreesOf(DeskSceneData data) => data.isPlaying ? _onDegrees : -_onDegrees;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DeskKey(
      label: data.isPlaying ? l10n.pause : l10n.play,
      onPressed: data.actions.playPause,
      cornerRadius: _knobSize / 2,
      builder: (context, isPressed) => _Knob(
        isDown: isPressed,
        child: DeskGlide(
          data: data,
          valueOf: _degreesOf,
          duration: const Duration(milliseconds: 180),
          curve: const Cubic(0.3, 1.6, 0.5, 1),
          builder: (context, degrees) => RepaintBoundary(
            child: CustomPaint(
              painter: RadioPointerPainter(turn: degrees, degreesNow: () => degrees.value),
            ),
          ),
        ),
      ),
    );
  }
}

/// Points to where the song is. Turning it, by a drag to any side, moves through the song.
class _TuneKnob extends StatelessWidget {
  const _TuneKnob({required this.data});

  static const double _farthestDegrees = 150;

  /// The way of the finger for the whole song.
  static const double _travel = 260;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => DeskDragArea(
    data: data,
    track: const DeskKnobTrack(travel: _travel),
    isGrabbed: true,
    isSpoken: false,
    child: DeskHeld(
      builder: (context, isHeld) => ValueListenableBuilder(
        valueListenable: isHeld,
        builder: (context, isDown, pointer) => _Knob(isDown: isDown, child: pointer!),
        child: RepaintBoundary(
          child: CustomPaint(
            painter: RadioPointerPainter(
              turn: data.progress,
              degreesNow: () => (2 * data.progress.value.share - 1) * _farthestDegrees,
            ),
          ),
        ),
      ),
    ),
  );
}

/// The bakelite under a pointer.
class _Knob extends StatelessWidget {
  const _Knob({required this.isDown, required this.child});

  static const double _downScale = 0.96;

  final bool isDown;
  final Widget child;

  @override
  Widget build(BuildContext context) => Transform.scale(
    scale: isDown ? _downScale : 1,
    child: SizedBox.square(
      dimension: _knobSize,
      child: CustomPaint(
        painter: _KnobPainter(isDown: isDown),
        child: child,
      ),
    ),
  );
}

/// A knob with the light from the upper left.
class _KnobPainter extends CustomPainter {
  const _KnobPainter({required this.isDown});

  /// Where the light falls, as shares of the size; CSS goes on to the farthest corner.
  static const double _lightX = 0.4;
  static const double _lightY = 0.35;
  static const double _lightLineOpacity = 0.12;

  final bool isDown;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final circle = RRect.fromRectAndRadius(box, Radius.circular(size.width / 2));
    paintDeskShadow(canvas, circle, y: isDown ? 1 : 4, blur: isDown ? 4 : 10, opacity: 0.6);
    final light = Offset(size.width * _lightX, size.height * _lightY);
    final reach = math.sqrt(math.pow(1 - _lightX, 2) + math.pow(1 - _lightY, 2)) * size.width;
    canvas.drawRRect(
      circle,
      Paint()
        ..shader = RadialGradient(
          colors: [oklch(0.38, 0.02, 60), oklch(0.17, 0.01, 50)],
        ).createShader(Rect.fromCircle(center: light, radius: reach)),
    );
    if (isDown) {
      paintDeskInnerShadow(
        canvas,
        circle,
        y: 2,
        blur: 6,
        color: Colors.black.withValues(alpha: 0.5),
      );
    } else {
      paintDeskLightLine(canvas, circle, opacity: _lightLineOpacity);
    }
  }

  @override
  bool shouldRepaint(_KnobPainter oldDelegate) => oldDelegate.isDown != isDown;
}

/// The light mark on a knob, turned around its middle. 0 degrees points up, more is clockwise.
class RadioPointerPainter extends CustomPainter {
  RadioPointerPainter({required this.turn, required this.degreesNow}) : super(repaint: turn);

  static const _mark = Size(4, 15);
  static const double _top = 7;

  /// Tells when [degreesNow] may have changed.
  final Listenable turn;
  final double Function() degreesNow;

  @override
  void paint(Canvas canvas, Size size) => canvas
    ..save()
    ..translate(size.width / 2, size.height / 2)
    ..rotate(degreesNow() * math.pi / 180)
    ..drawRRect(
      RRect.fromRectAndRadius(
        Offset(-_mark.width / 2, _top - size.height / 2) & _mark,
        const Radius.circular(2),
      ),
      Paint()..color = oklch(0.78, 0.05, 75),
    )
    ..restore();

  @override
  bool shouldRepaint(RadioPointerPainter oldDelegate) => oldDelegate.turn != turn;
}

class _IvoryKey extends StatelessWidget {
  const _IvoryKey({required this.icon, required this.label, required this.onPressed});

  static const _size = Size(64, 52);
  static const double _top = 4;
  static const double _downBy = 3;

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _top),
    child: DeskKey(
      label: label,
      onPressed: onPressed,
      builder: (context, isPressed) => Transform.translate(
        offset: Offset(0, isPressed ? _downBy : 0),
        child: SizedBox.fromSize(
          size: _size,
          child: CustomPaint(
            painter: _IvoryPainter(isDown: isPressed),
            child: Icon(icon, size: 26, fill: 1, color: oklch(0.3, 0.04, 55)),
          ),
        ),
      ),
    ),
  );
}

class _IvoryPainter extends CustomPainter {
  const _IvoryPainter({required this.isDown});

  final bool isDown;

  @override
  void paint(Canvas canvas, Size size) {
    final key = RRect.fromRectAndCorners(
      Offset.zero & size,
      topLeft: const Radius.circular(6),
      topRight: const Radius.circular(6),
      bottomLeft: const Radius.circular(9),
      bottomRight: const Radius.circular(9),
    );
    if (!isDown) paintDeskShadow(canvas, key, y: 7, blur: 12, opacity: 0.45);
    canvas
      ..drawRRect(key.shift(Offset(0, isDown ? 1 : 4)), Paint()..color = oklch(0.52, 0.04, 65))
      ..drawRRect(
        key,
        Paint()
          ..shader = deskGradient(
            key.outerRect,
            180,
            isDown
                ? [oklch(0.78, 0.035, 80), oklch(0.84, 0.03, 85)]
                : [oklch(0.9, 0.03, 85), oklch(0.8, 0.035, 80)],
          ),
      );
    if (isDown) {
      paintDeskInnerShadow(canvas, key, y: 2, blur: 6, color: oklch(0.35, 0.05, 60, 0.5));
    } else {
      paintDeskLightLine(canvas, key, opacity: 0.6);
    }
  }

  @override
  bool shouldRepaint(_IvoryPainter oldDelegate) => oldDelegate.isDown != isDown;
}
