import 'package:flutter/material.dart';

/// Fades the scrolling [child] out along an edge where more of it follows, so it goes softly under
/// a heading or buttons that stay. At its start and end nothing fades.
class FadingScrollEdges extends StatefulWidget {
  const FadingScrollEdges({
    super.key,
    this.hasTop = false,
    this.hasBottom = false,
    required this.child,
  });

  final bool hasTop;
  final bool hasBottom;
  final Widget child;

  /// How far the fade reaches into the content.
  static const double extent = 20;

  @override
  State<FadingScrollEdges> createState() => _FadingScrollEdgesState();
}

class _FadingScrollEdgesState extends State<FadingScrollEdges> {
  double _before = 0;
  double _after = 0;

  bool _follow(ScrollMetrics metrics, int depth) {
    if (depth != 0 || metrics.axis != Axis.vertical) return false;
    final before = _strength(metrics.extentBefore);
    final after = _strength(metrics.extentAfter);
    if (before != _before || after != _after) {
      setState(() {
        _before = before;
        _after = after;
      });
    }
    return false;
  }

  /// 0 with nothing more on that side, 1 once [FadingScrollEdges.extent] or more follows.
  static double _strength(double hidden) => (hidden / FadingScrollEdges.extent).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    const solid = Color(0xFF000000);
    final top = widget.hasTop ? _before : 0.0;
    final bottom = widget.hasBottom ? _after : 0.0;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) => _follow(notification.metrics, notification.depth),
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) => _follow(notification.metrics, notification.depth),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) {
            final share = (FadingScrollEdges.extent / bounds.height).clamp(0.0, 0.5);
            return LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                solid.withValues(alpha: 1 - top),
                solid,
                solid,
                solid.withValues(alpha: 1 - bottom),
              ],
              stops: [0, share, 1 - share, 1],
            ).createShader(bounds);
          },
          child: widget.child,
        ),
      ),
    );
  }
}
