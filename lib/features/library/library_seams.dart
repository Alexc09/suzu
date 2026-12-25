import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/list_source.dart';

/// How the Library plays its lists. Features never import each other, so the
/// app fills this in at start with the player bar's `PlayerController`. The
/// default does nothing, so the Library works alone in tests.
class LibrarySongActions {
  const LibrarySongActions({this.playSongs = _ignorePlay, this.shuffleSongs = _ignoreShuffle});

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

final librarySongActionsProvider = Provider<LibrarySongActions>(
  (ref) => const LibrarySongActions(),
);
