import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/settings/now_playing_add_target_store.dart';

/// What Now playing needs from other features for its ⋮ menu and its Add button, filled in by
/// the app. Null parts are not wired yet: their menu item or pop-up button is left out.
@immutable
class NowPlayingMenuSeams {
  const NowPlayingMenuSeams({this.openTagEditor, this.openTrimSong, this.openAddToPlaylist});

  /// ⋮ › Edit tags: opens the tag editor for one song.
  final void Function(BuildContext context, int songId)? openTagEditor;

  /// ⋮ › Trim song: opens Trim song for one song over the player.
  final void Function(BuildContext context, int songId)? openTrimSong;

  /// Add's pop-up › Change: opens "Add to playlist" for one song.
  final Future<void> Function(BuildContext context, int songId)? openAddToPlaylist;
}

final nowPlayingMenuSeamsProvider = Provider<NowPlayingMenuSeams>(
  (ref) => const NowPlayingMenuSeams(),
);

/// What the Add button did: the playlist's name (null for Favourites) and whether the song was
/// already there.
typedef NowPlayingAddResult = ({String? playlistName, bool wasAlreadyThere});

/// Add (design `addToLast`): one tap adds the song to the last-used playlist, Favourites when
/// none is saved or the saved one was deleted.
Future<NowPlayingAddResult> addToLastUsedPlaylist(Ref ref, int songId) async {
  final playlistId = await ref.read(nowPlayingAddTargetStoreProvider).read();
  final playlists = ref.read(playlistRepositoryProvider);
  final playlist = playlistId == null ? null : await playlists.playlistById(playlistId);
  if (playlist != null) {
    final entries = await playlists.entries(playlist.id);
    final isThere = entries.any((entry) => entry.songId == songId);
    if (!isThere) await playlists.addSongs(playlist.id, [songId]);
    return (playlistName: playlist.name, wasAlreadyThere: isThere);
  }
  final favourites = ref.read(favouritesRepositoryProvider);
  final isThere = await favourites.isFavourite(songId);
  if (!isThere) await favourites.addFavourite(songId);
  return (playlistName: null, wasAlreadyThere: isThere);
}

final nowPlayingAddProvider = Provider<Future<NowPlayingAddResult> Function(int)>(
  (ref) =>
      (songId) => addToLastUsedPlaylist(ref, songId),
);
