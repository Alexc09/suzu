import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/app/app.dart';
import 'package:music_player/app/app_overrides.dart';
import 'package:music_player/app/feature_tour/all_features_page.dart';
import 'package:music_player/app/feature_tour/feature_tour_page.dart';
import 'package:music_player/platform/automatic_backup_service.dart';
import 'package:music_player/platform/fake_playback_settings_service.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/playback_settings_service.dart';
import 'package:music_player/platform/fake_car_service.dart';
import 'package:music_player/app/shell/app_shell.dart';
import 'package:music_player/app/shell/main_tab.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/core/widgets/app_bottom_nav.dart';
import 'package:music_player/core/widgets/double_tap_guard.dart';
import 'package:music_player/core/delete/undo_countdown.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/library/library_page.dart';
import 'package:music_player/features/now_playing/chords/chords_pane.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/onboarding/onboarding_flow.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';
import 'package:music_player/features/playlists/playlists_page.dart';
import 'package:music_player/features/search/search_page.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_chord_service.dart';
import 'package:music_player/platform/fake_contrast_service.dart';
import 'package:music_player/platform/fake_app_language_service.dart';
import 'package:music_player/platform/fake_frame_rate_service.dart';
import 'package:music_player/platform/fake_library_chords_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/fake_time_to_act_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';
import '../features/library_scan/scan_test_kit.dart';
import '../features/search/search_test_kit.dart';
import '../platform/platform_test_kit.dart' show ManualTimers;

/// A phone whose scan takes until [scanGate] is completed.
class _SlowScanLibrary extends FakeLibraryService {
  _SlowScanLibrary({super.songs, super.isPermissionGranted});

  Completer<void>? scanGate;

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) async {
    await scanGate?.future;
    return super.scanSongs(folderPaths);
  }
}

/// The whole app as `main` builds it ([MusicPlayerApp] with [appOverrides]), with the phone
/// behind fakes: an in-memory database and settings file, and a fake library, player and
/// analysis job.
class _App {
  _App({required bool isOnboardingFinished, List<SongRecord> moreSongs = const []})
    : library = _SlowScanLibrary(
        songs: [songRecord(1), songRecord(2), ...moreSongs],
        isPermissionGranted: true,
      ),
      store = InMemorySettingsStore({'onboardingFinished': isOnboardingFinished}),
      settings = AppSettings(isOnboardingFinished: isOnboardingFinished);

  final AppDatabase db = inMemoryDatabase();
  final Directory lyricsCacheFolder = Directory.systemTemp.createTempSync('lyrics_cache');
  final InMemorySettingsStore store;
  final AppSettings settings;
  final FakePlayerService player = FakePlayerService(periodicTimer: ManualTimers().create);

  /// Two made-up songs in one folder (plus [moreSongs]), with music access already on.
  final _SlowScanLibrary library;

  final FakeCarService car = FakeCarService();

  final FakeChordService chords = FakeChordService();

  final FakeLibraryChordsService libraryChords = FakeLibraryChordsService();

  final FakeAutomaticBackupService automaticBackup = FakeAutomaticBackupService();

  final FakeContrastService contrast = FakeContrastService();

  final FakeTimeToActService timeToAct = FakeTimeToActService();

  final FakeAppLanguageService appLanguage = FakeAppLanguageService();

  final FakeFrameRateService frameRate = FakeFrameRateService();

  Future<void> pump(WidgetTester tester) async {
    usePhoneWindow(tester);
    addTearDown(() async {
      // Unmounts the app first, so no page still reads the database while it closes.
      await tester.pumpWidget(const SizedBox.shrink());
      player.dispose();
      await tester.runAsync(db.close);
      lyricsCacheFolder.deleteSync(recursive: true);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(StartupValues(store: store, settings: settings, tuning: const Tuning())),
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(library),
          playerServiceProvider.overrideWithValue(player),
          systemServiceProvider.overrideWithValue(FakeSystemService()),
          contrastServiceProvider.overrideWithValue(contrast),
          timeToActServiceProvider.overrideWithValue(timeToAct),
          appLanguageServiceProvider.overrideWithValue(appLanguage),
          frameRateServiceProvider.overrideWithValue(frameRate),
          carServiceProvider.overrideWithValue(car),
          chordServiceProvider.overrideWithValue(chords),
          songTrashServiceProvider.overrideWithValue(FakeSongTrashService()),
          libraryChordsServiceProvider.overrideWithValue(libraryChords),
          automaticBackupServiceProvider.overrideWithValue(automaticBackup),
          playbackSettingsServiceProvider.overrideWithValue(FakePlaybackSettingsService()),
          analysisJobServiceProvider.overrideWithValue(FakeAnalysisJobService()),
          searchOnTestThread,
          searchFactsOnTestThread,
          lyricsCacheFolderProvider.overrideWithValue(() async => lyricsCacheFolder),
        ],
        child: const MusicPlayerApp(),
      ),
    );
    await settle(tester);
  }

  /// Lets drift, the scan and the settings writes finish in real time, then settles frames.
  /// Frames are pumped one by one meanwhile: a scan's spinner never settles while it runs.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }
}

final _onboarding = find.byType(OnboardingFlow);
final _shell = find.byType(AppShell);
final _nav = find.byType(AppBottomNav);

/// The bottom navigation's button for [label]; the page's own title has the same words.
Finder _navButton(String label) => find.descendant(of: _nav, matching: find.text(label));

void main() {
  setUpAll(loadAppFonts);
  // rootBundle keeps each loaded file's future. A load started in one test (lyrics.json, read
  // when the app starts) never finishes once that test's fake clock is gone, so the next test
  // would wait on it forever: Search would stay on its loading shimmer and never settle.
  setUp(rootBundle.clear);

  testWidgets('"High contrast text" makes the glass solid at once', (tester) async {
    final app = _App(isOnboardingFinished: true);
    await app.pump(tester);
    bool isSolid() => tester.widget<GlassHost>(find.byType(GlassHost)).isTransparencyReduced;
    expect(isSolid(), isFalse);
    app.contrast.turn(isOn: true);
    await app.settle(tester);
    expect(isSolid(), isTrue);
  });

  testWidgets('a page in a tab and a page over the shell slide at the high rate', (tester) async {
    final app = _App(isOnboardingFinished: true);
    await app.pump(tester);
    for (final navigator in [
      tester.state<NavigatorState>(find.byType(Navigator).first),
      tester.state<NavigatorState>(
        find.descendant(of: _shell, matching: find.byType(Navigator)).first,
      ),
    ]) {
      navigator.push(MaterialPageRoute<void>(builder: (context) => const SizedBox.expand()));
      await tester.pump();
      expect(app.frameRate.isHighRateWished, isTrue);
      await app.settle(tester);
      expect(app.frameRate.isHighRateWished, isFalse);
      navigator.pop();
      expect(app.frameRate.isHighRateWished, isTrue);
      await app.settle(tester);
      expect(app.frameRate.isHighRateWished, isFalse);
    }
  });

  testWidgets('"Time to take action" makes every Undo stay longer, read again when the app comes '
      'back to the front', (tester) async {
    final app = _App(isOnboardingFinished: true);
    await app.pump(tester);
    Duration stay() => UndoStay.of(tester.element(_shell));
    expect(stay(), const Duration(seconds: 5));

    app.timeToAct.longerTime = const Duration(seconds: 30);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await app.settle(tester);
    expect(stay(), const Duration(seconds: 30));
  });

  testWidgets('the whole app can ignore the second tap of a double tap', (tester) async {
    await _App(isOnboardingFinished: true).pump(tester);
    expect(find.ancestor(of: _shell, matching: find.byType(DoubleTapGuard)), findsOneWidget);
    final navigator = tester.element(find.byType(Navigator).first);
    expect(navigator.findAncestorWidgetOfExactType<DoubleTapGuard>(), isNotNull);
    // Every navigator, or a page opened there gets the second tap.
    for (final navigator in tester.widgetList<Navigator>(
      find.byType(Navigator, skipOffstage: false),
    )) {
      expect(navigator.observers.whereType<DoubleTapRouteObserver>(), hasLength(1));
    }
  });

  group('onboarding gate', () {
    testWidgets('a fresh install shows onboarding, not the main screens', (tester) async {
      await _App(isOnboardingFinished: false).pump(tester);
      expect(_onboarding, findsOneWidget);
      expect(find.text('Your music, on your phone'), findsOneWidget);
      expect(_shell, findsNothing);
      expect(_nav, findsNothing);
    });

    testWidgets('after onboarding, the app opens on Home in the main shell', (tester) async {
      final app = _App(isOnboardingFinished: true);
      await app.pump(tester);
      // The background backup job is set to match Settings › Backup (off: no folder picked).
      expect(app.automaticBackup.scheduled, [false]);
      expect(_onboarding, findsNothing);
      expect(_shell, findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.byType(FeatureTourPage), findsNothing, reason: 'only after the first setup');
      expect(tester.takeException(), isNull);
    });

    testWidgets('finishing onboarding opens the main shell and saves that it is done', (
      tester,
    ) async {
      final app = _App(isOnboardingFinished: false);
      await app.pump(tester);

      await app.tap(tester, find.text('Get started'));
      expect(
        find.text('Pick music folders'),
        findsOneWidget,
        reason: 'music access is on, so the access step is skipped',
      );
      await app.tap(tester, find.text('Continue'));
      expect(find.text('Song analysis'), findsOneWidget);
      await app.tap(tester, find.text('Not now'));
      expect(_shell, findsNothing, reason: 'only Done finishes onboarding');

      await app.tap(tester, find.text('Done'));
      expect(_onboarding, findsNothing);
      expect(find.byType(FeatureTourPage), findsOneWidget, reason: 'the tour opens over the shell');
      await app.tap(tester, find.text('Skip'));
      expect(find.byType(FeatureTourPage), findsNothing);
      expect(_shell, findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
      final saved = await tester.runAsync(app.store.read);
      expect(saved!['onboardingFinished'], isTrue);
      expect(saved['analysisStart'], AnalysisStart.notNow.name);
    });

    testWidgets('two quick taps on Done open one feature tour', (tester) async {
      final app = _App(isOnboardingFinished: false);
      await app.pump(tester);
      await app.tap(tester, find.text('Get started'));
      await app.tap(tester, find.text('Continue'));
      await app.tap(tester, find.text('Not now'));
      await tester.tap(find.text('Done'));
      await tester.tap(find.text('Done'));
      await app.settle(tester);
      expect(find.byType(FeatureTourPage, skipOffstage: false), findsOneWidget);
    });

    testWidgets('Settings, About opens "All features"', (tester) async {
      final app = _App(isOnboardingFinished: true);
      await app.pump(tester);
      await app.tap(tester, find.byTooltip('More options').hitTestable().first);
      await app.tap(tester, find.text('Settings'));
      await tester.scrollUntilVisible(
        find.text('All features'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      // Away from the bars, which lie over the list.
      await Scrollable.ensureVisible(tester.element(find.text('All features')), alignment: 0.5);
      await tester.pumpAndSettle();
      await app.tap(tester, find.text('All features'));
      expect(find.byType(AllFeaturesPage), findsOneWidget);
    });
  });

  for (final isScanDone in [true, false]) {
    testWidgets('"Start now" ${isScanDone ? 'says how many songs' : 'gives no number before'} '
        'the first scan ${isScanDone ? 'found' : 'has ended'}', (tester) async {
      final app = _App(isOnboardingFinished: false);
      await app.pump(tester);
      final gate = Completer<void>();
      if (!isScanDone) app.library.scanGate = gate;
      await app.tap(tester, find.text('Get started'));
      await app.tap(tester, find.text('Continue'));
      await app.tap(tester, find.text('Start now'));
      await tester.tap(find.text('Done'));
      for (var i = 0; i < 100 && find.textContaining('All set.').evaluate().isEmpty; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 10));
      }
      expect(
        find.text(
          isScanDone
              ? 'All set. Analysing 2 songs in the background.'
              : 'All set. Analysing your songs in the background.',
        ),
        findsOneWidget,
      );
      gate.complete();
      // Home now shows the analysis, which never settles.
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    });
  }

  testWidgets('music access turned on in the settings takes the note on Home away', (tester) async {
    final app = _App(isOnboardingFinished: true);
    app.library
      ..isPermissionGranted = false
      ..isPermissionBlocked = true;
    await app.pump(tester);
    expect(find.text('Music access was turned off'), findsOneWidget);

    app.library.isPermissionGranted = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await app.settle(tester);
    expect(find.text('Music access was turned off'), findsNothing);
  });

  group('a widget tap on the cover or title', () {
    testWidgets('opens Now playing when the app was started by it', (tester) async {
      final app = _App(isOnboardingFinished: true);
      app.player.requestOpen('now_playing');
      await app.pump(tester);
      expect(find.byType(NowPlayingPage), findsOneWidget);
      expect(await app.player.takeOpenRequest(), isNull, reason: 'taken once');
    });

    testWidgets('opens Now playing while the app runs, and other requests do nothing', (
      tester,
    ) async {
      final app = _App(isOnboardingFinished: true);
      await app.pump(tester);
      expect(find.byType(NowPlayingPage), findsNothing);
      app.player.requestOpen('something_else');
      await app.settle(tester);
      expect(find.byType(NowPlayingPage), findsNothing);
      app.player.requestOpen('now_playing');
      await app.settle(tester);
      expect(find.byType(NowPlayingPage), findsOneWidget);

      // Again, with a sheet over it: the sheet closes, and there is still only one.
      showModalBottomSheet<void>(
        context: tester.element(find.byType(NowPlayingPage)),
        builder: (_) => const Text('the cover'),
      ).ignore();
      await app.settle(tester);
      app.player.requestOpen('now_playing');
      await app.settle(tester);
      expect(find.text('the cover'), findsNothing);
      expect(find.byType(NowPlayingPage, skipOffstage: false), findsOneWidget);
    });
  });

  testWidgets('chords of two songs that finished while the app was closed are saved at its start', (
    tester,
  ) async {
    final app = _App(isOnboardingFinished: true);
    final songIds = (await tester.runAsync(
      () => seedSongs(app.db, [scannedSong(1), scannedSong(2)]),
    ))!;
    const chords = SongChords(
      model: ChordModel.detailed,
      chords: [SongChord(start: Duration.zero, end: Duration(minutes: 3), rootPitchClass: 5)],
    );
    for (final songId in songIds) {
      app.chords.finishedWhileClosed.add((songId: songId, result: chords));
    }
    await app.pump(tester);
    final saved = await tester.runAsync(app.db.select(app.db.songChordResults).get);
    expect(saved!.map((row) => (row.songId, row.model)), [
      for (final songId in songIds) (songId, ChordModel.detailed),
    ]);
  });

  testWidgets('the run over all songs saves its chords at the start and waits while AI is off', (
    tester,
  ) async {
    final app = _App(isOnboardingFinished: true);
    await tester.runAsync(
      () => LibraryRepository(
        app.db,
        DateTime.now,
      ).setPickedFolders([const PickedFolder(path: musicRoot, relativePath: 'Music/')]),
    );
    app.libraryChords.pending = [
      for (final song in [songRecord(1), songRecord(2)])
        (mediaStoreId: song.mediaStoreId, durationMs: song.durationMs),
    ];
    app.libraryChords.finishNext(const SongChords(model: ChordModel.fast, chords: []));
    await app.pump(tester);
    Future<int> savedCount() async =>
        (await tester.runAsync(app.db.select(app.db.songChordResults).get))!.length;
    // Only after the scan, which takes the database several steps.
    for (var i = 0; i < 10 && await savedCount() == 0; i++) {
      await app.settle(tester);
    }
    expect(await savedCount(), 1);
    expect([for (final song in app.libraryChords.pending) song.mediaStoreId], [2]);

    final container = ProviderScope.containerOf(tester.element(find.byType(MusicPlayerApp)));
    final settings = container.read(appSettingsProvider.notifier);
    expect(app.libraryChords.isAllowed, isTrue);
    // The song analysis starts too and its bar never settles: frames one by one.
    Future<void> change(Future<void> Function() setting) async {
      await tester.runAsync(setting);
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await change(() => settings.setAnalysisStart(AnalysisStart.now));
    expect(app.libraryChords.onlyWhileCharging, isFalse);
    await change(() => settings.setAiEnabled(false));
    expect(app.libraryChords.isAllowed, isFalse);

    app.libraryChords
      ..finishNext(const SongChords(model: ChordModel.fast, chords: []))
      ..send();
    await change(() async {});
    expect(find.text('Chords ready for 2 songs'), findsOneWidget);
  });

  testWidgets('the chords notification shows the chords in the Now playing that is open', (
    tester,
  ) async {
    final app = _App(isOnboardingFinished: true);
    await tester.runAsync(
      () => LibraryRepository(
        app.db,
        DateTime.now,
      ).setPickedFolders([const PickedFolder(path: musicRoot, relativePath: 'Music/')]),
    );
    await app.pump(tester); // Scans the fake phone's two songs.
    final song = (await tester.runAsync(app.db.songQueries.allSongs))!.first;
    await app.player.setQueue([queueItemForSong(song)]);
    app.player.requestOpen('now_playing');
    await app.settle(tester);
    expect(find.byType(ChordsPane), findsNothing);
    Navigator.of(
      tester.element(find.byType(NowPlayingPage)),
    ).push(MaterialPageRoute<void>(builder: (_) => const Text('a page'))).ignore();
    await app.settle(tester);

    app.player.requestOpen('chords:${song.id}');
    await app.settle(tester);
    expect(find.text('a page', skipOffstage: false), findsNothing);
    expect(find.byType(NowPlayingPage, skipOffstage: false), findsOneWidget);
    expect(find.byType(ChordsPane), findsOneWidget);
  });

  group('a file opened from another app', () {
    const outside = OpenedFile(songId: -1, fileName: 'voice_note.mp3', artist: 'Made-Up Friend');

    testWidgets('that is not in the library plays, with Now playing open once', (tester) async {
      final app = _App(isOnboardingFinished: true);
      app.player.openedFiles[-1] = outside;
      app.player.openedFiles[-2] = const OpenedFile(songId: -2, title: 'Second Note');
      app.player.requestOpen('file:-1');
      await app.pump(tester);

      expect(app.player.state.queueSongIds, [-1]);
      expect(app.player.state.isPlaying, isTrue);
      expect(find.byType(NowPlayingPage), findsOneWidget);
      expect(find.text('voice_note'), findsWidgets);
      expect(find.text('Opened file'), findsOneWidget);

      app.player.requestOpen('file:-2');
      await app.settle(tester);
      expect(app.player.state.queueSongIds, [-2]);
      expect(find.byType(NowPlayingPage, skipOffstage: false), findsOneWidget);
      expect(find.text('Second Note'), findsWidgets);
    });

    testWidgets('closes what covers Now playing, which stays the only one', (tester) async {
      final app = _App(isOnboardingFinished: true);
      app.player.openedFiles[-1] = outside;
      app.player.requestOpen('file:-1');
      await app.pump(tester);
      final navigator = Navigator.of(tester.element(find.byType(NowPlayingPage)));
      final covers = <String, void Function()>{
        'a sheet': () => showModalBottomSheet<void>(
          context: navigator.context,
          builder: (_) => const Text('the cover'),
        ).ignore(),
        'a page with a menu on it': () {
          navigator.push(MaterialPageRoute<void>(builder: (_) => const Text('a page'))).ignore();
          showDialog<void>(
            context: navigator.context,
            builder: (_) => const Text('the cover'),
          ).ignore();
        },
      };
      var fileId = -1;
      for (final MapEntry(key: name, value: open) in covers.entries) {
        open();
        await app.settle(tester);
        expect(find.text('the cover'), findsOneWidget);
        fileId--;
        app.player.openedFiles[fileId] = OpenedFile(songId: fileId, title: 'Note $fileId');
        app.player.requestOpen('file:$fileId');
        await app.settle(tester);

        expect(find.text('the cover'), findsNothing, reason: name);
        expect(find.text('a page', skipOffstage: false), findsNothing, reason: name);
        expect(find.byType(NowPlayingPage, skipOffstage: false), findsOneWidget, reason: name);
        expect(find.text('Note $fileId'), findsWidgets, reason: name);
      }
    });

    testWidgets('leaves a page with unsaved changes in front of Now playing', (tester) async {
      final app = _App(isOnboardingFinished: true);
      app.player.openedFiles[-1] = outside;
      app.player.openedFiles[-2] = const OpenedFile(songId: -2, title: 'Second Note');
      app.player.requestOpen('file:-1');
      await app.pump(tester);
      Navigator.of(tester.element(find.byType(NowPlayingPage)))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => const PopScope(canPop: false, child: Text('an editor')),
            ),
          )
          .ignore();
      await app.settle(tester);
      app.player.requestOpen('file:-2');
      await app.settle(tester);

      expect(app.player.state.queueSongIds, [-2]);
      expect(find.text('an editor'), findsOneWidget);
      expect(find.byType(NowPlayingPage, skipOffstage: false), findsOneWidget);
    });

    testWidgets('that is in the library plays as that song', (tester) async {
      final app = _App(isOnboardingFinished: true);
      await tester.runAsync(
        () => LibraryRepository(
          app.db,
          DateTime.now,
        ).setPickedFolders([const PickedFolder(path: musicRoot, relativePath: 'Music/')]),
      );
      await app.pump(tester); // Scans the fake phone's two songs.
      final song = (await tester.runAsync(app.db.songQueries.allSongs))!.first;
      app.player.openedFiles[-1] = OpenedFile(
        songId: -1,
        fileName: song.fileName,
        sizeBytes: song.sizeBytes,
      );
      app.player.requestOpen('file:-1');
      await app.settle(tester);
      expect(app.player.state.queueSongIds, [song.id]);
      expect(app.player.openedFileId, -1, reason: 'the service may have to hide its details');
      expect(find.byType(NowPlayingPage), findsOneWidget);
    });

    testWidgets('that cannot be opened says so, and the queue stays', (tester) async {
      final app = _App(isOnboardingFinished: true);
      app.player.openedFiles[-1] = const OpenedFile(
        songId: -1,
        canOpen: false,
        fileName: 'gone.mp3',
      );
      app.player.requestOpen('file:-1');
      await app.pump(tester);
      expect(find.text('Couldn’t open “gone”.'), findsOneWidget);
      expect(find.byType(NowPlayingPage), findsNothing);
      expect(app.player.state.hasQueue, isFalse);
    });

    testWidgets('plays before onboarding is finished; closing it goes back there', (tester) async {
      final app = _App(isOnboardingFinished: false);
      app.player.openedFiles[-1] = outside;
      app.player.requestOpen('file:-1');
      await app.pump(tester);
      expect(app.player.state.queueSongIds, [-1]);
      expect(find.byType(NowPlayingPage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await app.settle(tester);
      expect(_onboarding, findsOneWidget);
      expect(app.player.state.isPlaying, isTrue);
    });
  });

  testWidgets('folder unticks stay after Back to the welcome step (R1-A03)', (tester) async {
    final app = _App(
      isOnboardingFinished: false,
      moreSongs: [songRecord(3, folder: 'Music/Made-up Podcasts/')],
    );
    await app.pump(tester);
    await app.tap(tester, find.text('Get started'));
    final podcasts = find.ancestor(
      of: find.text('Made-up Podcasts'),
      matching: find.byType(OptionRow),
    );
    await tester.scrollUntilVisible(find.text('Made-up Podcasts'), 200);
    expect(_isTicked(tester, podcasts), isTrue);
    await app.tap(tester, podcasts);
    expect(_isTicked(tester, podcasts), isFalse);

    await app.tap(tester, find.byTooltip('Back'));
    expect(find.text('Get started'), findsOneWidget);
    await app.tap(tester, find.text('Get started'));
    await tester.scrollUntilVisible(find.text('Made-up Podcasts'), 200);
    expect(_isTicked(tester, podcasts), isFalse);
  });

  group('main shell tabs', () {
    const tabs = [
      (label: 'Home', tab: MainTab.home, page: HomePage),
      (label: 'Library', tab: MainTab.library, page: LibraryPage),
      (label: 'Playlists', tab: MainTab.playlists, page: PlaylistsPage),
    ];

    testWidgets('the bottom navigation has the 3 tabs, left to right', (tester) async {
      await _App(isOnboardingFinished: true).pump(tester);
      final navButtons = find.descendant(of: _nav, matching: find.byType(InkWell));
      expect(navButtons, findsNWidgets(3));
      final lefts = [for (final tab in tabs) tester.getCenter(_navButton(tab.label)).dx];
      expect(lefts, orderedEquals([...lefts]..sort()));
    });

    testWidgets('Search opens from the top bar as a page; Back returns to the same tab', (
      tester,
    ) async {
      await _App(isOnboardingFinished: true).pump(tester);
      await tester.tap(_navButton('Playlists'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Search').hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SearchPage), findsOneWidget);
      expect(_nav, findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsNothing);
      expect(find.byType(PlaylistsPage).hitTestable(), findsOneWidget);
    });

    testWidgets('Back on Playlists leaves the app; it does not go to Home', (tester) async {
      await _App(isOnboardingFinished: true).pump(tester);
      await tester.tap(_navButton('Playlists'));
      await tester.pumpAndSettle();
      var exits = 0;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
        call,
      ) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      });
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(exits, 1);
      expect(find.byType(PlaylistsPage).hitTestable(), findsOneWidget);
    });

    testWidgets('each tab shows its own page and marks itself selected', (tester) async {
      final app = _App(isOnboardingFinished: true);
      await app.pump(tester);
      final semantics = tester.ensureSemantics();
      final container = ProviderScope.containerOf(tester.element(_shell));

      // Home is first; then every other tab, then back to Home.
      for (final tapped in [...tabs.skip(1), tabs.first]) {
        await app.tap(tester, _navButton(tapped.label));
        expect(container.read(currentTabProvider), tapped.tab);
        for (final tab in tabs) {
          final isTapped = tab == tapped;
          expect(
            find.byType(tab.page),
            isTapped ? findsOneWidget : findsNothing,
            reason: 'on ${tapped.label}, only its page is on screen',
          );
          expect(
            tester.getSemantics(_navButton(tab.label)),
            isSemantics(label: tab.label, isButton: true, isSelected: isTapped),
            reason: 'only ${tapped.label} is marked selected',
          );
        }
        expect(tester.takeException(), isNull);
      }
      semantics.dispose();
    });
  });
}

bool _isTicked(WidgetTester tester, Finder row) =>
    tester.any(find.descendant(of: row, matching: find.byIcon(AppIcons.checkBox)));
