import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/now_playing/chords/chord_progression_sheet.dart';
import 'package:music_player/features/now_playing/chords/progression_marks_line.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/song_info_sheet.dart';
import 'package:music_player/features/now_playing/song_progression_card.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

/// [count] places of a loop, one every 16 s from the start, with nothing between them. In F major: F, Dm,
/// Gm, C for 8 s, or with [isOutsideKey] five chords that do not fit it for 10 s.
SongChords _placesOf(int count, {bool isOutsideKey = false}) => madeUpChords([
  for (var i = 0; i < count; i++) ...[
    for (var round = 0; round < 2; round++)
      ...isOutsideKey
          ? [(9, 'M7', 2.0), (2, 'M7', 2.0), (8, 'm7', 2.0), (1, 'm7', 2.0), (11, 'M7', 2.0)]
          : [(5, '', 2.0), (2, 'm', 2.0), (7, 'm', 2.0), (0, '', 2.0)],
    (null, '', isOutsideKey ? 12.0 : 16.0),
  ],
]);

/// Where the same cards show.
enum _Place { sheet, songInfo }

Future<void> _open(WidgetTester tester, ChordsKit kit, _Place place) async {
  final context = tester.element(find.byType(NowPlayingPage));
  switch (place) {
    case _Place.sheet:
      showChordProgressionSheet(context, kit.ids.first);
    case _Place.songInfo:
      showSongInfoSheet(context, kit.ids.first);
  }
  await kit.settle();
  await tester.ensureVisible(
    find.byType(place == _Place.sheet ? ChordProgressionSheet : SongProgressionCard),
  );
  await kit.settle(rounds: 2);
}

/// The line of card [card], from the top.
Finder _line([int card = 0]) => find.byType(ProgressionMarksLine).at(card);

void main() {
  setUpAll(loadAppFonts);

  group('the room of "Playing now"', () {
    /// From the top of the first card to its line, on a narrow phone where the words do not fit beside
    /// the chords.
    Future<double> heightAboveLine(
      WidgetTester tester,
      SongChords chords, {
      required bool isPlayingSong,
      int positionMs = 0,
    }) async {
      usePhoneWindow(tester, size: const Size(360, 800));
      final kit = ChordsKit(tester);
      await kit.open(chords: chords, positionMs: positionMs, opensChords: false);
      if (!isPlayingSong) await kit.player.skipToNext();
      await _open(tester, kit, _Place.sheet);
      expect(find.textContaining('get no numbers'), findsOneWidget);
      final card = find.ancestor(of: _line(), matching: find.byType(DecoratedBox)).first;
      final height = tester.getRect(_line()).top - tester.getRect(card).top;
      await kit.close();
      return height;
    }

    testWidgets('is there only where the words can come and go', (tester) async {
      final once = _placesOf(1, isOutsideKey: true);
      final often = _placesOf(3, isOutsideKey: true);
      final withoutRoom = await heightAboveLine(tester, once, isPlayingSong: true);
      expect(await heightAboveLine(tester, once, isPlayingSong: false), withoutRoom);
      expect(await heightAboveLine(tester, often, isPlayingSong: false), withoutRoom);
      final playing = await heightAboveLine(tester, often, isPlayingSong: true);
      expect(playing, greaterThan(withoutRoom));
      expect(
        await heightAboveLine(tester, often, isPlayingSong: true, positionMs: 190000),
        playing,
        reason: 'between the places the marks stay where they are',
      );
    });
  });
}
