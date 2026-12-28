import 'package:flutter/material.dart';

/// One move of a slider without steps, as a share of the whole: the same as Flutter's slider on each
/// platform.
double sliderStepShare(TargetPlatform platform) => switch (platform) {
  TargetPlatform.iOS || TargetPlatform.macOS => 0.1,
  _ => 0.05,
};

/// Makes the Flutter slider in [child] one part for the screen reader, as large as the slider, with
/// its name, value and moves.
///
/// A [MergeSemantics] around the slider must not do this: Flutter's slider sits in an
/// [OverlayPortal], whose part Flutter 3.44.1 sends on every new value although it is merged. It names
/// parts that were never sent, which can empty the whole app for VoiceOver until a restart
/// (flutter/flutter#194541).
class SliderAsOnePart extends StatelessWidget {
  const SliderAsOnePart({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    required this.valueText,
    required this.focusNode,
    required this.onMove,
    required this.child,
  });

  final String label;
  final double value;
  final double min;
  final double max;

  /// The slider's own: one move is then one step of it.
  final int? divisions;
  final String Function(double value) valueText;

  /// The slider's own.
  final FocusNode focusNode;

  /// The screen reader moves the slider to a value; null: it can't be moved.
  final ValueChanged<double>? onMove;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final divisions = this.divisions;
    final stepShare = divisions == null
        ? sliderStepShare(Theme.of(context).platform)
        : 1 / divisions;
    final step = stepShare * (max - min);
    final more = (value + step).clamp(min, max);
    final less = (value - step).clamp(min, max);
    final onMove = this.onMove;
    final canMove = onMove != null;
    return ListenableBuilder(
      listenable: focusNode,
      builder: (context, child) => Semantics(
        container: true,
        excludeSemantics: true,
        slider: true,
        enabled: canMove,
        focusable: canMove,
        focused: canMove && focusNode.hasFocus,
        label: label,
        value: valueText(value),
        increasedValue: valueText(more),
        decreasedValue: valueText(less),
        onIncrease: canMove ? () => onMove(more) : null,
        onDecrease: canMove ? () => onMove(less) : null,
        onFocus: canMove ? focusNode.requestFocus : null,
        child: child,
      ),
      child: child,
    );
  }
}
