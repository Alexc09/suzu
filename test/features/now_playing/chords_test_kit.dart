import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/chords/chord_shapes.dart';
import 'package:music_player/data/chords/chords_repository.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/platform/fake_chord_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_screen_awake_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'lyrics_test_kit.dart';
import 'now_playing_test_kit.dart';

/// A made-up song of 200 s in F major with a beat every half second. Roots and kinds with their
/// lengths in beats, from the start; a null root is a part without a chord. Then silence.
SongChords madeUpChords(
  List<(int?, String, double)> chords, {
  int keyPitchClass = 5,
  bool isMinorKey = false,
}) {
  const beat = Duration(milliseconds: 500);
  var start = Duration.zero;
  return SongChords(
    model: ChordModel.fast,
    keyPitchClass: keyPitchClass,
    isMinorKey: isMinorKey,
    beats: [for (var i = 0; i < 400; i++) beat * i],
    chords: [
      for (final (root, quality, beats) in chords)
        SongChord(start: start, end: start += beat * beats, rootPitchClass: root, quality: quality),
    ],
  );
}

/// B♭maj7 and G m7 change on half of beat 11.
final SongChords usualChords = madeUpChords([
  (null, '', 4),
  (5, '', 4),
  (10, 'M7', 3.5),
  (7, 'm7', 4.5),
  (0, '7', 4),
  (5, '', 1),
  (9, 'm', 1),
  (2, 'm', 6),
  (null, '', 60),
  (5, '', 4),
]);

/// Made-up lyrics for [usualChords]: B♭maj7 starts with "line" of the first line, G m7 with "made-up"
/// and C7 after the last word of the second, whose words have times. The third has none.
const String madeUpLrc = '''
[00:02.00]<00:02.00>First <00:03.00>made-up <00:04.00>line<00:05.00>
[00:05.00]<00:05.00>Second <00:05.50>made-up <00:06.50>line<00:07.50>
[00:10.00]Third line of words without times
[00:40.00]Last line after a gap
''';

/// Now playing with a made-up song that can have chords.
class ChordsKit {
  ChordsKit(this.tester);

  final WidgetTester tester;
  late final AppDatabase db;
  late final List<int> ids;
  final FakePlayerService player = idlePlayer();
  final FakeChordService service = FakeChordService();
  final FakeScreenAwakeService screen = FakeScreenAwakeService();
  final LyricsFakes _lyrics = LyricsFakes(isOnlineOn: false);

  ProviderContainer get container =>
      ProviderScope.containerOf(tester.element(find.byType(NowPlayingPage)));
  ChordsSettings get settings => container.read(chordsSettingsProvider);

  /// [chords] are already saved for the first song; null: it is not analysed. [lrc]: its lyrics.
  /// [keyTag]: the key among its tags.
  Future<void> open({
    SongChords? chords,
    int positionMs = 0,
    bool isPlaying = false,
    Map<String, Object> saved = const {},
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool disableAnimations = true,
    bool opensChords = true,
    String? lrc,
    String? keyTag,
  }) async {
    await _lyrics.settings.write({...await _lyrics.settings.read(), ...saved});
    await tester.runAsync(() async {
      final (database, songIds) = await nowPlayingDatabase(analysed: const []);
      db = database;
      ids = songIds;
      if (chords != null) {
        await ChordsRepository(db, DateTime.now).save(ids[0], chords, songDurationMs: 200000);
      }
      if (keyTag != null) {
        await seedAnalysis(db, ids[0], embedding: arcEmbedding(0));
        await db.update(db.songAnalysis).write(SongAnalysisCompanion(musicalKey: Value(keyTag)));
      }
    });
    if (lrc != null) {
      final song = await tester.runAsync(
        () => (db.select(db.songs)..where((row) => row.id.equals(ids[0]))).getSingle(),
      );
      _lyrics.lrcFile(song!.mediaStoreId, lrc);
    }
    await player.setQueue([
      for (var i = 0; i < 2; i++)
        queueItem(ids[i], title: madeUpTitles[i], durationMs: 200000 + i * 1000),
    ], playWhenReady: isPlaying);
    await player.seekTo(positionMs);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          tuningProvider.overrideWithValue(const Tuning()),
          knownProgressionsProvider.overrideWithValue(
            KnownProgressions.parse(
              File(KnownProgressions.assetPath).readAsStringSync(),
            ).progressions,
          ),
          playerServiceProvider.overrideWithValue(player),
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          nowPlayingHostProvider.overrideWithValue(RecordingNowPlayingHost()),
          aiEnabledProvider.overrideWithValue(true),
          ..._lyrics.overrides,
          chordServiceProvider.overrideWithValue(service),
          screenAwakeServiceProvider.overrideWithValue(screen),
        ],
        child: themedApp(
          const NowPlayingPage(),
          brightness: brightness,
          textScale: textScale,
          disableAnimations: disableAnimations,
        ),
      ),
    );
    await settle();
    if (opensChords) {
      await tester.tap(find.text('Chords'));
      await settle();
    }
  }

  Future<void> show(String instrument, String style) => container
      .read(chordsSettingsProvider.notifier)
      .change(
        (settings) => settings.copyWith(
          instrument: ChordInstrument.values.byName(instrument),
          style: ChordStyle.values.byName(style),
        ),
      );

  /// Lets the database and streams finish. Never waits for the song's ticker to stop.
  Future<void> settle({int rounds = 8}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 80));
    }
  }

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      await db.close();
      await service.dispose();
    });
    player.dispose();
    _lyrics.dispose();
  }
}
