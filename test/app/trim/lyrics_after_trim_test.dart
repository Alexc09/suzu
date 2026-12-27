import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/trim/song_trim_steps.dart';
import 'package:music_player/data/backup/backup_codec.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_restore_plan.dart';
import 'package:music_player/data/backup/backup_song_matcher.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/lyrics/lyrics_models.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/lyrics/lyrics_timing.dart';
import 'package:music_player/data/lyrics/lyrics_track.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/backup_queries.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/trim_song/trim_selection.dart';
import 'package:music_player/features/trim_song/trim_view_model.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/fake_trim_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_lyrics_service.dart';
import 'package:music_player/platform/trim_service.dart';

import '../../data/test_kit.dart';

// Every lyric below is made up.
const _lrc = '''
[00:02.00]Paper boats
[00:08.00]<00:08.00>Down <00:09.00>the <00:11.00>river <00:12.00>
[00:12.00]
[00:20.00]Harbour lights
[00:30.00]Nobody waits''';

/// Trims through the trim page's view model and reads through the lyrics repository.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late FakeSongLyricsService lyrics;
  late FakeTrimService files;
  late ProviderContainer container;
  late int songId;

  setUp(() async {
    db = inMemoryDatabase();
    addTearDown(db.close);
    lyrics = FakeSongLyricsService();
    files = FakeTrimService(
      files: {1: const TrimFileInfo(fileType: 'mp3', isSupported: true, durationMs: 200000)},
    );
    final folder = Directory.systemTemp.createTempSync('lyrics_after_trim');
    addTearDown(() => folder.deleteSync(recursive: true));
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedSettingsStoreProvider.overrideWithValue(InMemorySettingsStore()),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        soundServiceProvider.overrideWithValue(FakeSoundService()),
        trimServiceProvider.overrideWithValue(files),
        lyricsFilesServiceProvider.overrideWithValue(lyrics),
        lyricsCacheFolderProvider.overrideWithValue(() async => folder),
        trimSongSeamsOverride(),
      ],
    );
    addTearDown(container.dispose);
    songId = (await seedSongs(db, [scannedSong(1, durationMs: 200000)])).single;
  });

  void setFiles({String? lrc, String? tag, List<TimedLyricText>? sylt}) =>
      lyrics.lyricsByMediaStoreId[1] = SongLyricsFiles(
        lrcFileText: lrc,
        embeddedText: tag,
        embeddedTimedLines: sylt,
      );

  Future<void> cut({int startMs = 0, int? endMs}) async {
    final page = trimSongViewModelProvider(songId);
    final open = container.listen(page, (_, _) {});
    while (container.read(page).view != TrimPageView.ready) {
      await pumpEventQueue();
    }
    final viewModel = container.read(page.notifier);
    if (startMs > 0) viewModel.dragEdge(TrimEdge.start, startMs.toDouble());
    if (endMs != null) viewModel.dragEdge(TrimEdge.end, endMs.toDouble());
    await viewModel.save();
    open.close();
    await pumpEventQueue();
  }

  Future<LyricsTrack> track() async =>
      lyricsTrackOf((await db.songQueries.songsByIds([songId])).single);

  Future<List<LyricLine>> shown() async {
    final repository = await container.read(lyricsRepositoryProvider.future);
    return ((await repository.lyricsFor(await track()))! as SyncedLyrics).lines;
  }

  Future<List<(String, int)>> starts() async => [
    for (final line in await shown()) (line.isGap ? '...' : line.text, line.startMs),
  ];

  test('lines, words and gaps come sooner by the cut, and those before it are gone', () async {
    setFiles(lrc: _lrc);
    await cut(startMs: 10000);
    final lines = await shown();
    expect(await starts(), [
      ('Down the river', -2000),
      ('...', 2000),
      ('Harbour lights', 10000),
      ('Nobody waits', 20000),
    ]);
    // The cut goes through "the" (9 to 11 s): "Down" is sung, "the" half, "river" not yet.
    expect([for (final word in lines.first.words) wordFill(word, 0)], [1, 0.5, 0]);
    expect(currentLineIndex(lines, 0), 0);
    expect(gapProgress(lines[1], 6000, songDurationMs: 190000), 0.5);
  });

  test('a gap that the cut goes through starts again, or goes when little is left', () async {
    setFiles(lrc: _lrc);
    await cut(startMs: 14000);
    expect((await starts()).first, ('...', 0));
    await cut(startMs: 4000);
    expect(await starts(), [('Harbour lights', 2000), ('Nobody waits', 12000)]);
  });

  test('several cuts add up, also for lyrics in tags behind the .lrc file', () async {
    const sylt = [
      TimedLyricText(startMs: 30000, text: 'Tag line'),
      TimedLyricText(startMs: 40000, text: 'Second tag line'),
    ];
    setFiles(lrc: _lrc, sylt: sylt);
    await cut(startMs: 5000);
    await cut(startMs: 10000);
    expect((await starts()).last, ('Nobody waits', 15000));
    setFiles(sylt: sylt);
    expect((await starts()).last, ('Second tag line', 25000));
    setFiles(tag: _lrc);
    expect((await starts()).last, ('Nobody waits', 15000));
  });

  test('a corrected word keeps the shift; lyrics with other times are not moved', () async {
    setFiles(lrc: _lrc);
    await cut(startMs: 10000);
    setFiles(lrc: _lrc.replaceAll('Nobody', 'Somebody'));
    expect((await starts()).last, ('Somebody waits', 20000));
    const own = '[00:01.00]Harbour lights\n[00:03.00]Nobody waits';
    setFiles(lrc: own);
    expect(await starts(), [('Harbour lights', 1000), ('Nobody waits', 3000)]);
    // The next cut moves both, and the old ones know of it when they come back.
    await cut(startMs: 2000);
    expect((await starts()).last, ('Nobody waits', 1000));
    setFiles(lrc: _lrc);
    expect((await starts()).last, ('Nobody waits', 18000));
  });

  test('a cut at the end only, or one that fails, moves nothing', () async {
    setFiles(lrc: _lrc);
    final before = await starts();
    await cut(endMs: 150000);
    expect((await track()).durationMs, 150000);
    expect(await starts(), before);
    for (final problem in [TrimProblem.verifyFailed, TrimProblem.restoreFailed]) {
      files.nextProblem = problem;
      await cut(startMs: 10000);
      expect(await starts(), before);
    }
  });

  test('lyrics found online are never moved', () async {
    setFiles(lrc: _lrc);
    await cut(startMs: 10000);
    setFiles();
    final cache = await container.read(lyricsCacheProvider.future);
    await cache.saveFound(await track(), lrclibId: 11, text: _lrc, isSynced: true);
    expect((await starts()).last, ('Nobody waits', 30000));
  });

  group('a backup', () {
    Future<BackupDocument> backup() async => backupFromJson(
      jsonDecode(
        jsonEncode(
          backupToJson(
            await db.readBackupSnapshot(
              createdAt: DateTime.utc(2026, 12, 27),
              appVersion: null,
              settings: const {},
            ),
          ),
        ),
      ),
    );

    Future<void> restore(BackupDocument document) async {
      final match = matchBackupSongs(
        document.songs,
        await db.matchableSongs(),
        durationToleranceSeconds: 2,
      );
      await db.applyRestorePlan(planRestore(document, match).plan);
    }

    test('gives the shift to the cut file only', () async {
      setFiles(lrc: _lrc);
      await cut(startMs: 10000);
      final document = await backup();
      await db.delete(db.songLyricShifts).go();
      await restore(document);
      expect((await starts()).last, ('Nobody waits', 20000));

      await db.delete(db.songLyricShifts).go();
      await db.songQueries.updateSongRows({
        songId: const SongsCompanion(durationMs: Value(200000)),
      });
      await restore(document);
      expect((await starts()).last, ('Nobody waits', 30000));
    });

    test('from before a cut leaves the shift alone', () async {
      setFiles(lrc: _lrc);
      final document = await backup();
      await cut(startMs: 10000);
      await restore(document);
      await restore(BackupDocument(createdAt: DateTime.utc(2026)));
      expect((await starts()).last, ('Nobody waits', 20000));
    });
  });
}
