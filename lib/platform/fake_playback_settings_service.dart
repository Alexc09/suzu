import 'package:flutter/services.dart' show PlatformException;

import 'playback_settings_service.dart';

/// What the player was last told, for tests and screen work.
class FakePlaybackSettingsService implements PlaybackSettingsService {
  /// Every call, oldest first, as a map of the named arguments.
  final List<Map<String, Object>> applied = [];

  /// A full phone: the player follows, and the call fails.
  bool isFull = false;

  Map<String, Object>? get last => applied.isEmpty ? null : applied.last;

  @override
  Future<void> apply({
    required bool isGapless,
    required Duration songFade,
    required Duration pauseFade,
    required bool isResumeAfterCallOn,
    required bool isPlayOnHeadphonesOn,
    required bool isSkipSilenceOn,
    required bool isKeepQueueOn,
  }) async {
    applied.add({
      'isGapless': isGapless,
      'songFade': songFade,
      'pauseFade': pauseFade,
      'isResumeAfterCallOn': isResumeAfterCallOn,
      'isPlayOnHeadphonesOn': isPlayOnHeadphonesOn,
      'isSkipSilenceOn': isSkipSilenceOn,
      'isKeepQueueOn': isKeepQueueOn,
    });
    if (isFull) throw PlatformException(code: 'IOException');
  }
}
