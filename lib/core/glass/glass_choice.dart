import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../widgets/chord_sign.dart';
import '../widgets/chord_sign_text.dart';
import '../widgets/whole_words.dart';
import 'glass_drop.dart';
import 'glass_scope.dart';
import 'glass_values.dart';

/// What a choice's drop lies in.
abstract final class GlassChoiceWell {
  static const double radius = 24;

  static BoxDecoration decorationOf(BuildContext context) {
    final controls = GlassControlColors.of(context);
    return BoxDecoration(
      color: controls.well,
      borderRadius: BorderRadius.circular(radius),
      border: GlassHost.programsOf(context) == null
          ? null
          : Border.all(
              color: controls.tone.hairline(controls.colors),
              width: GlassLayers.hairlineWidth,
            ),
    );
  }
}

/// The 2 to 4 words in a row, or stacked, where one is picked ("Off · Short · Long"). The drop
/// slides under the words, so it never needs a lens.
class GlassChoice<T> extends StatefulWidget {
  const GlassChoice({
    super.key,
    required this.options,
    required this.picked,
    required this.onPicked,
    this.fillsWidth = true,
    this.isStacked = false,
    this.semanticLabel,
    this.detailOf,
    this.spokenOf,
  });

  /// Each value with its word, in the order shown. A word that is only a chord sign ("♭") is drawn:
  /// the app's fonts have none, and those of the phone are tiny.
  final List<(T, String)> options;

  /// Null: nothing is picked.
  final T? picked;

  /// Null turns the row off.
  final ValueChanged<T>? onPicked;

  /// True: equal parts of the full width (sheets). False: only as wide as the words (settings rows).
  final bool fillsWidth;

  /// The words stand one under the other, each as wide as the whole choice (large text). Only with
  /// [fillsWidth].
  final bool isStacked;

  /// What the whole row is about, for the screen reader ("Open the app on").
  final String? semanticLabel;

  /// A paler number after the word ("Normal −14"). The words are then 13 px.
  final String Function(T value)? detailOf;

  /// For the screen reader, in place of a word that is only a sign ("♭").
  final String Function(T value)? spokenOf;

  @override
  State<GlassChoice<T>> createState() => _GlassChoiceState<T>();
}

class _GlassChoiceState<T> extends State<GlassChoice<T>> {
  bool _isPressed = false;

  static const double _radius = GlassChoiceWell.radius;
  static const double _wordHeight = 44;
  static const double _wordSidePadding = 8;
  static const double _looseWordSidePadding = 12;
  static const double _looseWordMinWidth = AppSizes.minTouchTarget;
  static const double _detailedWordSidePadding = 6;
  static const double _detailedFontSize = 13;
  static const double _detailOpacity = 0.75;
  static const double _oneLineMaxScale = 1.15;
  static const double _disabledOpacity = 0.38;

  @override
  Widget build(BuildContext context) {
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
      child: widget.isStacked
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (value, word) in widget.options)
                  _word(controls, value, word, touchMargin),
              ],
            )
          : IntrinsicHeight(
              child: Row(
                mainAxisSize: widget.fillsWidth ? MainAxisSize.max : MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (value, word) in widget.options)
                    Flexible(
                      flex: widget.fillsWidth ? 1 : _looseShare(word),
                      fit: widget.fillsWidth ? FlexFit.tight : FlexFit.loose,
                      child: _word(controls, value, word, touchMargin),
                    ),
                ],
              ),
            ),
    );
    return Semantics(
      container: widget.semanticLabel != null,
      explicitChildNodes: widget.semanticLabel != null,
      label: widget.semanticLabel,
      child: Opacity(
        opacity: isEnabled ? 1 : _disabledOpacity,
        child: Stack(
          children: [
            Positioned.fill(
              top: touchMargin,
              bottom: touchMargin,
              child: DecoratedBox(decoration: GlassChoiceWell.decorationOf(context)),
            ),
            Material(type: MaterialType.transparency, child: row),
          ],
        ),
      ),
    );
  }

  /// Room in step with the word's own width. With equal shares a long word ("Last page") breaks
  /// into lines while the short ones next to it leave room over. Large text breaks it anyway: then
  /// its longest part counts, or the single words next to it would shrink until nobody can read them.
  int _looseShare(String word) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: _wordStyle),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final text = _isLargeText ? painter.minIntrinsicWidth : painter.width;
    final width = text + 2 * _looseWordSidePadding;
    painter.dispose();
    return math.max(width, _looseWordMinWidth).ceil();
  }

  bool get _isLargeText => MediaQuery.textScalerOf(context).scale(1) > _oneLineMaxScale;

  // The same weight picked or not, so the words never move.
  TextStyle get _wordStyle => Theme.of(context).textTheme.labelLarge!.copyWith(
    fontWeight: const FontWeight(550),
    fontVariations: const [FontVariation.weight(550)],
  );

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
              constraints: BoxConstraints(
                minWidth: widget.fillsWidth
                    ? 0
                    : _looseWordMinWidth - 2 * GlassDropSizes.choiceInset,
                minHeight: _wordHeight - 2 * GlassDropSizes.choiceInset,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal:
                      (widget.detailOf != null
                          ? _detailedWordSidePadding
                          : widget.fillsWidth
                          ? _wordSidePadding
                          : _looseWordSidePadding) -
                      GlassDropSizes.choiceInset,
                ),
                child: Center(widthFactor: 1, child: _wordText(controls, value, word, isPicked)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _wordText(GlassControlColors controls, T value, String word, bool isPicked) {
    final detail = widget.detailOf?.call(value);
    final color = isPicked ? controls.colors.onSecondaryContainer : controls.choiceWord;
    if (ChordSign.of(word) case final sign?) {
      final size = MediaQuery.textScalerOf(context).scale(_wordStyle.fontSize!);
      return Semantics(
        label: widget.spokenOf?.call(value) ?? word,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ChordSignDrawing(sign, height: size, color: color),
        ),
      );
    }
    final text = Text.rich(
      TextSpan(
        text: word,
        children: [
          if (detail != null)
            TextSpan(
              // On one line the number would leave the word too little room.
              text: _isLargeText ? '\n$detail' : ' $detail',
              style: TextStyle(color: color.withValues(alpha: _detailOpacity)),
            ),
        ],
      ),
      semanticsLabel: widget.spokenOf?.call(value),
      textAlign: TextAlign.center,
      style: _wordStyle.copyWith(fontSize: detail == null ? null : _detailedFontSize, color: color),
    );
    // Several words may break into lines. A single word that is too wide (large text) shrinks
    // instead of breaking in the middle.
    final canBreak = detail == null && word.contains(' ');
    return canBreak ? WholeWords(child: text) : FittedBox(fit: BoxFit.scaleDown, child: text);
  }
}
