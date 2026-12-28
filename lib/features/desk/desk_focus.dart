import 'package:flutter/material.dart';

import '../../core/theme/oklch.dart';

/// Lets the keyboard reach a part of a scene, with a ring around it while it is there.
class DeskFocus extends StatefulWidget {
  const DeskFocus({
    super.key,
    required this.isReachable,
    required this.cornerRadius,
    required this.onKey,
    required this.child,
  });

  final bool isReachable;

  /// Of [child]; the ring lies around it.
  final double cornerRadius;

  /// What it does not handle goes on to the page.
  final KeyEventResult Function(KeyEvent event) onKey;

  final Widget child;

  @override
  State<DeskFocus> createState() => _DeskFocusState();
}

class _DeskFocusState extends State<DeskFocus> {
  late final _node = FocusNode(
    debugLabel: 'DeskFocus',
    onKeyEvent: (_, event) => widget.onKey(event),
  );
  bool _hasRing = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    focusNode: _node,
    enabled: widget.isReachable,
    onShowFocusHighlight: (isShown) => setState(() => _hasRing = isShown),
    child: CustomPaint(
      foregroundPainter: _hasRing ? DeskFocusRingPainter(widget.cornerRadius) : null,
      child: widget.child,
    ),
  );
}

/// Measures: tonal-desk.css, `.dk-scene :focus-visible`.
class DeskFocusRingPainter extends CustomPainter {
  const DeskFocusRingPainter(this.cornerRadius);

  static const double _width = 3;
  static const double _gap = 3;

  final double cornerRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final around = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(cornerRadius));
    canvas.drawRRect(
      around.inflate(_gap + _width / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _width
        ..color = oklch(0.85, 0.1, 220),
    );
  }

  @override
  bool shouldRepaint(DeskFocusRingPainter oldDelegate) => oldDelegate.cornerRadius != cornerRadius;
}
