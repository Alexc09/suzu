import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/trim/song_trim_steps.dart';
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/unfinished_trims_store.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/tag_editor/tag_editor_providers.dart';
import 'package:music_player/features/tag_editor/tag_editor_view_model.dart';
import 'package:music_player/features/tag_editor/tag_field.dart';
import 'package:music_player/features/tag_editor/tag_save_service.dart';
import 'package:music_player/features/trim_song/trim_selection.dart';
import 'package:music_player/features/trim_song/trim_song_seams.dart';
import 'package:music_player/features/trim_song/trim_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/fake_trim_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/tag_editor_service.dart';
import 'package:music_player/platform/trim_service.dart';

import '../../data/test_kit.dart';
import '../../features/tag_editor/tag_editor_test_kit.dart';

/// An MP3 of 62 s without a length header, 3 s cut off its start. Android takes the whole file for
/// 28 s and the cut one for 61.283 s; both are guesses.
const int _wholeMs = 62040;
const int _wholeGuessMs = 28000;
const int _cutMs = 59040;
const int _cutGuessMs = 61283;
const int _wholeBytes = 1000000;
const int _cutBytes = 950000;
const int _wholeSec = 1700000000;
const int _cutSec = 1700000200;

/// The media store with one song.
class _MediaStore extends FakeLibraryService {
  _MediaStore() : super(isPermissionGranted: true);

  late SongRecord record;

  void put({
    String title = 'Old title',
    required int durationMs,
    required int sizeBytes,
    required int dateModifiedSec,
    int mediaStoreId = 1,
    String fileName = 'song 1.mp3',
  }) => record = SongRecord(
    mediaStoreId: mediaStoreId,
    path: '/storage/emulated/0/Music/Test/$fileName',
    relativePath: 'Music/Test/',
    fileName: fileName,
    title: title,
    artist: 'Artist A',
    album: 'Album A',
    albumArtist: 'Artist A',
    albumId: 7,
    durationMs: durationMs,
    hasNoLength: false,
    sizeBytes: sizeBytes,
    mimeType: 'audio/mpeg',
    dateAddedSec: _wholeSec,
    dateModifiedSec: dateModifiedSec,
  );

  @override
  Future<List<MusicFolder>> listMusicFolders() async => const [
    MusicFolder(path: '/storage/emulated/0/Music/Test', relativePath: 'Music/Test/', songCount: 1),
  ];

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) async => [record];
}

/// The real cut's answer: the decoded length, and what Android has read.
class _Trims extends FakeTrimService {
  _Trims({this.isReadByAndroid = true})
    : super(
        files: {
          1: const TrimFileInfo(fileType: 'mp3', isSupported: true, durationMs: _wholeGuessMs),
        },
      ) {
    decodedMs[1] = _wholeMs;
  }

  final bool isReadByAndroid;

  @override
  Future<TrimOutcome> trim(
    int mediaStoreId, {
    required int startMs,
    required int endMs,
    required int shownMs,
    required TrimDecoders decoding,
    required Future<void> Function() beforeWrite,
  }) async {
    await beforeWrite();
    return TrimOutcome(
      durationMs: endMs - startMs,
      sizeBytes: isReadByAndroid ? _cutBytes : 0,
      dateModifiedSec: isReadByAndroid ? _cutSec : 0,
      androidDurationMs: isReadByAndroid ? _cutGuessMs : null,
    );
  }
}

void main() {
  late TagEditorPhone phone;
  late _MediaStore mediaStore;
  late FakeSongRescueService rescue;
  late int id;

  /// Chords that fit the cut song.
  Future<void> saveChords() async {
    await phone.db
        .into(phone.db.songChordResults)
        .insert(
          SongChordResultsCompanion.insert(
            songId: id,
            model: ChordModel.fast,
            modelVersion: 1,
            songDurationMs: _cutMs,
            chordsJson: '{}',
            analysedAt: DateTime(2026, 12, 22),
          ),
        );
  }

  setUp(() async {
    phone = TagEditorPhone();
    addTearDown(phone.db.close);
    mediaStore = _MediaStore()
      ..put(durationMs: _wholeGuessMs, sizeBytes: _wholeBytes, dateModifiedSec: _wholeSec);
    rescue = FakeSongRescueService();
    phone.files.addFile(1, {
      'TITLE': ['Old title'],
      'ARTIST': ['Artist A'],
      'ALBUM': ['Album A'],
      'ALBUMARTIST': ['Artist A'],
    });
    id = (await seedSongs(phone.db, [
      scannedSong(
        1,
        title: 'Old title',
        durationMs: _wholeGuessMs,
        sizeBytes: _wholeBytes,
        dateModifiedSec: _wholeSec,
      ),
    ])).single;
    await seedAnalysis(phone.db, id, embedding: Float32List(8)); // imported tags
    await saveChords();
    await phone.db
        .into(phone.db.labelFixes)
        .insert(
          LabelFixesCompanion.insert(
            songId: Value(id),
            field: LabelField.values.first,
            action: LabelFixAction.set,
            value: const Value('x'),
            createdAt: DateTime(2026, 12, 22),
          ),
        );
  });

  /// The app opens. [isEndedAfterCut]: it will be closed after a cut, before the row changes.
  Future<ProviderContainer> open({FakeTrimService? trims, bool isEndedAfterCut = false}) async {
    final container = ProviderContainer(
      overrides: [
        ...phone.overrides,
        lyricsFilesServiceProvider.overrideWithValue(FakeSongLyricsService()),
        libraryServiceProvider.overrideWithValue(mediaStore),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        soundServiceProvider.overrideWithValue(FakeSoundService()),
        songRescueServiceProvider.overrideWithValue(rescue),
        trimServiceProvider.overrideWithValue(trims ?? _Trims()),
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

  Future<void> scan(ProviderContainer app) => app.read(libraryScanProvider.notifier).scan();

  Future<Song> row() async => (await phone.db.songQueries.songsByIds([id])).single;

  /// AI tags, chords, own corrections, and the length shown.
  Future<(bool, bool, bool, int)> song() async => (
    await phone.db.analysisQueries.analysisFor(id) != null,
    (await phone.db.select(phone.db.songChordResults).get()).isNotEmpty,
    (await phone.db.select(phone.db.labelFixes).get()).isNotEmpty,
    (await row()).durationMs,
  );
  const whole = (true, true, true, _cutMs);
  const wholeWithoutChords = (true, false, true, _cutMs);

  /// Cuts 3 s off on the Trim song page.
  Future<void> cut(ProviderContainer app, {bool isEndedAfterCut = false}) async {
    final page = trimSongViewModelProvider(id);
    app.listen(page, (_, _) {});
    await pumpEventQueue();
    final trim = app.read(page.notifier)..dragEdge(TrimEdge.start, 3000);
    final save = trim.save();
    isEndedAfterCut ? unawaited(save) : await save;
    await pumpEventQueue();
    if (!isEndedAfterCut) {
      expect(await phone.db.select(phone.db.songChordResults).get(), isEmpty);
      await saveChords(); // The user has the cut song analysed.
    }
    mediaStore.put(durationMs: _cutGuessMs, sizeBytes: _cutBytes, dateModifiedSec: _cutSec);
  }

  /// A trimmed song, with or without a scan after it.
  Future<ProviderContainer> trimmed({bool isScanned = true, FakeTrimService? trims}) async {
    final app = await open(trims: trims);
    await cut(app);
    if (isScanned) await scan(app);
    expect(await song(), whole);
    return app;
  }

  for (final isScanned in [true, false]) {
    final name = isScanned ? 'after a scan' : 'before any scan';
    for (final isCover in [false, true]) {
      test('Edit tags $name: a new ${isCover ? 'cover' : 'title'}, and its Undo', () async {
        final app = await trimmed(isScanned: isScanned);
        final provider = tagEditorViewModelProvider(TagEditorRequest([id]));
        app.listen(provider, (_, _) {});
        await pumpEventQueue();
        final editor = app.read(provider.notifier);
        final title = isCover ? 'Old title' : 'New title';
        if (isCover) {
          phone.files.nextPickedImage = FilePicture(
            bytes: Uint8List.fromList([1, 2, 3]),
            mimeType: 'image/png',
          );
          await editor.pickCover();
        } else {
          editor.type(TagField.title, title);
        }
        expect((await editor.save() as TagSaveDone).saved, hasLength(1));
        mediaStore.put(
          title: title,
          durationMs: _cutGuessMs + 8, // Tags at the file's end count in the guess.
          sizeBytes: _cutBytes + 100,
          dateModifiedSec: _cutSec + 100,
        );
        await scan(app);
        expect(await song(), whole, reason: 'after Edit tags');
        await app.read(tagUndoProvider.notifier).undo();
        mediaStore.put(
          durationMs: _cutGuessMs,
          sizeBytes: _cutBytes,
          dateModifiedSec: _cutSec + 200,
        );
        await scan(app);
        expect(await song(), whole, reason: 'after Undo');
      });
    }

    test('tags changed in another app $name, twice', () async {
      final app = await trimmed(isScanned: isScanned);
      for (final (i, title) in ['Other title', 'Third title'].indexed) {
        mediaStore.put(
          title: title,
          durationMs: _cutGuessMs,
          sizeBytes: _cutBytes + 100 + i,
          dateModifiedSec: _cutSec + 100 + i,
        );
        await scan(app);
        expect(await song(), whole);
        expect((await row()).title, title);
      }
    });
  }

  test('moved with new tags: the title and Android’s length find its row', () async {
    final app = await trimmed();
    mediaStore.put(
      durationMs: _cutGuessMs,
      sizeBytes: _cutBytes + 100,
      dateModifiedSec: _cutSec + 100,
      fileName: 'renamed.mp3',
    );
    await scan(app);
    expect(await song(), whole);
    expect((await row()).fileName, 'renamed.mp3');
  });

  test('"Put the song back" after a save of its tags was cut off', () async {
    final app = await trimmed();
    rescue.broken.add((mediaStoreId: 1, fileName: 'song 1.mp3', path: mediaStore.record.path));
    mediaStore.put(durationMs: 9000, sizeBytes: 100000, dateModifiedSec: _cutSec + 50);
    await scan(app);
    expect(await song(), whole, reason: 'while it is cut off');
    rescue.broken.clear();
    mediaStore.put(durationMs: _cutGuessMs, sizeBytes: _cutBytes, dateModifiedSec: _cutSec + 60);
    await scan(app);
    expect(await song(), whole, reason: 'put back');
    mediaStore.put(
      title: 'New title',
      durationMs: _cutGuessMs,
      sizeBytes: _cutBytes + 100,
      dateModifiedSec: _cutSec + 70,
    );
    await scan(app);
    expect(await song(), whole, reason: 'edited after that');
  });

  test('a song trimmed by the last version, whose row has no guess yet', () async {
    final app = await trimmed();
    await phone.db.songQueries.updateSongRows({
      id: const SongsCompanion(guessedDurationMs: Value(null)),
    });
    await scan(app);
    mediaStore.put(
      title: 'New title',
      durationMs: _cutGuessMs,
      sizeBytes: _cutBytes + 100,
      dateModifiedSec: _cutSec + 100,
    );
    await scan(app);
    expect(await song(), whole);
  });

  group('the app closed right after the cut', () {
    UnfinishedTrimsStore notes() => UnfinishedTrimsStore(KeyValueSettings(phone.store));

    test('the cut file is the same song, with the noted length', () async {
      await cut(await open(isEndedAfterCut: true), isEndedAfterCut: true);
      expect(await notes().read(), {
        mediaStore.record.path: (lengthMs: _cutMs, isLengthGuessed: true, cutStartMs: 3000),
      });
      final app = await open();
      await scan(app);
      expect(await song(), wholeWithoutChords);
      await saveChords();
      expect((await phone.db.analysisQueries.analysisFor(id))!.loudnessVersion, 0);
      expect(await notes().read(), isEmpty);
      mediaStore.put(
        title: 'New title',
        durationMs: _cutGuessMs,
        sizeBytes: _cutBytes + 100,
        dateModifiedSec: _cutSec + 100,
      );
      await scan(app);
      expect(await song(), whole, reason: 'tags changed after that');
    });

    test('closed before the cut: tags changed later are no trim', () async {
      await cut(await open(isEndedAfterCut: true), isEndedAfterCut: true);
      mediaStore.put(
        durationMs: _wholeGuessMs,
        sizeBytes: _wholeBytes + 100,
        dateModifiedSec: _wholeSec + 100,
      );
      await scan(await open());
      expect(await song(), (true, true, true, _wholeGuessMs));
      expect(await notes().read(), isEmpty);
    });

    test('with another title it is another song', () async {
      await cut(await open(isEndedAfterCut: true), isEndedAfterCut: true);
      mediaStore.put(
        title: 'Other',
        durationMs: _cutGuessMs,
        sizeBytes: _cutBytes,
        dateModifiedSec: _cutSec,
      );
      await scan(await open());
      expect(await song(), (false, false, false, _cutGuessMs));
    });
  });

  test('Android reads the cut file only later: the note waits for that', () async {
    final app = await open(trims: _Trims(isReadByAndroid: false));
    await cut(app);
    mediaStore.put(durationMs: _wholeGuessMs, sizeBytes: _wholeBytes, dateModifiedSec: _wholeSec);
    await scan(app);
    expect(await song(), whole);
    mediaStore.put(durationMs: _cutGuessMs, sizeBytes: _cutBytes, dateModifiedSec: _cutSec);
    await scan(app);
    expect(await song(), wholeWithoutChords);
    expect(await UnfinishedTrimsStore(KeyValueSettings(phone.store)).read(), isEmpty);
  });

  test('a really different song under the name of a trimmed one is noticed', () async {
    final app = await trimmed();
    mediaStore.put(
      title: 'Other',
      durationMs: 180000,
      sizeBytes: 4000000,
      dateModifiedSec: _cutSec + 100,
    );
    await scan(app);
    expect(await song(), (false, false, false, 180000));
    expect((await row()).guessedDurationMs, isNull);
  });

  test('a right length saved for the cut file is no other song either', () async {
    final app = await trimmed();
    mediaStore.put(durationMs: _cutMs + 26, sizeBytes: 1200000, dateModifiedSec: _cutSec + 100);
    await scan(app);
    expect(await song(), (true, true, true, _cutMs + 26));
    expect((await row()).guessedDurationMs, isNull);
  });

  test('the notes: only a guessed length takes more than the length; others are skipped', () async {
    final store = InMemorySettingsStore({
      UnfinishedTrimsStore.notesKey: {'/a.mp3': 5000, '/b.mp3': 'x', '/c.mp3': <String, Object>{}},
    });
    final notes = UnfinishedTrimsStore(KeyValueSettings(store));
    expect(await notes.read(), {'/a.mp3': (lengthMs: 5000, isLengthGuessed: false, cutStartMs: 0)});
    await notes.note('/d.mp3', (lengthMs: 7000, isLengthGuessed: true, cutStartMs: 900));
    expect(await notes.read(), {
      '/a.mp3': (lengthMs: 5000, isLengthGuessed: false, cutStartMs: 0),
      '/d.mp3': (lengthMs: 7000, isLengthGuessed: true, cutStartMs: 900),
    });
  });
}
