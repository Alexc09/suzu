import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import 'glass_drop.dart';
import 'glass_scope.dart';
import 'glass_values.dart';

/// The row of 2 to 4 words where one is picked ("Off · Short · Long"). The drop slides under the
/// words, so it never needs a lens.
class GlassChoice<T> extends StatefulWidget {
  const GlassChoice({
    super.key,
    required this.options,
    required this.picked,
    required this.onPicked,
    this.fillsWidth = true,
  });

  /// Each value with its word, in the order shown.
  final List<(T, String)> options;

  /// Null: nothing is picked.
  final T? picked;

  /// Null turns the row off.
  final ValueChanged<T>? onPicked;

  /// True: equal parts of the full width (sheets). False: only as wide as the words (settings rows).
  final bool fillsWidth;

  @override
  State<GlassChoice<T>> createState() => _GlassChoiceState<T>();
}

class _GlassChoiceState<T> extends State<GlassChoice<T>> {
  bool _isPressed = false;

  static const double _radius = 24;
  static const double _wordHeight = 44;
  static const double _wordSidePadding = 8;
  static const double _looseWordSidePadding = 14;
  static const double _disabledOpacity = 0.38;

  @override
  Widget build(BuildContext context) {
    final isGlass = GlassHost.programsOf(context) != null;
    final isEnabled = widget.onPicked != null;
    final controls = GlassControlColors.of(context);
    // 44 high to look at, 48 to touch.
    const touchMargin = (AppSizes.minTouchTarget - _wordHeight) / 2;
    final row = TweenAnimationBuilder<double>(
      tween: Tween(end: _isPressed ? GlassDropSizes.choicePressedGrowth : 0),
      duration: AppMotion.isReduced(context) ? Duration.zero : AppMotion.bouncy.settleDuration,
      curve: AppMotion.bouncy.curve,
      builder: (context, growth, words) =>
          GlassDropField(kind: GlassDropKind.choice, growth: growth, child: words!),
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: widget.fillsWidth ? MainAxisSize.max : MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (value, word) in widget.options)
              Flexible(
                fit: widget.fillsWidth ? FlexFit.tight : FlexFit.loose,
                child: _word(controls, value, word, touchMargin),
              ),
          ],
        ),
      ),
    );
    return Opacity(
      opacity: isEnabled ? 1 : _disabledOpacity,
      child: Stack(
        children: [
          Positioned.fill(
            top: touchMargin,
            bottom: touchMargin,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: controls.well,
                borderRadius: BorderRadius.circular(_radius),
                border: isGlass
                    ? Border.all(
                        color: controls.tone.hairline(controls.colors),
                        width: GlassLayers.hairlineWidth,
                      )
                    : null,
              ),
            ),
          ),
          Material(type: MaterialType.transparency, child: row),
        ],
      ),
    );
  }

  Widget _word(GlassControlColors controls, T value, String word, double touchMargin) {
    final isPicked = value == widget.picked;
    final onPicked = widget.onPicked;
    return Semantics(
      button: true,
      selected: isPicked,
      enabled: onPicked != null,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(_radius),
        onTap: onPicked == null ? null : () => onPicked(value),
        onHighlightChanged: (isPressed) => setState(() => _isPressed = isPressed),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: GlassDropSizes.choiceInset,
            vertical: touchMargin + GlassDropSizes.choiceInset,
          ),
          child: GlassDropTarget(
            isPicked: isPicked,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: _wordHeight - 2 * GlassDropSizes.choiceInset,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal:
                      (widget.fillsWidth ? _wordSidePadding : _looseWordSidePadding) -
                      GlassDropSizes.choiceInset,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    word,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      // The same weight picked or not, so the words never move.
                      fontWeight: const FontWeight(550),
                      fontVariations: const [FontVariation.weight(550)],
                      color: isPicked ? controls.colors.onSecondaryContainer : controls.choiceWord,
                    ),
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
