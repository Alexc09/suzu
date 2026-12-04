import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What the Library asks other parts of the app to do with songs. Features
/// never import each other, so the app fills this in at start (the player
/// bar's `PlayerController`, the playlists' "Add to playlist" sheet). The
/// default does nothing, so the Library works alone in tests.
class LibrarySongActions {
  const LibrarySongActions({
    this.playSongs = _ignorePlay,
    this.playNext = _ignoreSongs,
    this.addToEndOfQueue = _ignoreSongs,
    this.addToPlaylist = _ignoreAddToPlaylist,
  });

  /// Replaces the queue with [songIds] and plays from [startIndex]; with
  /// [shuffle] the player shuffles the list (smart shuffle) first.
  final void Function(List<int> songIds, {int startIndex, bool shuffle})
  playSongs;
  final void Function(List<int> songIds) playNext;
  final void Function(List<int> songIds) addToEndOfQueue;

  /// Opens the "Add to playlist" sheet.
  final void Function(BuildContext context, List<int> songIds) addToPlaylist;
}

void _ignorePlay(
  List<int> songIds, {
  int startIndex = 0,
  bool shuffle = false,
}) {
  // No player wired in (tests, previews): playing does nothing.
}

void _ignoreSongs(List<int> songIds) {
  // No player wired in (tests, previews).
}

void _ignoreAddToPlaylist(BuildContext context, List<int> songIds) {
  // No playlists sheet wired in (tests, previews).
}

final librarySongActionsProvider = Provider<LibrarySongActions>(
  (ref) => const LibrarySongActions(),
);

/// The AI master switch (spec §6.1). Off hides the Styles tab and the Filter
/// button. The app overrides this with the Settings value once Settings
/// exists; until then AI parts show.
final libraryAiEnabledProvider = Provider<bool>((ref) => true);
