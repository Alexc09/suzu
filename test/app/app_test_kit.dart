import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/app.dart';
import 'package:music_player/app/app_overrides.dart';
import 'package:music_player/platform/automatic_backup_service.dart';
import 'package:music_player/platform/fake_playback_settings_service.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/playback_settings_service.dart';
import 'package:music_player/platform/fake_app_language_service.dart';
import 'package:music_player/platform/fake_car_service.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_chord_service.dart';
import 'package:music_player/platform/fake_contrast_service.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_library_chords_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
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
class SlowScanLibrary extends FakeLibraryService {
  SlowScanLibrary({super.songs, super.isPermissionGranted});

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
class TestApp {
  TestApp({
    required bool isOnboardingFinished,
    List<SongRecord> moreSongs = const [],
    bool hasSongs = true,
    this.knownProgressions = const [],
    this.tuning = const Tuning(),
  }) : library = SlowScanLibrary(
         songs: hasSongs ? [songRecord(1), songRecord(2), ...moreSongs] : [],
         isPermissionGranted: true,
       ),
       store = InMemorySettingsStore({'onboardingFinished': isOnboardingFinished}),
       settings = AppSettings(isOnboardingFinished: isOnboardingFinished);

  final AppDatabase db = inMemoryDatabase();
  final Directory lyricsCacheFolder = Directory.systemTemp.createTempSync('lyrics_cache');
  final InMemorySettingsStore store;
  final AppSettings settings;
  final List<KnownProgression> knownProgressions;
  final Tuning tuning;
  final FakePlayerService player = FakePlayerService(periodicTimer: ManualTimers().create);

  /// Two made-up songs in one folder (plus [moreSongs]), with music access already on.
  final SlowScanLibrary library;

  final FakeCarService car = FakeCarService();

  final FakeChordService chords = FakeChordService();

  final FakeLibraryChordsService libraryChords = FakeLibraryChordsService();

  final FakeSongLyricsService lyrics = FakeSongLyricsService();

  final FakeEffectsService effects = FakeEffectsService();

  final FakeSoundService sound = FakeSoundService();

  final FakeAnalysisJobService analysisJob = FakeAnalysisJobService();

  final FakeAutomaticBackupService automaticBackup = FakeAutomaticBackupService();

  final FakeContrastService contrast = FakeContrastService();

  final FakeTimeToActService timeToAct = FakeTimeToActService();

  final FakeAppLanguageService appLanguage = FakeAppLanguageService();

  Future<void> pump(WidgetTester tester) async {
    await start(tester);
    await settle(tester);
  }

  /// [pump] without waiting until nothing moves any more: with many songs on Home something always
  /// does.
  Future<void> start(WidgetTester tester, {Size size = phoneSize}) async {
    usePhoneWindow(tester, size: size);
    addTearDown(() async {
      // Unmounts the app first, so no page still reads the database while it closes.
      await tester.pumpWidget(const SizedBox.shrink());
      player.dispose();
      effects.dispose();
      sound.dispose();
      await tester.runAsync(db.close);
      lyricsCacheFolder.deleteSync(recursive: true);
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...appOverrides(
            StartupValues(
              store: store,
              settings: settings,
              tuning: tuning,
              knownProgressions: knownProgressions,
            ),
          ),
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(library),
          playerServiceProvider.overrideWithValue(player),
          systemServiceProvider.overrideWithValue(FakeSystemService()),
          contrastServiceProvider.overrideWithValue(contrast),
          timeToActServiceProvider.overrideWithValue(timeToAct),
          appLanguageServiceProvider.overrideWithValue(appLanguage),
          carServiceProvider.overrideWithValue(car),
          chordServiceProvider.overrideWithValue(chords),
          songLyricsServiceProvider.overrideWithValue(lyrics),
          effectsServiceProvider.overrideWithValue(effects),
          soundServiceProvider.overrideWithValue(sound),
          songTrashServiceProvider.overrideWithValue(FakeSongTrashService()),
          libraryChordsServiceProvider.overrideWithValue(libraryChords),
          automaticBackupServiceProvider.overrideWithValue(automaticBackup),
          playbackSettingsServiceProvider.overrideWithValue(FakePlaybackSettingsService()),
          analysisJobServiceProvider.overrideWithValue(analysisJob),
          searchOnTestThread,
          searchFactsOnTestThread,
          lyricsCacheFolderProvider.overrideWithValue(() async => lyricsCacheFolder),
        ],
        child: const MusicPlayerApp(),
      ),
    );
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
