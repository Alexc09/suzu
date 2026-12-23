import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Lets a button that removes or closes something in place ignore the second tap of a double tap:
/// by then something else has moved under the finger. Put once at the root of the app; the button
/// calls [ignoreSecondTap].
class DoubleTapGuard extends StatefulWidget {
  const DoubleTapGuard({super.key, required this.child});

  final Widget child;

  /// Call it in the tap's own handler, before the content moves. A finger that comes down anywhere
  /// within [kDoubleTapTimeout] of that tap does nothing; every later one works at once. After a
  /// tap of a screen reader or a key it changes nothing.
  static void ignoreSecondTap(BuildContext context) =>
      context.findAncestorStateOfType<_DoubleTapGuardState>()?._ignoreSecondTap();

  @override
  State<DoubleTapGuard> createState() => _DoubleTapGuardState();
}

class _DoubleTapGuardState extends State<DoubleTapGuard> {
  /// The touch events' own times, so a slow frame between the two taps does not count.
  Duration? _lastUp;
  Duration? _ignoredAfter;

  void _ignoreSecondTap() => _ignoredAfter = _lastUp;

  bool _isSecondTap(PointerDownEvent event) {
    final firstTap = _ignoredAfter;
    if (firstTap == null) return false;
    final gap = event.timeStamp - firstTap;
    // Events without a time (tests) are never a double tap.
    return gap > Duration.zero && gap < kDoubleTapTimeout;
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerUp: (event) => _lastUp = event.timeStamp,
    child: RawGestureDetector(
      excludeFromSemantics: true,
      gestures: {
        _SecondTapRecognizer: GestureRecognizerFactoryWithHandlers<_SecondTapRecognizer>(
          () => _SecondTapRecognizer(isSecondTap: _isSecondTap),
          (_) {},
        ),
      },
      child: widget.child,
    ),
  );
}

/// Wins a second tap at once, so that no button below gets it. Takes no part in any other touch.
class _SecondTapRecognizer extends EagerGestureRecognizer {
  _SecondTapRecognizer({required this.isSecondTap});

  final bool Function(PointerDownEvent event) isSecondTap;

  @override
  bool isPointerAllowed(PointerDownEvent event) =>
      isSecondTap(event) && super.isPointerAllowed(event);
}
