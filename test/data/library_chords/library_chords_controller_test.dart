import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/song_chords_codec.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/library_chords/library_chords_controller.dart';
import 'package:music_player/data/library_chords/library_chords_plan.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_chords_queries.dart';
import 'package:music_player/data/queries/progression_queries.dart';
import 'package:music_player/platform/fake_library_chords_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../chords/library_progressions_kit.dart';
import '../test_kit.dart';

void main() {
  const minute = Duration.millisecondsPerMinute;
  const tuning = Tuning();
  late AppDatabase db;
  late FakeLibraryChordsService service;
  late ProviderContainer container;
  late Completer<void> scan;
  late Set<int> cutOff;

  setUp(() {
    db = inMemoryDatabase();
    service = FakeLibraryChordsService();
    scan = Completer()..complete();
    cutOff = {};
  });

  ProviderContainer open() {
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        tuningProvider.overrideWithValue(tuning),
        knownProgressionsProvider.overrideWithValue(realKnownProgressions),
        libraryChordsServiceProvider.overrideWithValue(service),
        libraryChordsStartProvider.overrideWithValue(
          LibraryChordsStart(scanEnded: () => scan.future, cutOffSongIds: () async => cutOff),
        ),
      ],
    );
    container.read(libraryChordsProvider);
    return container;
  }

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 60));

  LibraryChordsController run() => container.read(libraryChordsProvider.notifier);

  SongChords chordsOf(String names, {ChordModel model = ChordModel.fast}) =>
      songChordsFromJsonText(chordsJsonOf(names, model: model), model)!;

  Future<Set<int>> withChords(ChordModel model) async => {
    for (final song in await db.songsWithChordModels())
      if (song.models.contains(model)) song.mediaStoreId,
  };

  test('a run takes the songs without chords of that model, up to one hour long', () async {
    final ids = await seedSongs(db, [
      scannedSong(1, durationMs: 200000),
      scannedSong(2, durationMs: 200000),
      scannedSong(3, durationMs: 60 * minute),
      scannedSong(4, durationMs: 60 * minute + 1000),
      scannedSong(5, durationMs: 0),
      scannedSong(6, durationMs: 200000),
      scannedSong(7, durationMs: 90 * minute),
    ]);
    // Over an hour, and analysed by hand.
    await seedChords(db, ids[6], 'C G Am F', songDurationMs: 90 * minute);
    await seedChords(db, ids[0], 'C G Am F');
    await seedChords(db, ids[1], 'C G Am F', model: ChordModel.detailed);
    // Trimmed since then.
    await seedChords(db, ids[5], 'C G Am F', songDurationMs: 260000);
    open();
    await run().start(ChordModel.fast, onlyWhileCharging: true);
    expect([for (final song in service.pending) song.mediaStoreId], [2, 3, 6]);
    expect((service.model, service.onlyWhileCharging), (ChordModel.fast, true));
    final plan = libraryChordsPlanOf(
      await db.songsWithChordModels(),
      ChordModel.fast,
      tuning: tuning.libraryChords,
      givenUpIds: {2},
    );
    expect([for (final song in plan.songs) song.mediaStoreId], [3, 6]);
    // 1 and 7 have chords; 4 is just over an hour; 5 has no length and the app ended on 2.
    expect((plan.readyCount, plan.tooLongCount, plan.unreadableCount), (2, 1, 2));
    await run().start(ChordModel.detailed, onlyWhileCharging: true);
    expect([for (final song in service.pending) song.mediaStoreId], [1, 3, 6]);
  });

  test('chords made while the app was closed are saved at its start, after the scan', () async {
    await seedSongs(db, [scannedSong(1, durationMs: 200000), scannedSong(2, durationMs: 200000)]);
    service.pending = [
      (mediaStoreId: 1, durationMs: 200000),
      (mediaStoreId: 99, durationMs: 200000),
      (mediaStoreId: 2, durationMs: 200000),
    ];
    service
      ..finishNext(chordsOf('C G Am F'))
      ..finishNext(chordsOf('C G Am F'));
    scan = Completer();
    open();
    await settle();
    expect(await withChords(ChordModel.fast), isEmpty);
    scan.complete();
    await settle();
    // Song 99 is gone from the library: nothing to save, and nothing waits any more.
    expect(await withChords(ChordModel.fast), {1});
    expect(await service.takeResults(9), isEmpty);
  });

  test('Fast chords are saved five songs at a time, the last ones at the end', () async {
    await seedSongs(db, [for (var id = 1; id <= 7; id++) scannedSong(id, durationMs: 200000)]);
    open();
    await run().start(ChordModel.fast, onlyWhileCharging: false);
    var writes = 0;
    final updates = db
        .tableUpdates(TableUpdateQuery.onTable(db.songChordResults))
        .listen((_) => writes++);
    addTearDown(updates.cancel);
    for (var done = 1; done <= 7; done++) {
      service
        ..finishNext(chordsOf('C G Am F'))
        ..send();
      await settle();
      expect((await withChords(ChordModel.fast)).length, done < 5 ? 0 : (done < 7 ? 5 : 7));
    }
    expect(writes, 2);
    expect(container.read(libraryChordsProvider).isFinished, isTrue);
  });

  test('Detailed chords are saved song by song', () async {
    await seedSongs(db, [scannedSong(1, durationMs: 200000), scannedSong(2, durationMs: 200000)]);
    open();
    await run().start(ChordModel.detailed, onlyWhileCharging: false);
    service
      ..finishNext(chordsOf('C G Am F', model: ChordModel.detailed))
      ..send();
    await settle();
    expect(await withChords(ChordModel.detailed), {1});
  });

  test('the names of chord progressions come in with each save, only for the new songs', () async {
    final ids = await seedSongs(db, [
      for (var id = 1; id <= 3; id++) scannedSong(id, durationMs: 200000),
    ]);
    open();
    container.listen(progressionsUpdaterProvider, (_, _) {});
    await run().start(ChordModel.detailed, onlyWhileCharging: false);
    final rulesKey = progressionRulesKey(realKnownProgressions, tuning.chordProgressions);
    Future<Map<int, bool>> ready() async => {
      for (final saved in await db.savedProgressions(rulesKey)) saved.songId: saved.isReady,
    };
    service
      ..finishNext(chordsOf('C G Am F C G Am F', model: ChordModel.detailed))
      ..send();
    await settle();
    await container.read(progressionsUpdaterProvider.notifier).bringUpToDate();
    expect(await ready(), {ids[0]: true});
    // A mark on the first song: worked out again, it would be gone.
    await db
        .update(db.songProgressionResults)
        .write(const SongProgressionResultsCompanion(namesJson: Value('["mark"]')));
    service
      ..finishNext(chordsOf('C G Am F C G Am F', model: ChordModel.detailed))
      ..send();
    await settle();
    await container.read(progressionsUpdaterProvider.notifier).bringUpToDate();
    expect(await ready(), {ids[0]: true, ids[1]: true});
    final names = {
      for (final saved in await db.savedProgressions(rulesKey)) saved.songId: saved.names,
    };
    expect(names[ids[0]], {'mark'});
  });

  test('the run follows the library: new, deleted and trimmed songs', () async {
    final ids = await seedSongs(db, [
      for (var id = 1; id <= 3; id++) scannedSong(id, durationMs: 200000),
    ]);
    open();
    await run().start(ChordModel.fast, onlyWhileCharging: false);
    await seedSongs(db, [scannedSong(4, durationMs: 200000)]);
    await (db.update(
      db.songs,
    )..where((song) => song.id.equals(ids[0]))).write(const SongsCompanion(isMissing: Value(true)));
    await (db.update(db.songs)..where((song) => song.id.equals(ids[1]))).write(
      const SongsCompanion(durationMs: Value(90000)),
    );
    await settle();
    expect(service.pending, [
      (mediaStoreId: 2, durationMs: 90000),
      (mediaStoreId: 3, durationMs: 200000),
      (mediaStoreId: 4, durationMs: 200000),
    ]);
  });

  test('a song whose chords are being saved is not asked for again', () async {
    await seedSongs(db, [for (var id = 1; id <= 6; id++) scannedSong(id, durationMs: 200000)]);
    open();
    await run().start(ChordModel.fast, onlyWhileCharging: false);
    for (var i = 0; i < 5; i++) {
      service.finishNext(chordsOf('C G Am F'));
    }
    service.send();
    // The library changes in the middle of the save.
    await seedSongs(db, [scannedSong(7, durationMs: 200000)]);
    await settle();
    expect([for (final song in service.pending) song.mediaStoreId], [6, 7]);
  });

  test('songs whose save was cut off are neither taken nor saved', () async {
    await seedSongs(db, [scannedSong(1, durationMs: 200000), scannedSong(2, durationMs: 200000)]);
    cutOff = {1};
    open();
    await run().start(ChordModel.fast, onlyWhileCharging: false);
    expect([for (final song in service.pending) song.mediaStoreId], [2]);
    cutOff = {1, 2};
    service
      ..finishNext(chordsOf('C G Am F'))
      ..send();
    await settle();
    expect(await withChords(ChordModel.fast), isEmpty);
    expect(await service.takeResults(9), isEmpty);
  });

  test('stop ends the run and keeps what is done', () async {
    await seedSongs(db, [scannedSong(1, durationMs: 200000), scannedSong(2, durationMs: 200000)]);
    open();
    await run().start(ChordModel.fast, onlyWhileCharging: false);
    service.finishNext(chordsOf('C G Am F'));
    await run().stop();
    await settle();
    expect(container.read(libraryChordsProvider).totalCount, 0);
    expect(await withChords(ChordModel.fast), {1});
  });

  test('the time comes from the config, then from what the phone measured', () {
    final songs = [for (var id = 0; id < 600; id++) (mediaStoreId: id, durationMs: 4 * minute)];
    int minutes(ChordModel model, {Map<ChordModel, double> measured = const {}, int count = 600}) =>
        libraryChordsMinutes(
          songs.take(count).toList(),
          model,
          tuning: tuning.libraryChords,
          workPerMusic: measured,
        );
    expect(minutes(ChordModel.fast), 130);
    expect(minutes(ChordModel.detailed), 2040);
    expect(minutes(ChordModel.fast, measured: {ChordModel.fast: 0.01}), 25);
    expect(minutes(ChordModel.detailed, count: 2), 7);
    // Mixes under an hour count with their whole length.
    expect(
      libraryChordsMinutes(
        [(mediaStoreId: 1, durationMs: 60 * minute), (mediaStoreId: 2, durationMs: 40 * minute)],
        ChordModel.detailed,
        tuning: tuning.libraryChords,
        workPerMusic: const {},
      ),
      90,
    );
    expect(minutes(ChordModel.fast, count: 2), 0);
  });

  test('the sum of a few songs fits the seconds of one song', () {
    // 16 songs of 3.5 s each: the sheet says 4 seconds a song, so not "less than a minute".
    final songs = [for (var id = 0; id < 16; id++) (mediaStoreId: id, durationMs: 4 * minute)];
    const measured = {ChordModel.fast: 3.5 / 240};
    int minutes(int count) => libraryChordsMinutes(
      songs.take(count).toList(),
      ChordModel.fast,
      tuning: tuning.libraryChords,
      workPerMusic: measured,
    );
    expect(
      libraryChordsSecondsPerSong(
        songs,
        ChordModel.fast,
        tuning: tuning.libraryChords,
        workPerMusic: measured,
      ),
      4,
    );
    expect(minutes(16), 1);
    expect(minutes(12), 0);
  });
}
