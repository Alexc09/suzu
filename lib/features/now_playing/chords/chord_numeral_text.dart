import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/chords/chord_timeline.dart';
import '../../../data/chords/chord_numerals.dart';
import 'chord_colors.dart';
import 'chord_name_text.dart';
import 'shown_chords.dart';
import 'spoken_chord.dart';

/// Overview › Table with "Both": [name], and under it the chord's number in the key. Both have
/// places as high for every chord, so nothing moves when the chord changes. Without the numbers only
/// [name].
class NumberedName extends StatelessWidget {
  const NumberedName({
    super.key,
    required this.chords,
    required this.item,
    required this.numeralSize,
    this.numeralInset = 0,
    this.alignment = Alignment.centerLeft,
    required this.name,
  });

  final ShownChords chords;
  final TimelineChord item;
  final double numeralSize;

  /// From the left, so that it stands under the first letter of a large name, which has room beside it.
  final double numeralInset;
  final Alignment alignment;

  /// Give it a fixed height when [ShownChords.hasNumeralsBelow].
  final Widget name;

  /// How high the place of a name is, as a share of its size: enough for every kind of chord.
  static const double nameHeight = 1.16;
  static const double _numeralHeight = 1.2;

  /// A numeral that would be smaller leaves something out.
  static const double _smallestNumeral = 10;

  @override
  Widget build(BuildContext context) {
    if (!chords.hasNumeralsBelow) return name;
    final numeral = chords.numeralOf(item);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        name,
        SizedBox(
          height: numeralSize * _numeralHeight,
          child: numeral == null
              ? null
              : Semantics(
                  label: spokenNumeral(AppLocalizations.of(context), numeral),
                  excludeSemantics: true,
                  child: Padding(
                    padding: EdgeInsets.only(left: numeralInset),
                    child: LayoutBuilder(
                      builder: (context, constraints) => _drawn(
                        _isReadable(numeral, constraints.maxWidth)
                            ? numeral.text
                            : numeral.shortText,
                        ChordColors.of(context).pale,
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  bool _isReadable(ChordNumeral numeral, double room) {
    final width = ChordNameText.widthOf(numeral.text, AppChordsText.numeral(numeralSize));
    return numeralSize * room / width >= _smallestNumeral;
  }

  Widget _drawn(String text, Color color) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: Text.rich(
      TextSpan(
        children: chordTextSpans(text, size: numeralSize, color: color),
      ),
      style: AppChordsText.numeral(numeralSize).copyWith(color: color),
      maxLines: 1,
      softWrap: false,
      textScaler: TextScaler.noScaling,
    ),
  );
}
