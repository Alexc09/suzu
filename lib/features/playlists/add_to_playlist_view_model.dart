import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../data/settings/now_playing_add_target_store.dart';
import 'playlist_editor.dart';
import 'playlist_names.dart';
import 'playlists_view_model.dart';

@immutable
class AddToPlaylistState {
  const AddToPlaylistState({
    this.isLoading = true,
    this.loadError,
    this.playlists = const [],
    this.holdingIds = const {},
    this.isFavourite = false,
    this.favouriteCount = 0,
    this.lastUsedPlaylistId,
  });

  final bool isLoading;
  final Object? loadError;
  final List<PlaylistRowItem> playlists;

  /// Playlists that already hold the song ("Already in").
  final Set<int> holdingIds;
  final bool isFavourite;
  final int favouriteCount;

  /// The playlist the Now playing Add button uses; null means Favourites.
  final int? lastUsedPlaylistId;

  AddToPlaylistState copyWith({
    bool? isLoading,
    Object? loadError,
    List<PlaylistRowItem>? playlists,
    Set<int>? holdingIds,
    bool? isFavourite,
    int? favouriteCount,
    int? lastUsedPlaylistId,
  }) => AddToPlaylistState(
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError ?? this.loadError,
    playlists: playlists ?? this.playlists,
    holdingIds: holdingIds ?? this.holdingIds,
    isFavourite: isFavourite ?? this.isFavourite,
    favouriteCount: favouriteCount ?? this.favouriteCount,
    lastUsedPlaylistId: lastUsedPlaylistId ?? this.lastUsedPlaylistId,
  );

  @override
  bool operator ==(Object other) =>
      other is AddToPlaylistState &&
      other.isLoading == isLoading &&
      other.loadError == loadError &&
      const ListEquality<PlaylistRowItem>().equals(
        other.playlists,
        playlists,
      ) &&
      const SetEquality<int>().equals(other.holdingIds, holdingIds) &&
      other.isFavourite == isFavourite &&
      other.favouriteCount == favouriteCount &&
      other.lastUsedPlaylistId == lastUsedPlaylistId;

  @override
  int get hashCode => Object.hash(
    isLoading,
    loadError,
    Object.hashAll(playlists),
    Object.hashAllUnordered(holdingIds),
    isFavourite,
    favouriteCount,
    lastUsedPlaylistId,
  );
}

/// What a tap in Add to playlist did, for the snackbar and its Undo.
sealed class PlaylistToggle {
  const PlaylistToggle(this.playlistName);
  final String playlistName;
}

class AddedToPlaylist extends PlaylistToggle {
  const AddedToPlaylist(super.playlistName, this.playlistId);
  final int playlistId;
}

class RemovedFromPlaylist extends PlaylistToggle {
  const RemovedFromPlaylist(super.playlistName, this.removed);
  final RemovedEntry removed;
}

class AddedToFavourites extends PlaylistToggle {
  const AddedToFavourites(super.playlistName);
}

class RemovedFromFavourites extends PlaylistToggle {
  const RemovedFromFavourites(super.playlistName);
}

/// The Add to playlist sheet for one song (spec §4.29): Favourites and every playlist, each
/// with "Already in"; a tap adds the song or takes it out again, with Undo.
class AddToPlaylistViewModel extends Notifier<AddToPlaylistState> {
  AddToPlaylistViewModel(this.songId);

  final int songId;

  PlaylistEditor get _editor => ref.read(playlistEditorProvider);

  final Set<String> _loaded = {};
  static const _parts = {'playlists', 'holding', 'favourites', 'lastUsed'};

  @override
  AddToPlaylistState build() {
    _loaded.clear();
    final subscriptions = [
      ref
          .watch(playlistRepositoryProvider)
          .watchPlaylists()
          .listen(_onPlaylists, onError: _onError),
      ref
          .watch(playlistRepositoryProvider)
          .watchPlaylistIdsHolding(songId)
          .listen(_onHolding, onError: _onError),
      ref
          .watch(favouritesRepositoryProvider)
          .watchFavouriteSongIds()
          .listen(_onFavourites, onError: _onError),
    ];
    unawaited(_loadLastUsed());
    ref.onDispose(() {
      for (final s in subscriptions) {
        s.cancel();
      }
    });
    return const AddToPlaylistState();
  }

  Future<void> _loadLastUsed() async {
    int? id;
    try {
      id = await ref.read(nowPlayingAddTargetStoreProvider).read();
    } on Object {
      // No saved pick counts as Favourites.
    }
    if (!ref.mounted) return;
    state = state.copyWith(
      isLoading: _isLoadingAfter('lastUsed'),
      lastUsedPlaylistId: id,
    );
  }

  bool _isLoadingAfter(String part) {
    _loaded.add(part);
    return !_loaded.containsAll(_parts);
  }

  void _onPlaylists(List<PlaylistSummary> summaries) => state = state.copyWith(
    isLoading: _isLoadingAfter('playlists'),
    playlists: [
      for (final s in summaries)
        PlaylistRowItem(
          id: s.playlist.id,
          name: s.playlist.name,
          songCount: s.songCount,
        ),
    ],
  );

  void _onHolding(Set<int> ids) => state = state.copyWith(
    isLoading: _isLoadingAfter('holding'),
    holdingIds: ids,
  );

  void _onFavourites(List<int> ids) => state = state.copyWith(
    isLoading: _isLoadingAfter('favourites'),
    isFavourite: ids.contains(songId),
    favouriteCount: ids.length,
  );

  void _onError(Object error) =>
      state = state.copyWith(isLoading: false, loadError: error);

  String suggestName(
    String baseName,
    String Function(int number) numberedName,
  ) => suggestPlaylistName(baseName, numberedName, [
    for (final p in state.playlists) p.name,
  ]);

  /// Adds the song, or takes it out when the playlist already holds it.
  Future<PlaylistToggle> togglePlaylist(PlaylistRowItem playlist) async {
    // Read now: the sheet closes on the tap, and its view model with it.
    final target = ref.read(nowPlayingAddTargetStoreProvider);
    if (state.holdingIds.contains(playlist.id)) {
      final removed = await _editor.removeSong(playlist.id, songId);
      if (removed != null) return RemovedFromPlaylist(playlist.name, removed);
    }
    await _editor.addSong(playlist.id, songId);
    await target.save(playlist.id);
    return AddedToPlaylist(playlist.name, playlist.id);
  }

  Future<PlaylistToggle> toggleFavourite(String favouritesName) async {
    final favourites = ref.read(favouritesRepositoryProvider);
    final target = ref.read(nowPlayingAddTargetStoreProvider);
    if (await favourites.isFavourite(songId)) {
      await favourites.removeFavourite(songId);
      return RemovedFromFavourites(favouritesName);
    }
    await favourites.addFavourite(songId);
    await target.save(null);
    return AddedToFavourites(favouritesName);
  }
}

/// Undo of a toggle. Kept outside the view model because the sheet (and its view model) has
/// closed by the time the snackbar's Undo is tapped.
Future<void> undoPlaylistToggle(
  PlaylistToggle toggle, {
  required int songId,
  required PlaylistEditor editor,
  required Future<void> Function() addFavourite,
  required Future<void> Function() removeFavourite,
}) => switch (toggle) {
  AddedToPlaylist(:final playlistId) => editor.removeSong(playlistId, songId),
  RemovedFromPlaylist(:final removed) => editor.restoreEntry(removed),
  AddedToFavourites() => removeFavourite(),
  RemovedFromFavourites() => addFavourite(),
};

final addToPlaylistViewModelProvider = NotifierProvider.autoDispose
    .family<AddToPlaylistViewModel, AddToPlaylistState, int>(
      AddToPlaylistViewModel.new,
    );
