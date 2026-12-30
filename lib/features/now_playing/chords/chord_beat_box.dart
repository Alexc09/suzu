import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_typography.dart';
import 'chord_colors.dart';
import 'chord_name_text.dart';
import 'chord_numeral_text.dart';
import 'chord_table.dart';
import 'shown_chords.dart';
import 'spoken_chord.dart';

/// One beat of the table. Every box looks the same; a chord's name is in its first one, and again where
/// a row starts. The gaps around it are part of its tap area.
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
    required this.numeralSize,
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
  final double numeralSize;
  final VoidCallback onTap;

  static const EdgeInsets _gaps = EdgeInsets.only(
    left: ChordTableSizes.gap / 2,
    right: ChordTableSizes.gap / 2,
    bottom: ChordTableSizes.gap,
  );
  static const EdgeInsets _namePadding = EdgeInsets.only(left: 10, right: 6);
  static const double _restShare = 0.7;
  static const double _nowRingWidth = 2.5;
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
        padding: _gaps,
        child: _tile(context, isFirst: isFirst),
      ),
    );
    if (!isFirst) return ExcludeSemantics(child: tile);
    final length = l10n.chordsBeats(item.wholeBeats);
    return Semantics(
      button: true,
      selected: isChordNow,
      label: l10n.chordsJumpTo(
        '${spokenItem(l10n, chords, item)}, $length',
        formatSongDuration(item.chord.start),
      ),
      onTap: onTap,
      excludeSemantics: true,
      child: tile,
    );
  }

  Widget _tile(BuildContext context, {required bool isFirst}) {
    final colors = ChordColors.of(context);
    final item = chords.timeline.items[chordIndex];
    final labels = chords.labelsOf(item);
    final name = labels.firstOrNull;
    final ink = isChordNow
        ? colors.text
        : name == null
        ? colors.pale
        : colors.text;
    return Container(
      decoration: BoxDecoration(
        color: name == null
            ? null
            : chordIndex.isOdd
            ? colors.oddBeat
            : colors.tile,
        // The beat playing now: a ring inside the box, no fill.
        border: isNow
            ? Border.all(color: colors.accent, width: _nowRingWidth)
            : name == null
            ? Border.all(color: colors.noChordBeatOutline)
            : null,
        borderRadius: BorderRadius.circular(AppRadii.chordBox),
      ),
      padding: _namePadding,
      alignment: Alignment.centerLeft,
      child: !isFirst && !isRowStart
          ? null
          : name == null
          ? Text(
              _noChordDash,
              style: AppChordsText.noChordDash.copyWith(color: ink),
              textScaler: TextScaler.noScaling,
            )
          : NumberedName(
              chords: chords,
              item: item,
              numeralSize: numeralSize,
              name: SizedBox(
                height: chords.hasNumeralsBelow ? nameSize * NumberedName.nameHeight : null,
                child: ChordNameText(
                  name,
                  size: nameSize,
                  color: ink,
                  alignment: Alignment.centerLeft,
                  restShare: _restShare,
                  shorterNames: labels.skip(1).toList(),
                  spoken: spokenLabel(AppLocalizations.of(context), chords, item),
                ),
              ),
            ),
    );
  }
}
