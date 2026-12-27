import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import '../core/settings/ai_enabled.dart';
import '../core/settings/colours_follow_song.dart';
import '../data/chords/known_progressions.dart';
import '../data/config/tuning.dart';
import '../data/library_chords/library_chords_controller.dart';
import '../data/providers.dart' as data;
import '../data/settings/settings_providers.dart';
import '../data/sound/effects_controller.dart';
import '../data/settings/settings_store.dart';
import '../features/library/songs_tab_view_model.dart';
import '../features/library_scan/library_scan_state.dart';
import '../features/library_scan/library_scan_view_model.dart';
import '../features/library_scan/music_folders_page.dart';
import '../features/library_scan/not_music_folder_hints.dart';
import '../features/onboarding/onboarding_view_model.dart';
import '../features/settings/app_settings.dart';
import '../features/settings/app_settings_view_model.dart';
import '../features/settings/playback/playback_settings_view_model.dart';
import '../features/settings/settings_ports.dart';
import '../features/sound/effects/effects_sheet.dart';
import '../features/sound/sound_page.dart';
import '../platform/providers.dart';
import '../shared/song_lists/no_music.dart';
import 'analysis/analysis_wiring.dart';
import 'feature_tour/all_features_page.dart';
import 'shell/main_tab.dart';
import 'theme_settings.dart';
import 'wiring/app_navigation.dart';
import 'wiring/feature_actions.dart';
import 'wiring/library_chords_wiring.dart';
import 'wiring/lyrics_wiring.dart';
import 'wiring/opened_files.dart';
import 'wiring/player_wiring.dart';
import 'wiring/scan_again.dart';
import 'wiring/source_code_link.dart';

/// What `main` loads before `runApp`: the settings file, the saved settings, tuning.json, the
/// known chord progressions, the app version and the not-music folder hints.
class StartupValues {
  const StartupValues({
    required this.store,
    required this.settings,
    required this.tuning,
    this.knownProgressions = const [],
    this.appVersion,
    this.notMusicFolderHints = NotMusicFolderHints.none,
    this.startTab = MainTab.home,
  });

  final SettingsStore store;
  final AppSettings settings;
  final Tuning tuning;
  final List<KnownProgression> knownProgressions;

  /// Such as "1.1.0"; null when the platform could not say.
  final String? appVersion;

  /// Folder names "Pick music folders" leaves unticked (not_music_folders.json).
  final NotMusicFolderHints notMusicFolderHints;

  /// Settings › Playback › "Open the app on".
  final MainTab startTab;
}

SettingsScanStatus _scanStatus(LibraryScanState state) => SettingsScanStatus(
  songCount: state.songCount,
  checkedAt: state is LibraryScanFinished ? state.finishedAt : null,
  activity: switch (state) {
    LibraryScanIdle() => SettingsScanActivity.idle,
    LibraryScanRunning() => SettingsScanActivity.running,
    LibraryScanFinished(:final outcome) =>
      outcome.hasChanges
          ? SettingsScanActivity.finishedWithChanges
          : SettingsScanActivity.finishedNoChanges,
    LibraryScanAccessLost() => SettingsScanActivity.accessLost,
    LibraryScanFailed() => SettingsScanActivity.failed,
  },
);

/// Every override the real app runs with: the loaded start-up values, the AI
/// switch, and each feature seam filled with the real implementation.
List<Override> appOverrides(StartupValues startup) => [
  sharedSettingsStoreProvider.overrideWithValue(startup.store),
  initialAppSettingsProvider.overrideWithValue(startup.settings),
  initialTabProvider.overrideWithValue(startup.startTab),
  data.tuningProvider.overrideWithValue(startup.tuning),
  data.knownProgressionsProvider.overrideWithValue(startup.knownProgressions),
  appVersionProvider.overrideWithValue(startup.appVersion),
  data.openedFileSongProvider.overrideWith((ref) => ref.watch(openedFileFactsProvider).songOf),
  notMusicFolderHintsProvider.overrideWith((ref) async => startup.notMusicFolderHints),
  aiEnabledProvider.overrideWith(
    (ref) => ref.watch(appSettingsProvider.select((settings) => settings.isAiEnabled)),
  ),
  coloursFollowSongProvider.overrideWith(
    (ref) => ref.watch(appSettingsProvider.select((settings) => settings.doColoursFollowSong)),
  ),
  coverHueProvider.overrideWith(
    (ref) => ref.watch(themeSettingsProvider.select((settings) => settings.coverHue)),
  ),
  // Until the first scan ends, the library has none or only some of the songs.
  onboardingSongCountProvider.overrideWith(
    (ref) =>
        () => switch (ref.read(libraryScanProvider)) {
          LibraryScanFinished(:final songCount) => songCount,
          _ => null,
        },
  ),
  isMusicStillLoadingProvider.overrideWith(isMusicStillLoading),
  noMusicActionsProvider.overrideWithValue(
    NoMusicActions(
      chooseMusicFolder: (context) => unawaited(
        Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const MusicFoldersPage())),
      ),
      scanAgain: scanAgainWithMessages,
    ),
  ),
  settingsScanStatusProvider.overrideWith((ref) => _scanStatus(ref.watch(libraryScanProvider))),
  settingsRescanProvider.overrideWith(
    (ref) => () async {
      final library = ref.read(libraryScanProvider.notifier);
      // "Music access is off. Tap to turn it back on."
      if (ref.read(libraryScanProvider) is LibraryScanAccessLost) {
        await library.turnAccessBackOn();
      } else {
        await library.scan();
      }
    },
  ),
  // A restore wrote the settings file: Library's saved sort and Settings › Playback (sent to the
  // player again) are read again.
  settingsRestoredProvider.overrideWith(
    (ref) => () {
      ref.invalidate(songSortProvider);
      ref.invalidate(playbackSettingsProvider);
      // The backup replaced the effects in the playback service.
      unawaited(ref.read(effectsProvider.notifier).reloadSaved());
      // Songs got their chords from the backup, or lost them again.
      unawaited(ref.read(libraryChordsProvider.notifier).followLibrary());
    },
  ),
  automaticBackupScheduleProvider.overrideWith(
    (ref) =>
        ({required bool isOn}) => ref.read(automaticBackupServiceProvider).setScheduled(isOn: isOn),
  ),
  settingsMusicFoldersPageProvider.overrideWith(
    (ref) =>
        (BuildContext _) => const MusicFoldersPage(),
  ),
  settingsAllFeaturesPageProvider.overrideWithValue((_) => const AllFeaturesPage()),
  settingsSoundPageProvider.overrideWithValue(
    ({required bool showLevelling}) => SoundPage(showLevelling: showLevelling),
  ),
  settingsOpenEffectsProvider.overrideWithValue(showEffectsSheet),
  sourceCodeLinkOverride,
  privacyPolicyLinkOverride,
  ...playerOverrides(),
  ...featureActionOverrides(),
  ...analysisOverrides(),
  ...libraryChordsOverrides(),
  ...lyricsOverrides(),
];
