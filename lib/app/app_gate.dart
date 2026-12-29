import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/app_localizations.dart';
import '../core/widgets/save_or_tell.dart';
import '../data/chords/chords_settings.dart';
import '../data/playback/speed_pitch_controller.dart';
import '../data/sound/effects_controller.dart';
import '../features/library_scan/music_folder_picker_step.dart';
import '../features/library_scan/music_folder_picker_view_model.dart';
import '../features/now_playing/chords/chord_analysis_controller.dart';
import '../features/now_playing/now_playing_mode.dart';
import '../features/now_playing/now_playing_page.dart';
import '../features/now_playing/now_playing_view_model.dart';
import '../features/now_playing/speed_pitch_sheet.dart';
import '../features/onboarding/onboarding_flow.dart';
import '../features/onboarding/onboarding_state.dart';
import '../features/onboarding/onboarding_view_model.dart';
import '../features/player_bar/player_bar.dart';
import '../features/settings/app_settings.dart';
import '../features/settings/app_settings_view_model.dart';
import '../features/settings/playback/playback_settings_view_model.dart';
import '../platform/providers.dart';
import 'analysis/analysis_wiring.dart';
import 'car/car_library_sync.dart';
import 'feature_tour/feature_tour_page.dart';
import 'rescue/song_rescue_flow.dart';
import 'shell/app_shell.dart';
import 'wiring/auto_backup.dart';
import 'wiring/cover_hue_sync.dart';
import 'wiring/now_playing_extras_sync.dart';
import 'wiring/now_playing_front.dart';
import 'wiring/service_queue_wiring.dart';
import 'wiring/opened_files.dart';
import 'wiring/play_recorder.dart';
import 'wiring/player_failure_messages.dart';
import 'wiring/sound_save_messages.dart';
import 'wiring/playing_list_words.dart';
import 'wiring/playing_playlist.dart';
import 'wiring/full_backup_messages.dart';
import 'wiring/interrupted_save_messages.dart';
import 'wiring/library_chords_wiring.dart';
import 'wiring/memory_pressure.dart';
import 'wiring/rescan_on_resume.dart';
import 'wiring/song_file_end_messages.dart';
import 'wiring/song_loudness_sync.dart';
import 'wiring/song_tempo_sync.dart';
import 'wiring/start_page.dart';
import 'wiring/start_screen_theme.dart';
import 'wiring/start_up_scan.dart';
import 'wiring/song_restore_messages.dart';

/// What a widget's cover or title tap asks for (Kotlin extras/OpenRequests.NOW_PLAYING).
const String openNowPlayingRequest = 'now_playing';

/// A tap on the notification "Analysing chords" asks for a song's chords: this and the song's id
/// (Kotlin extras/OpenRequests.CHORDS_OF).
const String openChordsRequestPrefix = 'chords:';

/// Where a tap from outside the app opens Now playing, and in which mode; null: the app stays where
/// it was. The chords open only for the song playing (design §1i, the notification).
NowPlayingMode? nowPlayingModeOf(String? request, {required int? playingSongId}) {
  if (request == openNowPlayingRequest) return NowPlayingMode.cover;
  if (request == null || !request.startsWith(openChordsRequestPrefix)) return null;
  final songId = int.tryParse(request.substring(openChordsRequestPrefix.length));
  return songId != null && songId == playingSongId ? NowPlayingMode.chords : null;
}

AnalysisStart _analysisStart(OnboardingAnalysisChoice choice) => switch (choice) {
  OnboardingAnalysisChoice.startNow => AnalysisStart.now,
  OnboardingAnalysisChoice.onlyWhileCharging => AnalysisStart.onlyWhileCharging,
  OnboardingAnalysisChoice.notNow => AnalysisStart.notNow,
};

/// Shows onboarding on the first start, then the main shell (brief §4A, wiring note 5).
class AppGate extends ConsumerWidget {
  const AppGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => _OpenRequests(child: _page(context, ref));

  Widget _page(BuildContext context, WidgetRef ref) {
    final isOnboardingFinished = ref.watch(
      appSettingsProvider.select((settings) => settings.isOnboardingFinished),
    );
    if (!isOnboardingFinished) {
      // The folder picker's state is freed with its step, so Back from "Pick music folders"
      // lost the user's unticks (R1-A03). Keep it while onboarding is open, from the folders
      // step on (listing folders needs music access).
      if (ref.watch(onboardingProvider.select((state) => state.hasReachedFolders))) {
        ref.listen(musicFolderPickerProvider, (_, _) {});
      }
      return OnboardingFlow(
        folderStep: (context, {required header, required continueLabel, required onSaved}) =>
            MusicFolderPickerStep(header: header, continueLabel: continueLabel, onSaved: onSaved),
        onFinished: (choice) => _finishOnboarding(context, ref, choice),
      );
    }
    return const _MainShell();
  }

  /// The feature tour opens here only, so it comes once, right after a first start, and never for
  /// somebody who updates the app. Nothing about it is saved: closed in the middle, it is over.
  Future<void> _finishOnboarding(
    BuildContext context,
    WidgetRef ref,
    OnboardingAnalysisChoice choice,
  ) async {
    // A second tap on Done while the first one is still at work.
    if (ref.read(appSettingsProvider).isOnboardingFinished) return;
    // When it can't be saved, the setup is over all the same, and comes again at the next start.
    await saveOrTell(context, () async {
      await ref.read(appSettingsProvider.notifier).finishOnboarding(_analysisStart(choice));
      return true;
    });
    if (context.mounted) {
      unawaited(Navigator.of(context).push(FeatureTourPage.route(context)));
    }
  }
}

/// Opens what was asked for from outside the app, when the app starts with it and while it runs: a
/// tap on a widget or a notification, and a file that another app opens with this one. A file plays
/// during onboarding too.
class _OpenRequests extends ConsumerStatefulWidget {
  const _OpenRequests({required this.child});

  final Widget child;

  @override
  ConsumerState<_OpenRequests> createState() => _OpenRequestsState();
}

class _OpenRequestsState extends ConsumerState<_OpenRequests> {
  StreamSubscription<void>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = ref.read(playerServiceProvider).openRequests.listen((_) => _openRequested());
    WidgetsBinding.instance.addPostFrameCallback((_) => _openRequested());
    // A song that can't be played: says so in a snackbar (the service skips it).
    ref
      ..read(playerFailureMessagesProvider)
      ..read(soundSaveMessagesProvider);
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _openRequested() async {
    final request = await ref.read(playerServiceProvider).takeOpenRequest();
    if (!mounted) return;
    final fileId = openedFileIdOf(request);
    if (fileId != null) {
      if (await ref.read(openedFilesProvider).play(fileId) && mounted) {
        _showNowPlaying(NowPlayingMode.cover);
      }
      return;
    }
    if (!ref.read(appSettingsProvider).isOnboardingFinished) return;
    final mode = nowPlayingModeOf(request, playingSongId: ref.read(nowPlayingSongIdProvider));
    if (mode == null) return;
    _showNowPlaying(mode);
  }

  /// [NowPlayingMode.cover] leaves a Now playing that is open already in the mode it is in.
  void _showNowPlaying(NowPlayingMode mode) {
    final isOpen = ref.read(nowPlayingObserverProvider).isOpen;
    final isForChords = mode == NowPlayingMode.chords;
    showNowPlaying(Navigator.of(context), isOpen: isOpen, startsInChords: isForChords);
    if (isOpen && isForChords) ref.read(chordsAskedProvider.notifier).ask();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The shell with the mini player; checks the music folders for changes at app start and each
/// time the app comes back to the front.
class _MainShell extends ConsumerStatefulWidget {
  const _MainShell();

  @override
  ConsumerState<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<_MainShell> {
  /// The language that "Playing from" was last worded in.
  String? _wordedIn;

  @override
  void initState() {
    super.initState();
    // Started after the first frame: a provider may not change while the tree builds, and the error
    // was lost in the unawaited future, so the start-up rescan quietly never ran in debug builds.
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(ref.read(startUpScanProvider)()));
    // On-phone song analysis: saves what the background job analysed while the app was closed
    // and follows the user's choice from now on.
    ref.read(analysisJobRunnerProvider);
    // Speed and pitch stay until reset (design): read the saved value and send it to the player.
    ref.read(speedPitchProvider);
    // The effects for every song: the player's badge and the sheet EQ & FX show them.
    ref.read(effectsProvider);
    // Play stats: saves the songs the playback service recorded, also while the app was closed.
    ref.read(playRecorderRunnerProvider);
    // Automatic backup when one is due (Settings › Backup), now and when the app comes back.
    ref.read(autoBackupRunnerProvider);
    // Android Auto: keeps the car's browse tree up to date (the car reads it without Flutter).
    ref.read(carLibrarySyncProvider);
    // Like and Shuffle on the notification, lock screen and widgets, and the widgets' colours.
    ref.read(nowPlayingExtrasSyncProvider);
    // The widget's or Android Auto's Shuffle all replaces the queue inside the service: follow it.
    ref.read(serviceQueueSyncProvider);
    // A playlist renamed while it plays: "Playing from" shows the new name.
    ref.read(playingPlaylistNameSyncProvider);
    // The theme's colours follow the playing song's cover.
    ref.read(coverHueSyncProvider);
    // The delay effect keeps the beat: the playback service needs each song's BPM.
    ref.read(songTempoSyncProvider);
    // Loudness levelling: the playback service needs each song's measured loudness by its
    // MediaStore id now, which Android can change.
    ref.read(songLoudnessSyncProvider);
    // Android is short of memory: lets go of the sound data until it is needed again.
    ref.read(memoryPressureProvider);
    // Android's start screen takes the colour of the theme picked in Settings › Look.
    ref.read(startScreenThemeSyncProvider);
    // Says so when the app's end cut off a .zip export or a new song file, and deletes the half file.
    ref.read(interruptedSaveMessagesProvider);
    // Says how a backup with all songs ended while the Backup page is closed, also in an earlier run.
    ref.read(fullBackupMessagesProvider);
    ref.read(songRestoreMessagesProvider);
    // Says how the save of a new song file ended when its sheet is closed.
    ref.read(songFileEndMessagesProvider);
    // Songs the app's end broke while they were trimmed or their tags saved: asks to put them back.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(ref.read(songRescueFlowProvider).askAtStart()),
    );
    ref.read(songRescueAfterAccessProvider);
    // New songs: looks again each time the app comes back to the front (not after quick switches).
    ref.read(rescanOnResumeProvider);
    // Settings › Playback: sends the saved choices to the player, and keeps the last tab for
    // "Open the app on › Last page".
    ref.read(playbackSettingsProvider);
    ref.read(lastTabRecorderProvider);
    // Read before the first press on Chords, so a saved Detailed does not start Fast chords.
    ref.read(chordsSettingsProvider);
    // Chords asked for before the app was closed: saves those that finished meanwhile.
    ref.read(chordAnalysisProvider);
    // Settings › "Analyse chords for all songs": saves what the run did meanwhile.
    ref.read(libraryChordsRunnerProvider);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final l10n = AppLocalizations.of(context);
    if (l10n.localeName == _wordedIn) return;
    _wordedIn = l10n.localeName;
    // After this frame: a provider may not change while the tree builds.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(wordPlayingListIn(ref, l10n));
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasSong = ref.watch(miniPlayerViewModelProvider.select((state) => state != null));
    return AppShell(
      miniPlayer: hasSong
          ? PlayerBar(
              onOpen: () => Navigator.of(context).push(NowPlayingPage.route()),
              onOpenSpeedPitch: () => showSpeedPitchSheet(context),
            )
          : null,
    );
  }
}
