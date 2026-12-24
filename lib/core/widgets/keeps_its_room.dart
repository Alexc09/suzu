import 'package:flutter/widgets.dart';

/// [child], or only its room, so that nothing moves when it comes and goes. While it is not visible
/// it can't be touched, focused or read out: `Visibility.maintain` hides it from the eye only, and
/// its buttons still work.
class KeepsItsRoom extends StatelessWidget {
  const KeepsItsRoom({super.key, required this.isVisible, required this.child});

  final bool isVisible;
  final Widget child;

  @override
  Widget build(BuildContext context) => Visibility(
    visible: isVisible,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: child,
  );
}
