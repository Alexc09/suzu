import 'package:flutter/widgets.dart';

import 'list_source.dart';

/// How the songs after the current one are ordered (user decision, 2026-12-04).
enum ShuffleKind {
  /// The list's own order.
  off,

  /// Plain random order. Songs by one artist are not kept apart.
  random,

  /// Each next song is similar to the one before (needs AI tags).
  similarity,
}

/// A list page's Shuffle button for [songIds] (in list order), named [listName] in "Playing
/// from" (null: the seam's own name). The shuffle covers only this list (user decision,
/// 2026-12-05); [isWholeLibrary] says the list holds every song (Library › Songs with no filter).
/// A tap plays a plain Shuffle at once; [withOptions] (the ▾ part or a long-press) opens the
/// Shuffle sheet first. [source] is the kind of list, for the snackbar's wording, and [listId]
/// (a playlist, smart playlist or mix) or [listKey] (a label) says which one it is, so "Playing
/// from" can open it. Filled in by the
/// app; features never import each other.
typedef ShuffleSongsCallback =
    Future<void> Function(
      BuildContext context,
      List<int> songIds, {
      String? listName,
      bool isWholeLibrary,
      bool withOptions,
      ListSource? source,
      int? listId,
      String? listKey,
    });
