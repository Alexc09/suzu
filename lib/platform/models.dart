/// Plain value types of the platform layer, for every other layer to import.
library;

export 'audio_permission_denied_exception.dart';
export 'music_place_not_supported_exception.dart';
export 'file_export_exception.dart';
export 'song_analysis_exception.dart';
export 'models/analysis_job_status.dart';
export 'models/battery_helper_info.dart';
export 'models/export_folder.dart';
export 'models/finished_play.dart';
export 'models/music_folder.dart';
export 'models/opened_file.dart';
export 'models/player_state.dart';
export 'models/queue_item.dart';
export 'models/service_queue_change.dart';
export 'models/sleep_timer_state.dart';
export 'models/song_analysis_result.dart';
export 'models/song_chords.dart';
export 'models/song_failure.dart';
export 'models/song_play_event.dart';
export 'models/song_record.dart';
export 'models/sound_effects.dart';
export 'models/sound_settings.dart';
export 'models/text_file.dart';

/// A tap on Like or Shuffle in a part Android draws: the media notification, the lock screen or
/// a home-screen widget (design tonal-android-extras.html).
sealed class NowPlayingExtrasTap {
  const NowPlayingExtrasTap();
}

/// The heart: add [songId] to Favourites, or take it out.
final class LikeTapped extends NowPlayingExtrasTap {
  const LikeTapped(this.songId);

  final int songId;

  @override
  bool operator ==(Object other) => other is LikeTapped && other.songId == songId;

  @override
  int get hashCode => songId.hashCode;
}

/// Shuffle on or off for the songs playing now.
final class ShuffleTapped extends NowPlayingExtrasTap {
  const ShuffleTapped();

  @override
  bool operator ==(Object other) => other is ShuffleTapped;

  @override
  int get hashCode => 0;
}

/// The widget colours: [surfaceContainer, onSurface, onSurfaceVariant, primary, onPrimary,
/// secondaryContainer, onSecondaryContainer, surfaceContainerHigh] as ARGB ints.
typedef ExtrasColourList = List<int>;
