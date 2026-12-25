import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/chords/chord_shapes.dart';
import 'chord_colors.dart';
import 'chord_moment.dart';
import 'chord_shape_view.dart';
import 'chords_frame.dart';
import 'next_chord_count.dart';
import 'spoken_chord.dart';

/// One chord of the style Cards: its name and fingering, with the count to the next chord while it
/// plays, otherwise how long it lasts.
class ChordCard extends StatelessWidget {
  const ChordCard({
    super.key,
    required this.moment,
    required this.isNow,
    required this.room,
    required this.drawnScale,
    required this.onTap,
  });

  /// With this card's chord as the one now.
  final ChordMoment moment;
  final bool isNow;
  final ChordsRoom room;
  final double drawnScale;
  final VoidCallback onTap;

  static const double _radius = 24;
  static const EdgeInsets _padding = EdgeInsets.all(12);
  static const EdgeInsets _landscapePadding = EdgeInsets.symmetric(vertical: 8, horizontal: 12);
  static const EdgeInsets _lowestPadding = EdgeInsets.symmetric(vertical: 4, horizontal: 12);
  static const double _gap = 4;
  static const double _landscapeGap = 2;

  bool get _isPiano => moment.chords.instrument == ChordInstrument.piano;

  ({double size, double height}) get _name => switch (room) {
    ChordsRoom.landscape => (size: 52, height: 56),
    ChordsRoom.lowestLandscape => (size: 36, height: 40),
    ChordsRoom.low when _isPiano => (size: 60, height: 64),
    _ when _isPiano => (size: 80, height: 88),
    ChordsRoom.largeText => (size: 72, height: 78),
    ChordsRoom.normal || ChordsRoom.low => (size: 64, height: 70),
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = ChordColors.of(context);
    final item = moment.item;
    final ink = isNow ? colors.text : colors.pale;
    final isLandscape = room.isSideways;
    final isLowest = room == ChordsRoom.lowestLandscape;
    final length = l10n.chordsBeats(item.wholeBeats);
    return Semantics(
      button: true,
      selected: isNow,
      label: l10n.chordsJumpTo(
        '${spokenChord(l10n, moment.chords.nameOf(item))}, $length',
        formatSongDuration(item.chord.start),
      ),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isNow ? colors.nowTile : colors.tile,
            borderRadius: const BorderRadius.all(Radius.circular(_radius)),
          ),
          child: Padding(
            padding: isLowest
                ? _lowestPadding
                : isLandscape
                ? _landscapePadding
                : _padding,
            child: Column(
              spacing: isLandscape ? _landscapeGap : _gap,
              children: [
                ItemName(
                  chords: moment.chords,
                  item: item,
                  size: _name.size,
                  height: _name.height,
                  noChordStyle: AppChordsText.cardNoChord,
                  color: ink,
                  noChordColor: ink,
                ),
                if (isNow && moment.chords.hasLineAt(item))
                  ShapeLine(
                    chords: moment.chords,
                    item: item,
                    style: AppChordsText.smallSoundsLike,
                    color: ink,
                  ),
                Expanded(
                  child: HeldShape(
                    chords: moment.chords,
                    item: item,
                    size: _isPiano ? ChordShapeSize.large : ChordShapeSize.tight,
                    isPale: !isNow,
                    drawnScale: drawnScale,
                  ),
                ),
                if (isNow) ...[
                  if (_isPiano && !isLandscape && moment.next != null) _then(context, ink),
                  NextChordCount(
                    timeline: moment.chords.timeline,
                    song: moment.song,
                    index: moment.index,
                    gap: _gap,
                    style: AppChordsText.cardCount,
                    color: ink,
                    saysNext: !_isPiano || isLandscape,
                    // The words say the same as the dots.
                    hasDots: !isLowest,
                  ),
                ] else
                  WholeWords.oneLine(
                    child: Text(
                      length,
                      maxLines: 1,
                      style:
                          (isLandscape
                                  ? AppChordsText.landscapeCardLength
                                  : AppChordsText.cardLength)
                              .copyWith(color: ink),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const double _thenSize = 34;
  static const double _lowThenSize = 28;
  static const double _thenLineHeight = 1.08;
  static const double _thenGap = 8;

  /// The piano's next card is nearly out of sight, so the large card names the next chord.
  Widget _then(BuildContext context, Color ink) {
    final size = room == ChordsRoom.low ? _lowThenSize : _thenSize;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: _thenGap,
      children: [
        Text(
          AppLocalizations.of(context).chordsNext,
          style: AppChordsText.label.copyWith(color: context.colors.onSurface),
        ),
        Flexible(
          child: ItemName(
            chords: moment.chords,
            item: moment.next!,
            size: size,
            height: size * _thenLineHeight,
            fillsWidth: false,
            canShorten: true,
            noChordStyle: AppChordsText.cardNextNoChord,
            color: ink,
            noChordColor: ink,
          ),
        ),
      ],
    );
  }
}
