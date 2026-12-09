import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import 'chord_colors.dart';
import 'chord_name_text.dart';
import 'chord_table.dart';
import 'shown_chords.dart';
import 'spoken_chord.dart';

/// One beat of the table. The boxes of one chord stand close together, with round corners only at its
/// two ends; its name is in the first one, and again where a row starts.
class ChordBeatBox extends StatelessWidget {
  const ChordBeatBox({
    super.key,
    required this.chords,
    required this.chordIndex,
    required this.box,
    required this.isRowStart,
    required this.isNow,
    required this.isChordNow,
    required this.nameSize,
    required this.onTap,
  });

  final ShownChords chords;
  final int chordIndex;
  final int box;
  final bool isRowStart;

  /// This beat plays now.
  final bool isNow;

  /// A beat of this chord plays now.
  final bool isChordNow;
  final double nameSize;
  final VoidCallback onTap;

  static const double _endRadius = 14;
  static const double _insideRadius = 4;
  static const double _endInset = 3;
  static const double _insideInset = 1;
  static const EdgeInsets _namePadding = EdgeInsets.only(left: 12, right: 6);
  static const double _restShare = 0.7;
  static const FontWeight _againWeight = FontWeight(550);
  static const String _noChordDash = '–';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final item = chords.timeline.items[chordIndex];
    final isFirst = box == item.firstBox;
    final tile = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        // The gap below is part of the tap area.
        padding: const EdgeInsets.only(bottom: ChordTableSizes.gap),
        child: _tile(context, isFirst: isFirst, isLast: box == item.endBox - 1),
      ),
    );
    if (!isFirst) return ExcludeSemantics(child: tile);
    final length = l10n.chordsBeats(item.wholeBeats);
    return Semantics(
      button: true,
      selected: isChordNow,
      label: l10n.chordsJumpTo(
        '${spokenChord(l10n, chords.nameOf(item))}, $length',
        formatSongDuration(item.chord.start),
      ),
      onTap: onTap,
      excludeSemantics: true,
      child: tile,
    );
  }

  Widget _tile(BuildContext context, {required bool isFirst, required bool isLast}) {
    final colors = ChordColors.of(context);
    final name = chords.nameOf(chords.timeline.items[chordIndex]);
    final isAgain = isRowStart && !isFirst;
    final ink = isNow
        ? context.colors.onPrimary
        : isChordNow
        ? colors.text
        : name == null
        ? colors.pale
        : isAgain
        ? colors.nameAgain
        : colors.text;
    Radius radius({required bool isEnd}) => Radius.circular(isEnd ? _endRadius : _insideRadius);
    return Container(
      margin: EdgeInsets.only(
        left: isFirst ? _endInset : _insideInset,
        right: isLast ? _endInset : _insideInset,
      ),
      decoration: BoxDecoration(
        color: isNow
            ? colors.accent
            : isChordNow
            ? colors.beatOfChordNow
            : name == null
            ? null
            : chordIndex.isOdd
            ? colors.oddBeat
            : colors.tile,
        border: name == null && !isNow ? Border.all(color: colors.noChordBeatOutline) : null,
        borderRadius: BorderRadius.horizontal(
          left: radius(isEnd: isFirst),
          right: radius(isEnd: isLast),
        ),
      ),
      padding: _namePadding - EdgeInsets.only(left: isFirst ? _endInset : _insideInset),
      alignment: Alignment.centerLeft,
      child: !isFirst && !isRowStart
          ? null
          : name == null
          ? Text(
              _noChordDash,
              style: AppChordsText.noChordDash.copyWith(color: ink),
              textScaler: TextScaler.noScaling,
            )
          : ChordNameText(
              name,
              size: nameSize,
              color: ink,
              alignment: Alignment.centerLeft,
              restShare: _restShare,
              shorterNames: chords.namesOf(chords.timeline.items[chordIndex]).skip(1).toList(),
              weight: isAgain ? _againWeight : null,
            ),
    );
  }
}
