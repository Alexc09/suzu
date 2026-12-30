import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_timeline.dart';
import 'package:music_player/data/chords/chords_repository.dart';
import 'package:music_player/data/chords/progression_finder.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/chords/chord_analysis_controller.dart'
    show ChordJob;
import 'package:music_player/features/now_playing/chords/chords_view_model.dart';
import 'package:music_player/features/now_playing/chords/song_progressions.dart';
import 'package:music_player/platform/fake_chord_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/chords/library_progressions_kit.dart';
import 'now_playing_test_kit.dart';

/// C G Am F again and again, two seconds each, with a beat every half second that is a little early or
/// late, as a beat tracker finds them.
SongChords _mix(Duration length) {
  const chord = Duration(seconds: 2);
  const loop = [(0, ''), (7, ''), (9, 'm'), (5, '')];
  return SongChords(
    model: ChordModel.fast,
    keyPitchClass: 0,
    beats: [
      for (var i = 0; i < length.inSeconds * 2; i++) Duration(milliseconds: i * 500 + i * 37 % 40),
    ],
    chords: [
      for (var i = 0; chord * i < length; i++)
        SongChord(
          start: chord * i,
          end: chord * (i + 1),
          rootPitchClass: loop[i % 4].$1,
          quality: loop[i % 4].$2,
        ),
    ],
  );
}

void main() {
  late AppDatabase db;
  late int songId;
  late ProviderContainer container;

  setUp(() async {
    final (database, ids) = await nowPlayingDatabase(analysed: const []);
    db = database;
    songId = ids.first;
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        chordServiceProvider.overrideWithValue(FakeChordService()),
        tuningProvider.overrideWithValue(const Tuning()),
        knownProgressionsProvider.overrideWithValue(realKnownProgressions),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  ChordJob fastChords() => (songId: songId, model: ChordModel.fast);

  Future<void> save(SongChords chords, Duration length) async {
    await (db.update(db.songs)..where((song) => song.id.equals(songId))).write(
      SongsCompanion(durationMs: Value(length.inMilliseconds)),
    );
    await ChordsRepository(
      db,
      DateTime.now,
    ).save(songId, chords, songDurationMs: length.inMilliseconds);
  }

  test(
    'a mix of two hours is laid out and searched in the background, with the same answers',
    () async {
      const length = Duration(hours: 2);
      final chords = _mix(length);
      await save(chords, length);

      container.listen(chordsViewProvider(songId), (_, _) {});
      container.listen(songProgressionsProvider(fastChords()), (_, _) {});
      container.listen(progressionsOutsideKeyProvider(fastChords()), (_, _) {});
      ChordsViewState? view;
      var showsBeforeSearch = false;
      List<FoundProgression>? found;
      while (found == null) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        view = container.read(chordsViewProvider(songId));
        found = container.read(songProgressionsProvider(fastChords()));
        if (view is ChordsReady && found == null) {
          showsBeforeSearch = true;
          // Not empty, which would say "No repeating chords detected in this song."
          expect(container.read(progressionsOutsideKeyProvider(fastChords())), isNull);
        }
        expect(view, anyOf(isNull, isA<ChordsReady>()), reason: 'never "not analysed"');
      }

      expect(showsBeforeSearch, isTrue, reason: 'the chords show while the search still runs');
      final timeline = (view as ChordsReady).timeline;
      final expected = ChordTimeline.of(chords, length)!;
      expect(timeline.items.length, expected.items.length);
      expect(timeline.beatCount, expected.beatCount);
      expect(
        [for (final item in timeline.items) item.startBeat],
        [for (final item in expected.items) item.startBeat],
      );
      expect([for (final step in found.single.steps) step.semitones], [0, 7, 9, 5]);
      expect(container.read(progressionsOutsideKeyProvider(fastChords())), isEmpty);
    },
  );

  test(
    'a song of ten minutes needs no wait: the chords are there as soon as they are read',
    () async {
      const length = Duration(minutes: 10);
      await save(_mix(length), length);
      final views = <ChordsViewState?>[];
      container.listen(chordsViewProvider(songId), (_, view) => views.add(view));
      while (views.nonNulls.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(views.nonNulls.first, isA<ChordsReady>());
      container.listen(songProgressionsProvider(fastChords()), (_, _) {});
      expect(container.read(songProgressionsProvider(fastChords())), isNotNull);
    },
  );
}
