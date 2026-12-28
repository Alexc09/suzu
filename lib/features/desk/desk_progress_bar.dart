import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_motion.dart';
import 'desk_scene.dart';

/// How far the song is, as a line that fills from the left. It takes the width it gets and moves
/// with the song's position, about once a second; it paints alone.
class DeskProgressBar extends StatefulWidget {
  const DeskProgressBar({
    super.key,
    required this.progress,
    required this.height,
    required this.color,
    this.trackColor,
    this.glow,
    this.hasRoundEnds = true,
    this.dotColor,
    this.dotShadow,
  });

  final ValueListenable<DeskProgress> progress;
  final double height;
  final Color color;

  /// The part still to come; null leaves it empty.
  final Color? trackColor;

  /// Light around the filled part.
  final BoxShadow? glow;

  final bool hasRoundEnds;

  /// A round dot where the song is, larger while a finger drags it; null for none.
  final Color? dotColor;
  final BoxShadow? dotShadow;

  @override
  State<DeskProgressBar> createState() => _DeskProgressBarState();
}

class _DeskProgressBarState extends State<DeskProgressBar> with SingleTickerProviderStateMixin {
  static const Duration _dotGrowth = Duration(milliseconds: 120);

  late final AnimationController _held = AnimationController(
    vsync: this,
    duration: _dotGrowth,
    value: widget.progress.value.isHeld ? 1 : 0,
  );

  @override
  void initState() {
    super.initState();
    widget.progress.addListener(_followFinger);
  }

  @override
  void didUpdateWidget(DeskProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress == widget.progress) return;
    oldWidget.progress.removeListener(_followFinger);
    widget.progress.addListener(_followFinger);
    _followFinger();
  }

  void _followFinger() {
    if (widget.dotColor == null) return;
    final target = widget.progress.value.isHeld ? 1.0 : 0.0;
    if (AppMotion.isReduced(context)) {
      _held.value = target;
    } else {
      _held.animateTo(target);
    }
  }

  @override
  void dispose() {
    widget.progress.removeListener(_followFinger);
    _held.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.fromHeight(widget.height),
      painter: DeskProgressPainter(
        progress: widget.progress,
        held: _held,
        color: widget.color,
        trackColor: widget.trackColor,
        glow: widget.glow,
        hasRoundEnds: widget.hasRoundEnds,
        dotColor: widget.dotColor,
        dotShadow: widget.dotShadow,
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
    required this.held,
    required this.dotColor,
    required this.dotShadow,
  }) : super(repaint: Listenable.merge([progress, held]));

  static const double _dotRadius = 7;
  static const double _heldDotScale = 1.6;

  final ValueListenable<DeskProgress> progress;

  /// From 0 to 1 when a finger takes the dot.
  final Animation<double> held;
  final Color color;
  final Color? trackColor;
  final BoxShadow? glow;
  final bool hasRoundEnds;
  final Color? dotColor;
  final BoxShadow? dotShadow;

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
    if (dotColor case final dotColor?) {
      final middle = Offset(done.right, size.height / 2);
      final radius = _dotRadius * (1 + (_heldDotScale - 1) * held.value);
      if (dotShadow case final shadow?) {
        canvas.drawCircle(middle + shadow.offset, radius, shadow.toPaint());
      }
      canvas.drawCircle(middle, radius, Paint()..color = dotColor);
    }
  }

  @override
  bool shouldRepaint(DeskProgressPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.glow != glow ||
      oldDelegate.hasRoundEnds != hasRoundEnds ||
      oldDelegate.held != held ||
      oldDelegate.dotColor != dotColor ||
      oldDelegate.dotShadow != dotShadow;
}
