import 'package:flutter/foundation.dart';

/// Settings › Playback › "Fade between songs" (design: Off / Short / Long).
enum SongFade {
  off(Duration.zero),
  short(Duration(seconds: 2)),
  long(Duration(seconds: 6));

  const SongFade(this.length);

  /// The whole change from one song to the next (design: "2 seconds", "6 seconds").
  final Duration length;
}

/// Settings › Playback › "Open the app on" (design: Home / Library / Last page). "Last page" is
/// the main tab the user was on when the app was last used.
enum StartPage { home, library, last }

/// Every choice on Settings › Playback, with the design's defaults (tonal-settings.js
/// DEFAULTS.play). Saved in the app's settings file, so a backup holds them.
@immutable
class PlaybackSettings {
  const PlaybackSettings({
    this.isGapless = true,
    this.songFade = SongFade.off,
    this.isFadeOnPauseOn = false,
    this.startPage = StartPage.home,
    this.isResumeAfterCallOn = true,
    this.isPlayOnHeadphonesOn = false,
    this.isSkipSilenceOn = false,
    this.isKeepQueueOn = false,
  });

  final bool isGapless;
  final SongFade songFade;
  final bool isFadeOnPauseOn;
  final StartPage startPage;
  final bool isResumeAfterCallOn;
  final bool isPlayOnHeadphonesOn;
  final bool isSkipSilenceOn;

  /// The queue also comes back after the user closed the app or dismissed the media card.
  final bool isKeepQueueOn;

  static const String gaplessKey = 'playback.gapless';
  static const String songFadeKey = 'playback.songFade';
  static const String fadeOnPauseKey = 'playback.fadeOnPause';
  static const String startPageKey = 'playback.startPage';
  static const String resumeAfterCallKey = 'playback.resumeAfterCall';
  static const String playOnHeadphonesKey = 'playback.playOnHeadphones';
  static const String skipSilenceKey = 'playback.skipSilence';
  static const String keepQueueKey = 'playback.keepQueue';

  /// Reads saved settings; a missing key or a value of the wrong type keeps the default.
  factory PlaybackSettings.fromJson(Map<String, Object?> json) {
    const defaults = PlaybackSettings();
    bool flag(String key, bool fallback) => switch (json[key]) {
      final bool value => value,
      _ => fallback,
    };
    T? named<T extends Enum>(List<T> values, Object? name) =>
        values.where((value) => value.name == name).firstOrNull;
    return PlaybackSettings(
      isGapless: flag(gaplessKey, defaults.isGapless),
      songFade: named(SongFade.values, json[songFadeKey]) ?? defaults.songFade,
      isFadeOnPauseOn: flag(fadeOnPauseKey, defaults.isFadeOnPauseOn),
      startPage: named(StartPage.values, json[startPageKey]) ?? defaults.startPage,
      isResumeAfterCallOn: flag(resumeAfterCallKey, defaults.isResumeAfterCallOn),
      isPlayOnHeadphonesOn: flag(playOnHeadphonesKey, defaults.isPlayOnHeadphonesOn),
      isSkipSilenceOn: flag(skipSilenceKey, defaults.isSkipSilenceOn),
      isKeepQueueOn: flag(keepQueueKey, defaults.isKeepQueueOn),
    );
  }

  Map<String, Object?> toJson() => {
    gaplessKey: isGapless,
    songFadeKey: songFade.name,
    fadeOnPauseKey: isFadeOnPauseOn,
    startPageKey: startPage.name,
    resumeAfterCallKey: isResumeAfterCallOn,
    playOnHeadphonesKey: isPlayOnHeadphonesOn,
    skipSilenceKey: isSkipSilenceOn,
    keepQueueKey: isKeepQueueOn,
  };

  PlaybackSettings copyWith({
    bool? isGapless,
    SongFade? songFade,
    bool? isFadeOnPauseOn,
    StartPage? startPage,
    bool? isResumeAfterCallOn,
    bool? isPlayOnHeadphonesOn,
    bool? isSkipSilenceOn,
    bool? isKeepQueueOn,
  }) => PlaybackSettings(
    isGapless: isGapless ?? this.isGapless,
    songFade: songFade ?? this.songFade,
    isFadeOnPauseOn: isFadeOnPauseOn ?? this.isFadeOnPauseOn,
    startPage: startPage ?? this.startPage,
    isResumeAfterCallOn: isResumeAfterCallOn ?? this.isResumeAfterCallOn,
    isPlayOnHeadphonesOn: isPlayOnHeadphonesOn ?? this.isPlayOnHeadphonesOn,
    isSkipSilenceOn: isSkipSilenceOn ?? this.isSkipSilenceOn,
    isKeepQueueOn: isKeepQueueOn ?? this.isKeepQueueOn,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaybackSettings &&
      other.isGapless == isGapless &&
      other.songFade == songFade &&
      other.isFadeOnPauseOn == isFadeOnPauseOn &&
      other.startPage == startPage &&
      other.isResumeAfterCallOn == isResumeAfterCallOn &&
      other.isPlayOnHeadphonesOn == isPlayOnHeadphonesOn &&
      other.isSkipSilenceOn == isSkipSilenceOn &&
      other.isKeepQueueOn == isKeepQueueOn;

  @override
  int get hashCode => Object.hash(
    isGapless,
    songFade,
    isFadeOnPauseOn,
    startPage,
    isResumeAfterCallOn,
    isPlayOnHeadphonesOn,
    isSkipSilenceOn,
    isKeepQueueOn,
  );
}
