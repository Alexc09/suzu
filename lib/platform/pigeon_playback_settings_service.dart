import 'bridge/bridge.g.dart' as pg;
import 'playback_settings_service.dart';

/// [PlaybackSettingsService] backed by the Kotlin PlaybackSettingsBridge.
class PigeonPlaybackSettingsService implements PlaybackSettingsService {
  PigeonPlaybackSettingsService({pg.PlaybackSettingsHostApi? hostApi})
    : _hostApi = hostApi ?? pg.PlaybackSettingsHostApi();

  final pg.PlaybackSettingsHostApi _hostApi;

  @override
  Future<void> apply({
    required bool isGapless,
    required Duration songFade,
    required Duration pauseFade,
    required bool isResumeAfterCallOn,
    required bool isPlayOnHeadphonesOn,
    required bool isSkipSilenceOn,
    required bool isKeepQueueOn,
  }) => _hostApi.setPlaybackSettings(
    pg.PlaybackSettings(
      isGapless: isGapless,
      songFadeMs: songFade.inMilliseconds,
      pauseFadeMs: pauseFade.inMilliseconds,
      isResumeAfterCallOn: isResumeAfterCallOn,
      isPlayOnHeadphonesOn: isPlayOnHeadphonesOn,
      isSkipSilenceOn: isSkipSilenceOn,
      isKeepQueueOn: isKeepQueueOn,
    ),
  );
}
