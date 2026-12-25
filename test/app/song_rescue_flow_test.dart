import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/rescue/song_rescue_flow.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/library_scan/library_scan_service.dart';
import 'package:music_player/features/library_scan/library_scan_state.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_rescue_service.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';
import '../features/analysis_fakes.dart';

void main() {
  setUpAll(loadAppFonts);

  late AppDatabase db;
  late FakePlayerService player;
  late FakeSongRescueService songs;
  late ProviderContainer container;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    player = FakePlayerService();
    songs = FakeSongRescueService()
      ..broken.add((mediaStoreId: 1, fileName: 'one.mp3', path: scannedSong(1).path));
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playerServiceProvider.overrideWithValue(player),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        songRescueServiceProvider.overrideWithValue(songs),
      ],
    );
    ids = await seedSongs(db, [scannedSong(1, title: 'Long drive'), scannedSong(2)]);
  });
  tearDown(() async {
    container.dispose();
    player.dispose();
    await db.close();
  });

  Future<void> show(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildAppTheme(AppThemeChoice.system, brightness),
          navigatorKey: container.read(rootNavigatorKeyProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const Scaffold(),
        ),
      ),
    );
  }

  Future<void> start(WidgetTester tester) async {
    unawaited(container.read(songRescueFlowProvider).askAtStart());
    await tester.pumpAndSettle();
  }

  const title = 'The app closed while it was saving “Long drive”';

  for (final brightness in Brightness.values) {
    testWidgets('the sheet fits at 200% text, ${brightness.name}', (tester) async {
      await show(tester, brightness: brightness, textScale: 2);
      await start(tester);
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Put the song back: can’t be closed meanwhile, then says so', (tester) async {
    await show(tester);
    await start(tester);
    final gate = songs.gate = Completer<void>();
    await tester.tap(find.text('Put the song back'));
    await tester.pump();
    expect(find.text('Putting it back…'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pump(const Duration(seconds: 1));
    await tester.fling(find.text(title), const Offset(0, 400), 3000);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(title), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    expect(find.text('“Long drive” is as it was before'), findsOneWidget);
    expect(songs.putBackIds, [1]);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('no button is cut off on a narrow phone', (tester) async {
    usePhoneWindow(tester, size: const Size(360, 780));
    await show(tester);
    await start(tester);
    for (final label in ['Not now', 'Put the song back']) {
      expectTextWhole(tester, find.text(label), within: find.widgetWithText(PillButton, label));
    }
  });

  testWidgets('Not now leaves it for the next start', (tester) async {
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(songs.putBackIds, isEmpty);
    await start(tester);
    expect(find.text(title), findsOneWidget);
  });

  testWidgets('without music access at the start: asks once when it is back', (tester) async {
    container.dispose();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playerServiceProvider.overrideWithValue(player),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        songRescueServiceProvider.overrideWithValue(songs),
        libraryScanProvider.overrideWith(_MadeUpScan.new),
      ],
    );
    final scan = container.read(libraryScanProvider.notifier) as _MadeUpScan;
    final finished = LibraryScanFinished(
      outcome: const LibraryScanOutcome(
        report: LibrarySyncReport(
          addedCount: 0,
          updatedCount: 0,
          unchangedCount: 2,
          missingCount: 0,
        ),
        songCount: 2,
      ),
      finishedAt: DateTime(2026, 12, 26),
    );
    final broken = [...songs.broken];
    songs.broken.clear(); // Kotlin says nothing about songs it can't see.
    await show(tester);
    container.read(songRescueAfterAccessProvider);
    await start(tester);
    scan.show(const LibraryScanAccessLost());
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);

    songs.broken.addAll(broken);
    scan.show(LibraryScanRunning(phase: LibraryScanPhase.values.first));
    scan.show(finished);
    await tester.pumpAndSettle();
    expect(find.text(title), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    scan.show(finished);
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
  });

  testWidgets('a no to Android’s question keeps the sheet open', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.accessDenied,
      rescuedPath: null,
      otherFilePath: null,
    ));
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(find.text('Put the song back'), findsOneWidget);
  });

  testWidgets('a no to Android’s question leaves the player on the song', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.accessDenied,
      rescuedPath: null,
      otherFilePath: null,
    ));
    final rows = await container.read(libraryRepositoryProvider).songsByIds(ids);
    await player.setQueue([
      for (final song in songsInOrder(ids, rows)) queueItemForSong(song),
    ], startPositionMs: 60000);
    final commandsBefore = player.commandCount;
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(player.commandCount, commandsBefore);
    expect((player.state.currentSongId, player.state.isPlaying), (ids[0], true));
    await player.pause();
  });

  testWidgets('the player leaves the song before it is put back', (tester) async {
    final rows = await container.read(libraryRepositoryProvider).songsByIds(ids);
    await player.setQueue([for (final song in songsInOrder(ids, rows)) queueItemForSong(song)]);
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(player.state.currentSongId, ids[1]);
    await player.pause();
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('a song that can’t be put back: says where the old one is', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.failed,
      rescuedPath: 'Music/Rescued songs/one.mp3',
      otherFilePath: null,
    ));
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(find.text('“Long drive” is saved in another folder'), findsOneWidget);
    expect(
      find.text(
        'It couldn’t go back to its old place. The whole song is in Music/Rescued songs/one.mp3.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a song that is neither put back nor saved: the app keeps it', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.failed,
      rescuedPath: null,
      otherFilePath: null,
    ));
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t put “Long drive” back'), findsOneWidget);
  });

  testWidgets('a file the user copied to the song’s place: says where it is now', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.putBack,
      rescuedPath: null,
      otherFilePath: 'Music/Rescued songs/one.mp3',
    ));
    usePhoneWindow(tester, size: const Size(360, 780));
    await show(tester, textScale: 2);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    const message =
        '“Long drive” is as it was before. '
        'The file that was in its place is in Music/Rescued songs/one.mp3.';
    expect(find.text(message), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('a song that can’t be put back also says where the user’s file is', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.failed,
      rescuedPath: 'Music/Rescued songs/one (1).mp3',
      otherFilePath: 'Music/Rescued songs/one.mp3',
    ));
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'It couldn’t go back to its old place. The whole song is in Music/Rescued songs/one (1).mp3.'
        '\n\nThe file that was in its place is in Music/Rescued songs/one.mp3.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('before a save only the songs it is about are asked for', (tester) async {
    await show(tester);
    final flow = container.read(songRescueFlowProvider);
    expect(await flow.askBefore([ids[1]]), isTrue);
    final isOneWhole = flow.askBefore([ids[0]]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(await isOneWhole, isFalse);
  });

  group('with a scan that runs meanwhile', () {
    late _Phone phone;
    late FakeAnalysis analysis;

    setUp(() async {
      phone = _Phone(songs);
      analysis = FakeAnalysis();
      container.dispose();
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          playerServiceProvider.overrideWithValue(player),
          libraryServiceProvider.overrideWithValue(phone),
          songRescueServiceProvider.overrideWithValue(songs),
          analysisControlsProvider.overrideWithValue(analysis),
        ],
      );
      await container.read(libraryRepositoryProvider).setPickedFolders([
        const PickedFolder(path: '/storage/emulated/0/Music/Test', relativePath: 'Music/Test/'),
      ]);
    });

    Future<Song> song() async =>
        (await container.read(libraryRepositoryProvider).songsByIds([ids[0]])).single;

    /// Real time passes too: a scan is planned in an isolate.
    Future<void> waitUntil(WidgetTester tester, bool Function() isDone) async {
      for (var i = 0; i < 200 && !isDone(); i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(isDone(), isTrue);
    }

    for (final isPutBack in [true, false]) {
      testWidgets(
        isPutBack
            ? 'the song that is put back has its length and its cover again'
            : 'a cut-off file that stays is what the library shows',
        (tester) async {
          if (!isPutBack) {
            phone.staysCutOff = true;
            songs.nextResults.add((
              outcome: SongPutBackOutcome.failed,
              rescuedPath: 'Music/Rescued songs/one.mp3',
              otherFilePath: null,
            ));
          }
          await show(tester);
          final gate = phone.gate = Completer<void>();
          unawaited(container.read(libraryScanProvider.notifier).scan());
          await waitUntil(tester, () => phone.scanCount == 1);
          Uint8List? shownCover;
          container.listen(artworkProvider((mediaStoreId: 1, sizePx: 96)), (_, cover) {
            shownCover = cover.value;
          }, fireImmediately: true);
          await tester.pump();
          expect(shownCover, _Phone.otherFilesCover);
          await start(tester);
          await tester.tap(find.text('Put the song back'));
          await tester.pump();
          expect(songs.putBackIds, isEmpty, reason: 'it waits for the scan');
          gate.complete();
          await waitUntil(tester, () => analysis.calls.contains('queueSongs'));
          expect(songs.putBackIds, [1]);
          expect(phone.scanCount, 2);
          expect((await tester.runAsync(song))!.durationMs, isPutBack ? 200000 : 60000);
          await tester.pump();
          expect(shownCover, isPutBack ? isNull : _Phone.otherFilesCover);
          expect(analysis.calls, ['songFilesChanged [1], another sound', 'queueSongs']);
          await tester.pumpAndSettle(const Duration(seconds: 10));
        },
      );
    }
  });
}

/// The media store: song 1 is 60 s long (cut off) until it is put back. Only the file in its place has
/// a cover.
class _Phone extends FakeLibraryService {
  _Phone(this._rescue) : super(isPermissionGranted: true);

  final FakeSongRescueService _rescue;
  Completer<void>? gate;
  bool staysCutOff = false;
  int scanCount = 0;
  static final Uint8List otherFilesCover = Uint8List.fromList([1]);

  bool get _isWhole => _rescue.putBackIds.isNotEmpty && !staysCutOff;

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) async =>
      _isWhole ? null : otherFilesCover;

  @override
  Future<List<MusicFolder>> listMusicFolders() async => const [
    MusicFolder(path: '/storage/emulated/0/Music/Test', relativePath: 'Music/Test/', songCount: 1),
  ];

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) async {
    scanCount++;
    final isWhole = _isWhole;
    final song = scannedSong(1, title: 'Long drive');
    final listed = [
      SongRecord(
        mediaStoreId: 1,
        path: song.path,
        relativePath: song.relativePath,
        fileName: song.fileName,
        title: song.title,
        artist: song.artist,
        album: song.album,
        albumArtist: song.albumArtist,
        albumId: song.albumId,
        durationMs: isWhole ? song.durationMs : 60000,
        sizeBytes: isWhole ? song.sizeBytes : 1200000,
        mimeType: song.mimeType,
        dateAddedSec: song.dateAddedSec,
        dateModifiedSec: song.dateModifiedSec + (isWhole ? 2 : 1),
      ),
    ];
    await gate?.future;
    return listed;
  }
}

class _MadeUpScan extends LibraryScanViewModel {
  @override
  LibraryScanState build() => const LibraryScanIdle();

  void show(LibraryScanState next) => state = next;
}
