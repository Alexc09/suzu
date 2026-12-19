import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/list_source.dart';

/// Plays [songIds] from [startIndex].
/// [listName] is what "Playing from" says (the playlist's name); [source] and [listId] say which
/// playlist it is (Favourites has no id).
typedef PlaySongsCallback =
    void Function(
      List<int> songIds, {
      int startIndex,
      String? listName,
      ListSource? source,
      int? listId,
    });

/// Queues songs (Play next, Add to end of queue; spec §6.10).
typedef QueueSongsCallback = void Function(List<int> songIds);

/// Opens a page or sheet that belongs to another feature, from [context].
typedef OpenFromContext = void Function(BuildContext context);

void _playNothing(
  List<int> songIds, {
  int startIndex = 0,
  String? listName,
  ListSource? source,
  int? listId,
}) {}

/// What the Playlists screens need from other features. Features never import each other, so
/// the app fills this in at start (the wiring agent overrides [playlistsActionsProvider]).
///
/// [onPlaySongs] has a no-op default so the screens work alone. Every other callback is null
/// until wired, and its button or menu item is hidden while it is null, so no control does
/// nothing when tapped.
@immutable
class PlaylistsActions {
  const PlaylistsActions({
    this.onPlaySongs = _playNothing,
    this.onShuffleSongs,
    this.onPlayNext,
    this.onAddToEnd,
    this.onExportPlaylist,
    this.onExportSmartPlaylist,
    this.onExportFavourites,
    this.onExportAllPlaylists,
    this.onGoToSongs,
    this.onGoToAlbum,
    this.onGoToArtist,
    this.onEditTags,
    this.onTrimSong,
  });

  /// The player (`PlayerController` in features/player_bar).
  final PlaySongsCallback onPlaySongs;

  /// The Shuffle button: a plain Shuffle of the playlist, or the Shuffle sheet first.
  final ShuffleSongsCallback? onShuffleSongs;
  final QueueSongsCallback? onPlayNext;
  final QueueSongsCallback? onAddToEnd;

  /// Export sheets (features/export: `showExportSheet` with `ExportOnePlaylist`,
  /// `ExportFavourites` or `ExportAllPlaylists`).
  final void Function(BuildContext context, int playlistId)? onExportPlaylist;
  final void Function(BuildContext context, int smartPlaylistId)? onExportSmartPlaylist;
  final OpenFromContext? onExportFavourites;
  final OpenFromContext? onExportAllPlaylists;

  /// "Go to your songs" on an empty playlist: Library › Songs.
  final OpenFromContext? onGoToSongs;

  /// Song ⋮ › Go to album / Go to artist (Library's song list pages).
  final void Function(BuildContext context, int songId)? onGoToAlbum;
  final void Function(BuildContext context, int songId)? onGoToArtist;

  /// Song ⋮ › Edit tags (features/tag_editor), as in the Library and on album and style pages
  /// (review R3-B05).
  final void Function(BuildContext context, List<int> songIds)? onEditTags;

  /// Song ⋮ › Trim song: opens the Trim song page for one song. Null hides the item.
  final void Function(BuildContext context, int songId)? onTrimSong;
}

final playlistsActionsProvider = Provider<PlaylistsActions>((ref) => const PlaylistsActions());
