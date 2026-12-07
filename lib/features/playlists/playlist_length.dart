import '../../core/l10n/app_localizations.dart';
import '../../data/queries/library_song.dart';

/// "48 min", or "1 h 33 min" from an hour up, to the nearest minute.
String playlistLength(AppLocalizations l10n, Duration duration) {
  final minutes = (duration.inSeconds / Duration.secondsPerMinute).round();
  if (minutes < Duration.minutesPerHour) return l10n.playlistsMinutes(minutes);
  return l10n.playlistsHoursMinutes(
    minutes ~/ Duration.minutesPerHour,
    minutes % Duration.minutesPerHour,
  );
}

/// Every song's length added up.
Duration totalDuration(Iterable<LibrarySong> songs) =>
    Duration(milliseconds: songs.fold(0, (sum, song) => sum + song.durationMs));
