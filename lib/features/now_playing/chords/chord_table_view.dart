import 'package:flutter/material.dart';

import '../../../core/theme/app_dimensions.dart';
import 'chord_band.dart';
import 'chord_moment.dart';
import 'chord_table.dart';
import 'chords_frame.dart';
import 'shown_chords.dart';
import 'song_follower.dart';

/// The style "Table", also Overview › Table (tonal-chords-table.js): now and next in a band, and a box
/// for each beat of the song.
class ChordTableView extends StatelessWidget {
  const ChordTableView({super.key, required this.chords, required this.song});

  final ShownChords chords;
  final SongFollower song;

  static const double _minTableHeight = 124;
  static const double _largeTextMinTableHeight = 180;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final room = ChordsRoom.of(context, constraints.maxHeight);
      final sizes = switch (room) {
        ChordsRoom.normal => ChordTableSizes.normal,
        ChordsRoom.low when chords.hasNumeralsBelow => ChordTableSizes.lowWithNumerals,
        ChordsRoom.low => ChordTableSizes.low,
        ChordsRoom.largeText => ChordTableSizes.largeText,
        ChordsRoom.landscape || ChordsRoom.lowestLandscape => ChordTableSizes.landscape,
      };
      return ChordsFrame(
        room: room,
        minAreaHeight: room == ChordsRoom.largeText ? _largeTextMinTableHeight : _minTableHeight,
        band: ValueListenableBuilder<int>(
          valueListenable: song.chordIndex,
          builder: (context, index, _) => ChordBand(
            moment: ChordMoment(chords: chords, song: song, index: index),
            room: room,
          ),
        ),
        area: ChordTable(
          key: ValueKey((room, sizes, chords.timeline)),
          chords: chords,
          song: song,
          sizes: sizes,
          side: room.isSideways
              ? const EdgeInsets.only(right: AppSpacing.xl)
              : const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
        ),
      );
    },
  );
}
