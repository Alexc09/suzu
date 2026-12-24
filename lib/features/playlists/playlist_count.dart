import '../../core/l10n/app_localizations.dart';
import '../../shared/song_lists/playlist_length.dart';
import 'shown_songs.dart';

/// Under a playlist's name: "22 songs · 1 h 33 min", or "8 of 22 songs · 31 min" while the filter
/// hides some. [isSoFar]: analysis may still add songs to this smart playlist.
String playlistCountText(
  AppLocalizations l10n, {
  required int total,
  required ShownSongs shown,
  bool isSoFar = false,
}) {
  final shownCount = shown.songIds.length;
  final isPart = shownCount < total;
  final count = switch ((isPart, isSoFar)) {
    (true, false) => l10n.playlistsShownOf(shownCount, total),
    (true, true) => l10n.smartShownOfSoFar(shownCount, total),
    (false, false) => l10n.songCount(total),
    (false, true) => l10n.smartCardCountSoFar(total),
  };
  return shownCount == 0
      ? count
      : l10n.playlistsCountAndLength(count, playlistLength(l10n, shown.duration));
}
