import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What can be done with songs from any page: the items of the song ⋮ menu. The app fills this in
/// at start (`lib/app/wiring/feature_actions.dart`). A null action hides its item, so the pages
/// work alone in tests.
@immutable
class SongActions {
  const SongActions({
    this.playNext,
    this.addToEndOfQueue,
    this.addToPlaylist,
    this.openAlbum,
    this.openArtist,
    this.editTags,
    this.trimSong,
  });

  final void Function(List<int> songIds)? playNext;
  final void Function(List<int> songIds)? addToEndOfQueue;

  /// Opens the "Add to playlist" sheet.
  final void Function(BuildContext context, List<int> songIds)? addToPlaylist;

  /// Opens the page of the album or artist called by that name; does nothing when the library has
  /// none.
  final void Function(BuildContext context, String album)? openAlbum;
  final void Function(BuildContext context, String artist)? openArtist;

  /// Opens the tag editor for these songs. `listName` is the album's name when the whole album is
  /// edited.
  final void Function(BuildContext context, List<int> songIds, {String? listName})? editTags;

  /// Opens the Trim song page for one song.
  final void Function(BuildContext context, int songId)? trimSong;
}

final songActionsProvider = Provider<SongActions>((ref) => const SongActions());
