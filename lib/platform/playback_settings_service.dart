import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pigeon_playback_settings_service.dart';

/// Settings › Playback as the Kotlin player needs them: what it does between songs and around
/// pauses. Flutter saves the user's choices; the player keeps a copy, because the playback
/// service also runs while Flutter is not running.
abstract interface class PlaybackSettingsService {
  /// Applies the choices at once. [songFade] and [pauseFade] are zero when off.
  Future<void> apply({
    required bool isGapless,
    required Duration songFade,
    required Duration pauseFade,
    required bool isResumeAfterCallOn,
    required bool isPlayOnHeadphonesOn,
    required bool isSkipSilenceOn,
    required bool isKeepQueueOn,
  });
}

final playbackSettingsServiceProvider = Provider<PlaybackSettingsService>(
  (ref) => PigeonPlaybackSettingsService(),
);
