import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/trim/song_trim_steps.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/unfinished_trims_store.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/trim_song/trim_selection.dart';
import 'package:music_player/features/trim_song/trim_song_seams.dart';
import 'package:music_player/features/trim_song/trim_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/song_lyrics_service.dart';
import 'package:music_player/platform/fake_trim_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/trim_service.dart';

import '../../data/chords/library_progressions_kit.dart';
import '../../data/test_kit.dart';

/// What the analysis job is told about changed files.
class _Job implements AnalysisControls {
  final List<(List<int>, bool)> told = [];

  @override
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) async =>
      told.add((mediaStoreIds, isSoundSame));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

SongRecord _record(ScannedSong file) => SongRecord(
  mediaStoreId: file.mediaStoreId,
  path: file.path,
  relativePath: file.relativePath,
  fileName: file.fileName,
  title: file.title,
  artist: file.artist,
  album: file.album,
  albumArtist: file.albumArtist,
  albumId: file.albumId,
  durationMs: file.durationMs,
  sizeBytes: file.sizeBytes,
  mimeType: file.mimeType,
  dateAddedSec: file.dateAddedSec,
  dateModifiedSec: file.dateModifiedSec,
  hasNoLength: file.hasNoLength,
);

/// The app is closed after a trim cut the file and before the library knows it. Each app start is
/// a new container on the same database and settings file; the trim page, the notes and the scan
/// are the real ones.
void main() {
  late AppDatabase db;
  late InMemorySettingsStore settings;
  late List<int> ids;
  late FakeSongRescueService rescue;
  late _Job job;
  late FakeSongLyricsService lyrics;

  final whole = scannedSong(1);

  /// 200 s cut to 150 s; Android's length is a little off.
  ScannedSong cut({int durationMs = 149880, String? title, int id = 1, bool hasNoLength = false}) =>
      scannedSong(
        id,
        fileName: 'song 1.mp3',
        title: title ?? 'Song 1',
        durationMs: durationMs,
        sizeBytes: 3000000,
        dateModifiedSec: 1700000100,
        hasNoLength: hasNoLength,
      );

  setUp(() async {
    db = inMemoryDatabase();
    addTearDown(db.close);
    settings = InMemorySettingsStore();
    rescue = FakeSongRescueService();
    job = _Job();
    lyrics = FakeSongLyricsService();
    ids = await seedSongs(db, [whole, scannedSong(2)]);
    for (final id in ids) {
      await seedAnalysis(db, id, embedding: Float32List(8), bpm: 120, loudnessLufs: -9);
    }
  });

  /// The app opens, with [files] on the phone.
  Future<ProviderContainer> open(
    List<ScannedSong> files, {
    FakeTrimService? trims,
    bool isEndedAfterCut = false,
  }) async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedSettingsStoreProvider.overrideWithValue(settings),
        libraryServiceProvider.overrideWithValue(
          FakeLibraryService(isPermissionGranted: true, songs: files.map(_record).toList()),
        ),
        songRescueServiceProvider.overrideWithValue(rescue),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        soundServiceProvider.overrideWithValue(FakeSoundService()),
        analysisControlsProvider.overrideWithValue(job),
        lyricsFilesServiceProvider.overrideWithValue(lyrics),
        if (trims != null) trimServiceProvider.overrideWithValue(trims),
        if (isEndedAfterCut)
          trimSongSeamsProvider.overrideWithValue(
            TrimSongSeams(afterTrim: (_, _) => Completer<void>().future),
          )
        else
          trimSongSeamsOverride(),
      ],
    );
    addTearDown(container.dispose);
    await container.read(libraryRepositoryProvider).setPickedFolders(const [
      PickedFolder(path: '/storage/emulated/0/Music/Test', relativePath: 'Music/Test/'),
    ]);
    return container;
  }

  /// Opens the app and trims song [id] by [seconds] at its start.
  Future<void> trim({
    int id = 1,
    int lengthMs = 200000,
    int? decodedMs,
    int seconds = 50,
    TrimProblem? problem,
    bool isEndedAfterCut = false,
  }) async {
    final trims = FakeTrimService(
      files: {id: TrimFileInfo(fileType: 'mp3', isSupported: true, durationMs: lengthMs)},
    )..nextProblem = problem;
    if (decodedMs != null) trims.decodedMs[id] = decodedMs;
    final container = await open(const [], trims: trims, isEndedAfterCut: isEndedAfterCut);
    final page = trimSongViewModelProvider(ids[id - 1]);
    container.listen(page, (_, _) {});
    await pumpEventQueue();
    container.read(page.notifier).dragEdge(TrimEdge.start, seconds * 1000);
    final save = container.read(page.notifier).save();
    if (isEndedAfterCut) {
      unawaited(save);
      await pumpEventQueue();
    } else {
      await save;
    }
    expect(trims.trims, hasLength(1));
  }

  Future<void> scan(List<ScannedSong> files) async =>
      (await open(files)).read(libraryScanProvider.notifier).scan();

  Object? notes() => settings.saved[UnfinishedTrimsStore.notesKey];

  /// Style, BPM version and loudness of song 1, and its length.
  Future<(String?, int?, double?, int)> songOne() async {
    final analysis = await db.analysisQueries.analysisFor(ids[0]);
    final row = (await db.songQueries.songsByIds([ids[0]])).single;
    return (analysis?.style1, analysis?.tempoKeyVersion, analysis?.loudnessLufs, row.durationMs);
  }

  const trimmed = ('Pop---K-pop', 0, null, 149880);
  const analysedAgain = (null, null, null);

  Future<void> setTempoVersion() => db.analysisQueries.updateAll({
    ids[0]: const SongAnalysisCompanion(tempoKeyVersion: Value(1)),
  });

  test(
    'the shorter file is the same song: it keeps its tags, but not tempo and loudness',
    () async {
      await setTempoVersion();
      await trim(isEndedAfterCut: true);
      expect(notes(), {
        whole.path: {'lengthMs': 150000, 'cutStartMs': 50000},
      });
      await scan([cut(), scannedSong(2)]);
      expect(await songOne(), trimmed);
      final (told, isSoundSame) = job.told.single;
      expect(told, [1]);
      expect(isSoundSame, isFalse);
      expect(notes(), isNull);
      expect((await db.analysisQueries.analysisFor(ids[1]))?.loudnessLufs, -9);
    },
  );

  test('its timed lyrics are moved once, and not at all once another song is there', () async {
    lyrics.lyricsByMediaStoreId[1] = const SongLyricsFiles(lrcFileText: '[01:00.00]Harbour lights');
    Future<List<int>> shifts() async => [
      for (final row in await db.select(db.songLyricShifts).get()) row.shiftMs,
    ];
    await trim(isEndedAfterCut: true);
    await scan([cut(), scannedSong(2)]);
    expect(await shifts(), [50000]);
    await scan([cut(), scannedSong(2)]);
    expect(await shifts(), [50000]);
    await scan([whole, scannedSong(2)]); // The uncut file is put back by hand.
    expect(await shifts(), isEmpty);
  });

  test('also when Android gave the file a new id meanwhile', () async {
    await trim(isEndedAfterCut: true);
    await scan([cut(id: 2), scannedSong(1, fileName: 'song 2.mp3', title: 'Song 2')]);
    expect(await songOne(), trimmed);
  });

  test('a short cut, which a scan takes for the same song anyway, is measured again too', () async {
    await setTempoVersion();
    for (final id in ids) {
      await seedChords(db, id, 'C G Am F');
    }
    await trim(seconds: 1, isEndedAfterCut: true);
    await scan([cut(durationMs: 199000), scannedSong(2)]);
    expect(await songOne(), ('Pop---K-pop', 0, null, 199000));
    // The old chords would come a second late.
    expect([for (final row in await db.select(db.songChordResults).get()) row.songId], [ids[1]]);
  });

  test('the note waits while Android still gives the old facts, or none', () async {
    await trim(isEndedAfterCut: true);
    await scan([whole, scannedSong(2)]);
    await scan([cut(durationMs: 0), scannedSong(2)]);
    expect((await songOne()).$3, -9);
    expect(notes(), isNotNull);
    await scan([cut(), scannedSong(2)]);
    expect(await songOne(), trimmed);
  });

  test('a cut file in which Android finds no length gets the noted one', () async {
    await setTempoVersion();
    await trim(isEndedAfterCut: true);
    final files = [cut(durationMs: 0, hasNoLength: true), scannedSong(2)];
    await scan(files);
    expect(await songOne(), ('Pop---K-pop', 0, null, 150000));
    expect(notes(), isNull);
    await scan(files);
    expect((await songOne()).$4, 150000);
  });

  for (final rowMs in [200000, 0]) {
    test('a song in which Android found no length (row: $rowMs) has one once it is cut', () async {
      await db.songQueries.updateSongRows({ids[0]: SongsCompanion(durationMs: Value(rowMs))});
      await trim(lengthMs: 0, decodedMs: 200000, isEndedAfterCut: true);
      expect(notes(), {
        whole.path: {'lengthMs': 150000, 'isLengthGuessed': true, 'cutStartMs': 50000},
      });
      final files = [cut(), scannedSong(2)];
      await scan(files);
      expect(await songOne(), ('Pop---K-pop', 0, null, 150000));
      expect(notes(), isNull);
      await scan(files);
      expect((await songOne()).$4, 150000);
    });
  }

  test(
    'the note waits while the write was cut off, and does nothing once it is put back',
    () async {
      await trim(isEndedAfterCut: true);
      rescue.broken.add((mediaStoreId: 1, fileName: 'song 1.mp3', path: whole.path));
      await scan([cut(), scannedSong(2)]);
      expect(await songOne(), ('Pop---K-pop', 0, -9, 200000));
      rescue.broken.clear();
      await scan([whole, scannedSong(2)]);
      expect(await songOne(), ('Pop---K-pop', 0, -9, 200000));
    },
  );

  for (final (name, other) in [
    ('of another length', cut(durationMs: 90000)),
    ('with another title', cut(title: 'Other')),
  ]) {
    test('another file $name at that place is another song', () async {
      await trim(isEndedAfterCut: true);
      await scan([other, scannedSong(2)]);
      final (style, tempo, loudness, _) = await songOne();
      expect((style, tempo, loudness), analysedAgain);
      expect(notes(), isNull);
    });
  }

  test('a finished trim leaves no note, so a later file at its place is judged as ever', () async {
    await trim();
    expect(notes(), isNull);
    await scan([cut(durationMs: 100000), scannedSong(2)]);
    final (style, tempo, loudness, _) = await songOne();
    expect((style, tempo, loudness), analysedAgain);
  });

  for (final problem in [TrimProblem.accessDenied, TrimProblem.writeFailed]) {
    test('a failed trim (${problem.name}) leaves no note', () async {
      await trim(problem: problem);
      expect(notes(), isNull);
    });
  }

  test('later trims, of this song and another, keep the note of the first', () async {
    await trim(isEndedAfterCut: true);
    // The row still has the old length, the file the new one.
    await trim(lengthMs: 150000, seconds: 10, problem: TrimProblem.writeFailed);
    await trim(id: 2, isEndedAfterCut: true);
    const note = {'lengthMs': 150000, 'cutStartMs': 50000};
    expect(notes(), {whole.path: note, scannedSong(2).path: note});
    await scan([cut(), scannedSong(2, durationMs: 150000, sizeBytes: 3000000)]);
    expect(await songOne(), trimmed);
    expect((await db.analysisQueries.analysisFor(ids[1]))?.loudnessLufs, isNull);
    expect(notes(), isNull);
  });

  test('of two trims in a row the last one counts', () async {
    await trim();
    await trim(lengthMs: 150000, seconds: 30, isEndedAfterCut: true);
    expect(notes(), {
      whole.path: {'lengthMs': 120000, 'cutStartMs': 30000},
    });
    await scan([cut(durationMs: 120040), scannedSong(2)]);
    expect(await songOne(), ('Pop---K-pop', 0, null, 120040));
  });
}
