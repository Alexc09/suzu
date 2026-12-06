import 'package:flutter/widgets.dart';

import '../../core/theme/app_motion.dart';

/// Slides selection mode's bars in and out (design tonal-select.css `.sel-bar`, `.sel-acts`):
/// in on the Standard spring, out in 200 ms accelerating; at once under reduced motion. While
/// hidden or sliding out, the bar takes no taps and is not read out.
class SelectionSlide extends StatefulWidget {
  const SelectionSlide({
    super.key,
    required this.isShown,
    required this.hiddenOffset,
    required this.child,
  });

  final bool isShown;

  /// Where the bar rests when hidden, in its own size: `Offset(0, -1)` above, `Offset(0, 1)`
  /// below.
  final Offset hiddenOffset;
  final Widget child;

  @override
  State<SelectionSlide> createState() => _SelectionSlideState();
}

class _SelectionSlideState extends State<SelectionSlide> with SingleTickerProviderStateMixin {
  // Design: `transition: transform 200ms cubic-bezier(.3, 0, 1, 1)` when the bar leaves.
  static const Duration _outDuration = Duration(milliseconds: 200);
  static const Curve _outCurve = Cubic(0.3, 0, 1, 1);

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.standard.settleDuration,
    reverseDuration: _outDuration,
    value: widget.isShown ? 1 : 0,
  )..addStatusListener((_) => setState(() {}));

  late final Animation<Offset> _offset = Tween(begin: widget.hiddenOffset, end: Offset.zero)
      .animate(
        CurvedAnimation(
          parent: _controller,
          curve: AppMotion.standard.curve,
          reverseCurve: _outCurve.flipped,
        ),
      );

  @override
  void didUpdateWidget(SelectionSlide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isShown == oldWidget.isShown) return;
    if (AppMotion.isReduced(context)) {
      _controller.value = widget.isShown ? 1 : 0;
    } else if (widget.isShown) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_controller.isDismissed) return const SizedBox.shrink();
    return IgnorePointer(
      ignoring: !widget.isShown,
      child: ExcludeSemantics(
        excluding: !widget.isShown,
        child: SlideTransition(position: _offset, child: widget.child),
      ),
    );
  }
}
