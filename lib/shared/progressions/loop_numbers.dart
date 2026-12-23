import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/chord_sign_text.dart';

/// The text styles of the page "Chord progressions" and of the editor (prototype `tonal-progs.css`).
abstract final class ProgressionText {
  static const TextStyle _display = TextStyle(
    fontFamily: AppFonts.display,
    fontFamilyFallback: AppFonts.cjkFallback,
    fontFeatures: AppFonts.tabularFigures,
    fontWeight: AppFontWeights.semiBoldPlus,
    letterSpacing: 0,
  );
  static const TextStyle _body = TextStyle(
    fontFamily: AppFonts.body,
    fontFamilyFallback: AppFonts.cjkFallback,
    letterSpacing: 0,
  );

  /// `.pi-entry.big .pi-nums`.
  static final TextStyle numbers = _display.copyWith(fontSize: 22, height: 30 / 22);

  /// `.pi-entry.loop .pi-name`: the numbers in place of a name.
  static final TextStyle numbersAsName = _display.copyWith(fontSize: 18, height: 26 / 18);

  /// `.pi-name`.
  static final TextStyle name = _body.copyWith(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
  );

  /// `.pi-count` and `.pi-minor`.
  static final TextStyle small = _body.copyWith(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
  );

  /// `.po-tok`.
  static final TextStyle step = _display.copyWith(
    fontSize: 22,
    height: 1,
    fontWeight: FontWeight.w700,
  );

  /// `.po-loop i`.
  static final TextStyle stepDash = _display.copyWith(
    fontSize: 20,
    height: 1,
    fontWeight: FontWeight.w500,
  );

  /// `.po-key`.
  static final TextStyle key = _display.copyWith(fontSize: 22, height: 1);

  /// `.po-stepbar-l`.
  static final TextStyle stepLabel = small.copyWith(fontWeight: AppFontWeights.semiBoldPlus);
}

/// "1-♭7-♭6-5", from left to right in every language, its dashes quieter. For the eye only: whoever shows
/// it says it to the screen reader.
class LoopNumbers extends StatelessWidget {
  const LoopNumbers(this.numbers, {super.key, required this.style, this.color});

  final List<String> numbers;
  final TextStyle style;

  /// Null: the usual text colour.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scaled = scaledForSigns(context, style);
    return ExcludeSemantics(
      child: Text.rich(
        TextSpan(
          children: loopNumberSpans(
            numbers,
            size: scaled.fontSize!,
            color: color ?? context.colors.onSurface,
            dashColor: context.colors.onSurfaceVariant,
          ),
        ),
        style: scaled,
        textDirection: TextDirection.ltr,
        textScaler: TextScaler.noScaling,
      ),
    );
  }
}

/// [style] at the user's text size: signs that are drawn do not grow by themselves. Show it without text
/// scaling.
TextStyle scaledForSigns(BuildContext context, TextStyle style) =>
    style.copyWith(fontSize: MediaQuery.textScalerOf(context).scale(style.fontSize!));

List<InlineSpan> loopNumberSpans(
  List<String> numbers, {
  required double size,
  required Color color,
  required Color dashColor,
}) {
  // `.pi-nums i { padding: 0 1px }`.
  const besideDash = WidgetSpan(child: SizedBox(width: 1));
  final dash = TextSpan(
    text: '-',
    style: TextStyle(color: dashColor, fontWeight: FontWeight.w500),
  );
  return [
    for (final (index, number) in numbers.indexed) ...[
      if (index > 0) ...[besideDash, dash, besideDash],
      TextSpan(
        style: TextStyle(color: color),
        children: chordTextSpans(number, size: size, color: color),
      ),
    ],
  ];
}
