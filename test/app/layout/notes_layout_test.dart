import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/database/app_database.dart' show Song, SongNote;
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/now_playing_tag_row.dart';
import 'package:music_player/features/now_playing/song_info_note.dart';
import 'package:music_player/features/now_playing/song_info_sheet.dart';
import 'package:music_player/shared/notes/song_note_flow.dart';
import 'package:music_player/shared/notes/song_note_sheet.dart';

import '../../core/ui_test_kit.dart';
import '../app_test_kit.dart';
import 'layout_test_kit.dart';

/// The note on a song holds its words in every language, at normal and at large text: its sheet,
/// Song info and Now playing.
void main() {
  setUpAll(loadAppFonts);

  // "Made-up": on Now playing the note's own words may end in "…".
  const words = 'A Made-up long walk home in the rain';

  /// The app with a note on the first song, which plays. Another year, so the date is long.
  Future<TestApp> openApp(WidgetTester tester) => pumpLayoutApp(
    tester,
    seedMore: (db, ids) =>
        SongNotesRepository(db, () => DateTime(2025, 11, 28, 23)).save(ids.first, words),
  );

  Future<(Song, SongNote)> songWithNote(WidgetTester tester, TestApp app) async =>
      (await tester.runAsync(() async {
        final db = containerOf(tester).read(databaseProvider);
        final id = app.player.state.currentSongId!;
        final song = await (db.select(db.songs)..where((row) => row.id.equals(id))).getSingle();
        final note = await containerOf(
          tester,
        ).read(songNotesRepositoryProvider).watchNote(id).first;
        return (song, note!);
      }))!;

  testWidgets('Add a note, then with the error line', (tester) async {
    final (song, _) = await songWithNote(tester, await openApp(tester));
    await openLayout(tester, (context) => unawaited(openSongNote(context, song: song)));
    expect(find.text('Add a note'), findsOneWidget);
    final faults = await layoutFaultsOf(tester, 'Note add');
    await tester.tap(
      find.descendant(of: find.byType(SongNoteSheet), matching: find.byType(PillButton)).last,
    );
    await settleLayout(tester);
    final error = find.descendant(
      of: find.byType(SongNoteSheet),
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.liveRegion == true,
      ),
    );
    expect(
      tester.widget<Text>(find.descendant(of: error, matching: find.byType(Text))).data,
      isNotEmpty,
    );
    faults.addAll(await layoutFaultsOf(tester, 'Note add error'));
    expectNoLayoutFaults(faults);
  });

  testWidgets('Change note', (tester) async {
    final (song, note) = await songWithNote(tester, await openApp(tester));
    await openLayout(tester, (context) => unawaited(openSongNote(context, song: song, note: note)));
    expect(find.text('Change note'), findsOneWidget);
    await expectLayoutHolds(tester, 'Note change');
  });

  testWidgets('Now playing and Song info with a note', (tester) async {
    final app = await openApp(tester);
    await tapLayout(tester, find.byType(MiniPlayer));
    expect(find.byType(NowPlayingNote), findsOneWidget);
    final faults = await layoutFaultsOf(tester, 'Now playing note');
    final page = tester.element(find.byType(NowPlayingPage));
    unawaited(showSongInfoSheet(page, app.player.state.currentSongId!));
    await settleLayout(tester);
    expect(find.byType(SongInfoNote, skipOffstage: false), findsOneWidget);
    faults.addAll(await layoutFaultsOf(tester, 'Song info note'));
    expectNoLayoutFaults(faults);
  });
}
