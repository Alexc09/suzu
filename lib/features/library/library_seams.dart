import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/list_source.dart';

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
    this.editTags = _ignoreEditTags,
    this.trimSong,
  });

  /// Replaces the queue with [songIds] and plays from [startIndex]. [listName] is what
  /// "Playing from" says (an album, artist or folder page's name); null names the Library. [listKey] is
  /// the id of a list that can change its name, a chord progression.
  final void Function(
    List<int> songIds, {
    int startIndex,
    String? listName,
    ListSource? source,
    String? listKey,
  })
  playSongs;

  /// The Shuffle button: a plain Shuffle of the list, or the Shuffle sheet first.
  final ShuffleSongsCallback shuffleSongs;
  final void Function(List<int> songIds) playNext;
  final void Function(List<int> songIds) addToEndOfQueue;

  /// Opens the "Add to playlist" sheet.
  final void Function(BuildContext context, List<int> songIds) addToPlaylist;

  /// Opens the tag editor for [songIds]. [listName] is the album's name when the whole album is
  /// edited.
  final void Function(BuildContext context, List<int> songIds, {String? listName}) editTags;

  /// Song ⋮ › Trim song: opens the Trim song page for one song. Null hides the item.
  final void Function(BuildContext context, int songId)? trimSong;
}

void _ignorePlay(
  List<int> songIds, {
  int startIndex = 0,
  String? listName,
  ListSource? source,
  String? listKey,
}) {
  // No player wired in (tests, previews): playing does nothing.
}

Future<void> _ignoreShuffle(
  BuildContext context,
  List<int> songIds, {
  String? listName,
  bool isWholeLibrary = false,
  bool withOptions = false,
  ListSource? source,
  int? listId,
  String? listKey,
}) async {
  // No player wired in (tests, previews): shuffling does nothing.
}

void _ignoreSongs(List<int> songIds) {
  // No player wired in (tests, previews).
}

void _ignoreAddToPlaylist(BuildContext context, List<int> songIds) {
  // No playlists sheet wired in (tests, previews).
}

void _ignoreEditTags(BuildContext context, List<int> songIds, {String? listName}) {
  // No tag editor wired in (tests, previews).
}

final librarySongActionsProvider = Provider<LibrarySongActions>(
  (ref) => const LibrarySongActions(),
);
