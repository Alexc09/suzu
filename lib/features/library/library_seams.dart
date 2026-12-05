import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/shuffle/shuffle_choice.dart';

/// What the Library asks other parts of the app to do with songs. Features
/// never import each other, so the app fills this in at start (the player
/// bar's `PlayerController`, the playlists' "Add to playlist" sheet). The
/// default does nothing, so the Library works alone in tests.
class LibrarySongActions {
  const LibrarySongActions({
    this.playSongs = _ignorePlay,
    this.shuffleSongs = _ignoreShuffle,
    this.playNext = _ignoreSongs,
    this.addToEndOfQueue = _ignoreSongs,
    this.addToPlaylist = _ignoreAddToPlaylist,
  });

  /// Replaces the queue with [songIds] and plays from [startIndex].
  final void Function(List<int> songIds, {int startIndex}) playSongs;

  /// The Shuffle button: a plain Shuffle of the list, or the Shuffle sheet first.
  final ShuffleSongsCallback shuffleSongs;
  final void Function(List<int> songIds) playNext;
  final void Function(List<int> songIds) addToEndOfQueue;

  /// Opens the "Add to playlist" sheet.
  final void Function(BuildContext context, List<int> songIds) addToPlaylist;
}

void _ignorePlay(List<int> songIds, {int startIndex = 0}) {
  // No player wired in (tests, previews): playing does nothing.
}

Future<void> _ignoreShuffle(
  BuildContext context,
  List<int> songIds, {
  String? listName,
  bool isWholeLibrary = false,
  bool withOptions = false,
}) async {
  // No player wired in (tests, previews): shuffling does nothing.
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
