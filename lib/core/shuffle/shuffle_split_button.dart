import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../widgets/soft_buttons.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// The Shuffle button on list pages (design 2026-12-05, prototype `T.shuffleBtnHTML`): a tonal
/// split button with 16 corners. The main part starts a plain Shuffle at once; the ▾ part, or holding the
/// main part for 500 ms (Flutter's long-press time), opens the Shuffle sheet. Both parts take
/// 48 × 48 dp touches.
class ShuffleSplitButton extends StatelessWidget {
  const ShuffleSplitButton({
    super.key,
    required this.onShuffle,
    required this.onOptions,
    this.isInBar = false,
  });

  /// Null disables the button (an empty list).
  final VoidCallback? onShuffle;
  final VoidCallback? onOptions;

  /// On the line with Sort and Filter: 48 high. Beside Play on other pages: 44 high.
  final bool isInBar;

  static const double _mainWidth = 44;
  static const double _moreWidth = 36;

  /// The design has 40; 42 and the 6 before it make a 48 touch area.
  static const double _barMainWidth = 42;
  static const double _barMoreWidth = 34;

  /// The icon sits this far right of the middle of its part.
  static const double _mainIconInset = 4;

  /// And this far left in the line's ▾ part.
  static const double _barMoreInset = 6;
  static const double _iconSize = 20;
  static const double _disabledOpacity = 0.38;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final foreground = colors.onSecondaryContainer;
    final isEnabled = onShuffle != null;
    final shuffleIcon = Icon(
      AppIcons.shuffle,
      size: _iconSize,
      color: foreground,
    );
    final height = isInBar ? SoftButtonSizes.barHeight : SoftButtonSizes.headHeight;
    final button = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Part(
          label: l10n.shuffleTitle,
          longPressHint: l10n.shuffleMoreWays,
          onTap: onShuffle,
          onLongPress: onOptions,
          isStart: true,
          height: height,
          child: Container(
            width: isInBar ? _barMainWidth : _mainWidth,
            padding: const EdgeInsets.only(left: _mainIconInset),
            alignment: Alignment.center,
            child: shuffleIcon,
          ),
        ),
        _Part(
          label: l10n.shuffleMoreWays,
          onTap: onOptions,
          isStart: false,
          height: height,
          child: Container(
            width: isInBar ? _barMoreWidth : _moreWidth,
            padding: EdgeInsets.only(right: isInBar ? _barMoreInset : 0),
            alignment: Alignment.center,
            child: Icon(AppIcons.arrowDropDown, size: _iconSize, color: foreground),
          ),
        ),
      ],
    );
    return isEnabled
        ? button
        : Opacity(opacity: _disabledOpacity, child: button);
  }
}

/// One half of the split pill, with its round end at the start or the end. Its touch area is
/// at least 48 × 48: touches just outside the pill (above, below, or past the round end) count.
class _Part extends StatelessWidget {
  const _Part({
    required this.onTap,
    required this.isStart,
    required this.height,
    required this.child,
    this.label,
    this.longPressHint,
    this.onLongPress,
  });

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool isStart;
  final double height;
  final Widget child;

  /// Read by screen readers; null when [child] shows its own text.
  final String? label;
  final String? longPressHint;

  static const Radius _round = Radius.circular(SoftButtonSizes.radius);

  @override
  Widget build(BuildContext context) {
    final radius = isStart
        ? const BorderRadius.horizontal(left: _round)
        : const BorderRadius.horizontal(right: _round);
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: label,
      onTap: onTap,
      onLongPress: onLongPress,
      onLongPressHint: onLongPress == null ? null : longPressHint,
      child: _MinTouchArea(
        // The extra width goes past the round end, away from the other half.
        alignment: isStart ? Alignment.centerRight : Alignment.centerLeft,
        child: Material(
          color: context.colors.secondaryContainer,
          borderRadius: radius,
          child: InkWell(
            excludeFromSemantics: true,
            borderRadius: radius,
            onTap: onTap,
            onLongPress: onLongPress,
            child: SizedBox(
              height: height,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Grows [child]'s touch area to 48 × 48 dp, like Material buttons do: a touch in the extra
/// space is sent to the child's centre.
class _MinTouchArea extends SingleChildRenderObjectWidget {
  const _MinTouchArea({required this.alignment, required super.child});

  final Alignment alignment;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMinTouchArea(alignment);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMinTouchArea renderObject,
  ) => renderObject.alignment = alignment;
}

class _RenderMinTouchArea extends RenderShiftedBox {
  _RenderMinTouchArea(this._alignment) : super(null);

  static const Size _minSize = Size.square(AppSizes.minTouchTarget);

  Alignment _alignment;
  set alignment(Alignment value) {
    if (value == _alignment) return;
    _alignment = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final child = this.child!;
    child.layout(constraints.loosen(), parentUsesSize: true);
    size = constraints.constrain(
      Size(
        child.size.width < _minSize.width ? _minSize.width : child.size.width,
        child.size.height < _minSize.height
            ? _minSize.height
            : child.size.height,
      ),
    );
    (child.parentData! as BoxParentData).offset = _alignment.alongOffset(
      size - child.size as Offset,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (super.hitTest(result, position: position)) return true;
    if (!size.contains(position)) return false;
    final child = this.child!;
    final center = child.size.center(Offset.zero);
    return result.addWithRawTransform(
      transform: MatrixUtils.forceToPoint(center),
      position: center,
      hitTest: (result, position) => child.hitTest(result, position: center),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _atLeast(child!.getMinIntrinsicWidth(height), _minSize.width);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _atLeast(child!.getMaxIntrinsicWidth(height), _minSize.width);

  @override
  double computeMinIntrinsicHeight(double width) =>
      _atLeast(child!.getMinIntrinsicHeight(width), _minSize.height);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _atLeast(child!.getMaxIntrinsicHeight(width), _minSize.height);

  static double _atLeast(double value, double min) => value < min ? min : value;
}
