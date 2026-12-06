import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart' show tuningProvider;
import '../../../data/settings/settings_providers.dart';
import '../../../platform/playback_settings_service.dart';
import 'playback_settings.dart';

/// Settings › Playback. Reads the saved choices, sends them to the player (also at app start and
/// after a restore, when the app reads this again), and saves and sends each change.
class PlaybackSettingsViewModel extends AsyncNotifier<PlaybackSettings> {
  @override
  Future<PlaybackSettings> build() async {
    final saved = await ref.read(keyValueSettingsProvider).readAll();
    final settings = PlaybackSettings.fromJson(saved);
    unawaited(_sendToPlayer(settings));
    return settings;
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

  Future<void> _update(PlaybackSettings Function(PlaybackSettings) change) async {
    final current = await future;
    final next = change(current);
    if (next == current) return;
    state = AsyncData(next);
    await ref.read(keyValueSettingsProvider).writeAll(next.toJson());
    await _sendToPlayer(next);
  }

  /// How long "Fade on pause and play" eases the volume out and in.
  Duration get _pauseFadeLength =>
      Duration(milliseconds: ref.read(tuningProvider).playback.pauseFadeMs);

  /// A failed send is reported; the choice stays saved and is sent again at the next start.
  Future<void> _sendToPlayer(PlaybackSettings settings) async {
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
          );
    } on PlatformException catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'playback settings',
          context: ErrorDescription('while sending Settings › Playback to the player'),
        ),
      );
    }
  }
}

final playbackSettingsProvider = AsyncNotifierProvider<PlaybackSettingsViewModel, PlaybackSettings>(
  PlaybackSettingsViewModel.new,
);
