import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/focus_only_overlay.dart';
import '../../../core/widgets/pressable.dart';

/// The buttons of "EQ & FX" and its own sounds. A press only makes them a little smaller, with no
/// highlight; a mouse over them still shows.
class QuietButton extends StatelessWidget {
  /// Save, Copy and Clear in the bar.
  const QuietButton.inBar({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onTap,
    this.isEnabled = true,
    this.isOpen,
    this.focusNode,
  }) : _look = _Look.bar,
       minWidth = _barMinWidth,
       isSmall = false;

  /// "Edit" beside a heading.
  const QuietButton.text({super.key, required this.label, required this.onTap, this.isOpen})
    : _look = _Look.text,
      semanticLabel = null,
      isEnabled = true,
      focusNode = null,
      minWidth = 0,
      isSmall = true;

  /// The main button of a form.
  const QuietButton.filled({
    super.key,
    required this.label,
    required this.onTap,
    this.isSmall = false,
  }) : _look = _Look.filled,
       semanticLabel = null,
       isEnabled = true,
       isOpen = null,
       focusNode = null,
       minWidth = _formMinWidth;

  /// The button beside it.
  const QuietButton.tonal({
    super.key,
    required this.label,
    required this.onTap,
    this.isSmall = false,
  }) : _look = _Look.tonal,
       semanticLabel = null,
       isEnabled = true,
       isOpen = null,
       focusNode = null,
       minWidth = _formMinWidth;

  final String label;

  /// Null: the screen reader says [label].
  final String? semanticLabel;
  final VoidCallback onTap;

  /// Off: pale, and a tap does nothing. It keeps a keyboard's focus.
  final bool isEnabled;

  /// For a button that opens something in place: whether it is open.
  final bool? isOpen;
  final FocusNode? focusNode;
  final double minWidth;

  /// 40 high instead of 48, in a touch target of 48.
  final bool isSmall;
  final _Look _look;

  static const double _barMinWidth = 56;
  static const double _formMinWidth = 96;
  static const double _disabledOpacity = 0.45;
  static const double _hoverOpacity = 0.08;
  static const double _openOpacity = 0.12;
  static const double _wrappedWordsMargin = 8;
  static const double _barSide = 12;
  static const double _side = 20;
  static const double _smallSide = 16;

  static void _doNothing() {}

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (ink, ground) = switch (_look) {
      _Look.bar => (
        colors.onSecondaryContainer,
        isOpen ?? false ? colors.onSecondaryContainer.withValues(alpha: _openOpacity) : null,
      ),
      _Look.text => (colors.primary, null),
      _Look.filled => (colors.onPrimary, colors.primary),
      _Look.tonal => (colors.onSecondaryContainer, colors.secondaryContainer),
    };
    // Not an Opacity around the button: on a phone its layer cuts off the bottom of large letters.
    Color paled(Color color) =>
        isEnabled ? color : color.withValues(alpha: color.a * _disabledOpacity);
    final isInBar = _look == _Look.bar;
    final height = isSmall ? AppSizes.pillButtonSmallHeight : AppSizes.pillButtonHeight;
    return Semantics(
      container: true,
      button: true,
      enabled: isEnabled,
      expanded: isOpen,
      label: semanticLabel ?? label,
      onTap: isEnabled ? onTap : null,
      excludeSemantics: true,
      child: Pressable(
        onTap: isEnabled ? onTap : _doNothing,
        pressedScale: isEnabled ? AppMotion.pressScale : 1,
        focusNode: focusNode,
        borderRadius: AppRadii.pillRadius,
        overlay: focusOnlyOverlay(
          context,
          hover: isEnabled ? ink.withValues(alpha: _hoverOpacity) : Colors.transparent,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: (AppSizes.minTouchTarget - height) / 2),
          child: Ink(
            decoration: BoxDecoration(
              color: ground == null ? null : paled(ground),
              borderRadius: AppRadii.pillRadius,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: minWidth, minHeight: height),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isInBar
                      ? _barSide
                      : isSmall
                      ? _smallSide
                      : _side,
                  vertical: _wrappedWordsMargin,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style:
                        (isInBar ? AppEffectsText.clear : Theme.of(context).textTheme.labelLarge!)
                            .copyWith(color: paled(ink)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Look { bar, text, filled, tonal }
