import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/oklch.dart';
import '../desk_held.dart';
import '../desk_scene.dart';
import '../desk_touch.dart';
import '../desk_track.dart';

final Color computerGrey = oklch(0.58, 0.006, 250);
final Color computerGreyLight = oklch(0.76, 0.005, 250);
final Color computerInk = oklch(0.16, 0, 0);

final Color _edgeDark = oklch(0.3, 0.005, 250);
final Color _keyFace = oklch(0.66, 0.006, 250);
final Color _keyLight = oklch(0.84, 0.005, 250);
final Color _keyFaceDown = oklch(0.6, 0.006, 250);

/// Previous, Play, Pause and Next in the player window. All four spring back: the little screen says
/// whether the song plays.
class ComputerKeys extends StatelessWidget {
  const ComputerKeys({super.key, required this.data});

  static const double _height = 48;
  static const double _gap = 6;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final actions = data.actions;
    return SizedBox(
      height: _height,
      child: Row(
        spacing: _gap,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildKey(AppIcons.skipPrevious, l10n.previous, actions.previous),
          _buildKey(AppIcons.playArrow, l10n.play, () {
            if (!data.isPlaying) actions.playPause();
          }),
          _buildKey(AppIcons.pause, l10n.pause, () {
            if (data.isPlaying) actions.playPause();
          }),
          _buildKey(AppIcons.skipNext, l10n.next, actions.next),
        ],
      ),
    );
  }

  Widget _buildKey(IconData icon, String label, VoidCallback onPressed) => Expanded(
    child: ComputerKey(
      label: label,
      onPressed: onPressed,
      child: Icon(icon, size: 26, fill: 1, color: computerInk),
    ),
  );
}

/// A raised grey key that looks pushed in while it is pressed.
class ComputerKey extends StatelessWidget {
  const ComputerKey({
    super.key,
    required this.label,
    required this.onPressed,
    this.face,
    this.light,
    this.padding = EdgeInsets.zero,
    this.movesPicture = true,
    required this.child,
  });

  static const _pushed = Offset(1, 1);

  /// See [DeskKey.label].
  final String? label;

  final VoidCallback onPressed;

  /// The colours while it is up, when it is not as light as the player's keys.
  final Color? face;
  final Color? light;

  final EdgeInsets padding;

  /// Whether [child] goes down with the key.
  final bool movesPicture;

  final Widget child;

  @override
  Widget build(BuildContext context) => DeskKey(
    label: label,
    onPressed: onPressed,
    cornerRadius: 0,
    builder: (context, isPressed) => ComputerBevel(
      isRaised: !isPressed,
      color: isPressed ? _keyFaceDown : face ?? _keyFace,
      light: isPressed ? _keyLight : light ?? _keyLight,
      padding: padding,
      child: Transform.translate(
        offset: isPressed && movesPicture ? _pushed : Offset.zero,
        child: Center(widthFactor: 1, child: child),
      ),
    ),
  );
}

/// The sunken line under the little screen, with a raised thumb where the song is. A tap anywhere on
/// it jumps there.
class ComputerSeekBar extends StatelessWidget {
  const ComputerSeekBar({super.key, required this.data});

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => DeskDragArea(
    data: data,
    // The thumb's middle is under the finger.
    track: DeskInsetLineTrack(inset: ComputerSeekPainter.thumb.width / 2),
    isSpoken: true,
    child: DeskHeld(
      builder: (context, isHeld) => RepaintBoundary(
        child: CustomPaint(
          size: Size.fromHeight(ComputerSeekPainter.thumb.height),
          painter: ComputerSeekPainter(progress: data.progress, isHeld: isHeld),
        ),
      ),
    ),
  );
}

class ComputerSeekPainter extends CustomPainter {
  ComputerSeekPainter({required this.progress, required this.isHeld})
    : super(repaint: Listenable.merge([progress, isHeld]));

  static const thumb = Size(18, 24);
  static const double _lineHeight = 12;

  final ValueListenable<DeskProgress> progress;
  final ValueListenable<bool> isHeld;

  /// Where the thumb is on a bar of [size].
  Rect thumbOn(Size size) => Offset((size.width - thumb.width) * progress.value.share, 0) & thumb;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Rect.fromLTWH(0, (size.height - _lineHeight) / 2, size.width, _lineHeight);
    final inside = line.deflate(ComputerBevel.edge);
    canvas.drawRect(
      Rect.fromLTWH(inside.left, inside.top, inside.width * progress.value.share, inside.height),
      Paint()..color = oklch(0.32, 0.1, 265),
    );
    _paintEdges(canvas, line, isRaised: false, light: computerGreyLight);
    final now = thumbOn(size);
    canvas.drawRect(now, Paint()..color = _keyFace);
    _paintEdges(canvas, now, isRaised: !isHeld.value, light: _keyLight);
  }

  @override
  bool shouldRepaint(ComputerSeekPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.isHeld != isHeld;
}

/// A box that stands out of the grey or is pressed into it, by a light and a dark edge.
class ComputerBevel extends StatelessWidget {
  const ComputerBevel({
    super.key,
    required this.isRaised,
    this.color,
    this.light,
    required this.padding,
    required this.child,
  });

  static const double edge = 2;

  final bool isRaised;
  final Color? color;

  /// The light edge, when it is another than the window's.
  final Color? light;

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BevelPainter(isRaised: isRaised, color: color, light: light ?? computerGreyLight),
    child: Padding(padding: padding, child: child),
  );
}

class _BevelPainter extends CustomPainter {
  const _BevelPainter({required this.isRaised, required this.color, required this.light});

  final bool isRaised;
  final Color? color;
  final Color light;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    if (color case final color?) canvas.drawRect(box, Paint()..color = color);
    _paintEdges(canvas, box, isRaised: isRaised, light: light);
  }

  @override
  bool shouldRepaint(_BevelPainter oldDelegate) =>
      oldDelegate.isRaised != isRaised || oldDelegate.color != color || oldDelegate.light != light;
}

void _paintEdges(Canvas canvas, Rect box, {required bool isRaised, required Color light}) {
  const edge = ComputerBevel.edge;
  final topLeft = Path()
    ..addRect(Rect.fromLTWH(box.left, box.top, box.width, edge))
    ..addRect(Rect.fromLTWH(box.left, box.top, edge, box.height));
  final bottomRight = Path()
    ..addRect(Rect.fromLTWH(box.left, box.bottom - edge, box.width, edge))
    ..addRect(Rect.fromLTWH(box.right - edge, box.top, edge, box.height));
  // The dark edge goes over the light one where they meet.
  canvas
    ..drawPath(isRaised ? topLeft : bottomRight, Paint()..color = light)
    ..drawPath(isRaised ? bottomRight : topLeft, Paint()..color = _edgeDark);
}
