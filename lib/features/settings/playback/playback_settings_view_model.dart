import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart' show tuningProvider;
import '../../../data/settings/settings_providers.dart';
import '../../../data/sound/sound_saves.dart';
import '../../../platform/playback_settings_service.dart';
import 'playback_settings.dart';

/// Settings › Playback. Reads the saved choices, sends them to the player (also at app start and
/// after a restore, when the app reads this again), and saves and sends each change.
class PlaybackSettingsViewModel extends AsyncNotifier<PlaybackSettings> {
  @override
  Future<PlaybackSettings> build() async {
    final saved = await ref.read(keyValueSettingsProvider).readAll();
    final settings = PlaybackSettings.fromJson(saved);
    unawaited(_restore(settings));
    return settings;
  }

  /// Nobody changed anything: a failure is not told. The choice is sent again at the next start.
  Future<void> _restore(PlaybackSettings settings) async {
    final saves = ref.read(soundSavesProvider.notifier);
    final failure = await _sendToPlayer(settings);
    if (failure != null) saves.failed(SoundSave.playback, failure, tells: false);
  }

  Future<void> setGapless(bool isOn) => _update((s) => s.copyWith(isGapless: isOn));

  Future<void> setSongFade(SongFade fade) => _update((s) => s.copyWith(songFade: fade));

  Future<void> setFadeOnPause(bool isOn) => _update((s) => s.copyWith(isFadeOnPauseOn: isOn));

  Future<void> setStartPage(StartPage page) => _update((s) => s.copyWith(startPage: page));

  Future<void> setResumeAfterCall(bool isOn) =>
      _update((s) => s.copyWith(isResumeAfterCallOn: isOn));

  Future<void> setPlayOnHeadphones(bool isOn) =>
      _update((s) => s.copyWith(isPlayOnHeadphonesOn: isOn));

  Future<void> setSkipSilence(bool isOn) => _update((s) => s.copyWith(isSkipSilenceOn: isOn));

  Future<void> setKeepQueue(bool isOn) => _update((s) => s.copyWith(isKeepQueueOn: isOn));

  Future<void> _update(PlaybackSettings Function(PlaybackSettings) change) async {
    final current = await future;
    final next = change(current);
    final saves = ref.read(soundSavesProvider.notifier);
    if (next == current && !saves.isUnsaved(SoundSave.playback)) return;
    state = AsyncData(next);
    // The player gets it also when it could not be saved here, as on a full phone.
    Object? failure;
    try {
      await ref.read(keyValueSettingsProvider).writeAll(next.toJson());
    } on Exception catch (error) {
      failure = error;
    }
    failure = await _sendToPlayer(next) ?? failure;
    failure == null ? saves.worked(SoundSave.playback) : saves.failed(SoundSave.playback, failure);
  }

  /// How long "Fade on pause and play" eases the volume out and in.
  Duration get _pauseFadeLength =>
      Duration(milliseconds: ref.read(tuningProvider).playback.pauseFadeMs);

  /// What went wrong, or null. The player follows also when its own copy can't be written.
  Future<Object?> _sendToPlayer(PlaybackSettings settings) async {
    try {
      await ref
          .read(playbackSettingsServiceProvider)
          .apply(
            isGapless: settings.isGapless,
            songFade: settings.songFade.length,
            pauseFade: settings.isFadeOnPauseOn ? _pauseFadeLength : Duration.zero,
            isResumeAfterCallOn: settings.isResumeAfterCallOn,
            isPlayOnHeadphonesOn: settings.isPlayOnHeadphonesOn,
            isSkipSilenceOn: settings.isSkipSilenceOn,
            isKeepQueueOn: settings.isKeepQueueOn,
          );
      return null;
    } on PlatformException catch (error) {
      return error;
    }
  }
}

final playbackSettingsProvider = AsyncNotifierProvider<PlaybackSettingsViewModel, PlaybackSettings>(
  PlaybackSettingsViewModel.new,
);
