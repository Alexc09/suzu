import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import 'playlist_song.dart';
import 'playlists_actions.dart';
import '../../core/shuffle/list_source.dart';

@immutable
class FavouritesState {
  const FavouritesState({
    this.isLoading = true,
    this.loadError,
    this.songs = const [],
  });

  final bool isLoading;
  final Object? loadError;

  /// Newest heart first.
  final List<PlaylistSongItem> songs;

  @override
  bool operator ==(Object other) =>
      other is FavouritesState &&
      other.isLoading == isLoading &&
      other.loadError == loadError &&
      const ListEquality<PlaylistSongItem>().equals(other.songs, songs);

  @override
  int get hashCode => Object.hash(isLoading, loadError, Object.hashAll(songs));
}

/// The Favourites song list (spec §4.6, opened from Playlists › Favourites).
class FavouritesViewModel extends Notifier<FavouritesState> {
  int _loadGeneration = 0;

  @override
  FavouritesState build() {
    final subscription = ref
        .watch(favouritesRepositoryProvider)
        .watchFavouriteSongIds()
        .listen(_onIds, onError: _onError);
    ref.onDispose(subscription.cancel);
    return const FavouritesState();
  }

  Future<void> _onIds(List<int> songIds) async {
    final generation = ++_loadGeneration;
    try {
      final songs = await loadSongsInOrder(
        ref.read(libraryRepositoryProvider),
        songIds,
      );
      if (!ref.mounted || generation != _loadGeneration) return;
      state = FavouritesState(isLoading: false, songs: songs);
    } catch (error) {
      if (ref.mounted) _onError(error);
    }
  }

  void _onError(Object error) => state = FavouritesState(
    isLoading: false,
    loadError: error,
    songs: state.songs,
  );

  /// [listName] is the page's title ("Favourites"), for "Playing from".
  void play({int startIndex = 0, String? listName}) {
    if (state.songs.isEmpty) return;
    ref.read(playlistsActionsProvider).onPlaySongs(
      [for (final s in state.songs) s.songId],
      startIndex: startIndex,
      listName: listName,
      source: ListSource.favourites,
    );
  }

  List<int> get songIds => [for (final s in state.songs) s.songId];
}

final favouritesViewModelProvider =
    NotifierProvider.autoDispose<FavouritesViewModel, FavouritesState>(
      FavouritesViewModel.new,
    );
