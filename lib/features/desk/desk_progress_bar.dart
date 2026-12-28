import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'desk_scene.dart';

/// How far the song is, as a line that fills from the left. It takes the width it gets and moves
/// with the song's position, about once a second; it paints alone.
class DeskProgressBar extends StatelessWidget {
  const DeskProgressBar({
    super.key,
    required this.progress,
    required this.height,
    required this.color,
    this.trackColor,
    this.glow,
    this.hasRoundEnds = true,
  });

  final ValueListenable<DeskProgress> progress;
  final double height;
  final Color color;

  /// The part still to come; null leaves it empty.
  final Color? trackColor;

  /// Light around the filled part.
  final BoxShadow? glow;

  final bool hasRoundEnds;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.fromHeight(height),
      painter: DeskProgressPainter(
        progress: progress,
        color: color,
        trackColor: trackColor,
        glow: glow,
        hasRoundEnds: hasRoundEnds,
      ),
    ),
  );
}

class DeskProgressPainter extends CustomPainter {
  DeskProgressPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.glow,
    required this.hasRoundEnds,
  }) : super(repaint: progress);

  final ValueListenable<DeskProgress> progress;
  final Color color;
  final Color? trackColor;
  final BoxShadow? glow;
  final bool hasRoundEnds;

  @override
  void paint(Canvas canvas, Size size) {
    final corner = hasRoundEnds ? Radius.circular(size.height / 2) : Radius.zero;
    if (trackColor case final trackColor?) {
      final whole = RRect.fromRectAndRadius(Offset.zero & size, corner);
      canvas.drawRRect(whole, Paint()..color = trackColor);
    }
    final done = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width * progress.value.share, size.height),
      corner,
    );
    if (glow case final glow?) canvas.drawRRect(done, glow.toPaint());
    canvas.drawRRect(done, Paint()..color = color);
  }

  @override
  bool shouldRepaint(DeskProgressPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.glow != glow ||
      oldDelegate.hasRoundEnds != hasRoundEnds;
}
