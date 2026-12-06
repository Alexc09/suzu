import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/playlist_repository.dart';
import 'playlist_editor.dart';
import 'playlist_names.dart';

/// One row of the Playlists page: name, "12 songs · 48 min" and a stack of up to two covers.
@immutable
class PlaylistRowItem {
  const PlaylistRowItem({
    required this.id,
    required this.name,
    required this.songCount,
    this.totalDurationMs = 0,
    this.coverSongIds = const [],
  });
  final int id;
  final String name;
  final int songCount;

  /// Every entry's length added up (a song in the playlist twice counts twice).
  final int totalDurationMs;

  /// The first different songs in playlist order, for the cover stack.
  final List<int> coverSongIds;

  Duration get totalDuration => Duration(milliseconds: totalDurationMs);

  @override
  bool operator ==(Object other) =>
      other is PlaylistRowItem &&
      other.id == id &&
      other.name == name &&
      other.songCount == songCount &&
      other.totalDurationMs == totalDurationMs &&
      const ListEquality<int>().equals(other.coverSongIds, coverSongIds);

  @override
  int get hashCode =>
      Object.hash(id, name, songCount, totalDurationMs, Object.hashAll(coverSongIds));
}

@immutable
class PlaylistsState {
  const PlaylistsState({
    this.isLoading = true,
    this.loadError,
    this.playlists = const [],
    this.favouriteCount = 0,
  });

  final bool isLoading;
  final Object? loadError;

  /// The user's playlists, by name.
  final List<PlaylistRowItem> playlists;
  final int favouriteCount;

  /// "Export all playlists" needs at least one playlist with songs.
  bool get canExportAll => playlists.any((p) => p.songCount > 0);

  PlaylistsState copyWith({
    bool? isLoading,
    Object? loadError,
    List<PlaylistRowItem>? playlists,
    int? favouriteCount,
  }) => PlaylistsState(
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError ?? this.loadError,
    playlists: playlists ?? this.playlists,
    favouriteCount: favouriteCount ?? this.favouriteCount,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaylistsState &&
      other.isLoading == isLoading &&
      other.loadError == loadError &&
      const ListEquality<PlaylistRowItem>().equals(other.playlists, playlists) &&
      other.favouriteCount == favouriteCount;

  @override
  int get hashCode => Object.hash(isLoading, loadError, Object.hashAll(playlists), favouriteCount);
}

/// The Playlists page (spec §4.8): the user's playlists and the Favourites count, plus New,
/// Rename and Delete with Undo.
class PlaylistsViewModel extends Notifier<PlaylistsState> {
  PlaylistEditor get _editor => ref.read(playlistEditorProvider);

  bool _hasPlaylists = false;
  bool _hasFavourites = false;

  @override
  PlaylistsState build() {
    final playlists = ref
        .watch(playlistRepositoryProvider)
        .watchPlaylists()
        .listen(_onPlaylists, onError: _onError);
    final favourites = ref
        .watch(favouritesRepositoryProvider)
        .watchFavouriteSongIds()
        .listen(_onFavourites, onError: _onError);
    ref.onDispose(() {
      playlists.cancel();
      favourites.cancel();
    });
    _hasPlaylists = false;
    _hasFavourites = false;
    return const PlaylistsState();
  }

  void _onPlaylists(List<PlaylistSummary> summaries) {
    _hasPlaylists = true;
    state = state.copyWith(
      isLoading: !_hasFavourites,
      playlists: [
        for (final s in summaries)
          PlaylistRowItem(
            id: s.playlist.id,
            name: s.playlist.name,
            songCount: s.songCount,
            totalDurationMs: s.totalDurationMs,
            coverSongIds: s.coverSongIds,
          ),
      ],
    );
  }

  void _onFavourites(List<int> songIds) {
    _hasFavourites = true;
    state = state.copyWith(isLoading: !_hasPlaylists, favouriteCount: songIds.length);
  }

  void _onError(Object error) => state = state.copyWith(isLoading: false, loadError: error);

  /// The name the New playlist sheet starts with ("New playlist", or "New playlist 2" if taken).
  String suggestName(String baseName, String Function(int number) numberedName) =>
      suggestPlaylistName(baseName, numberedName, [for (final p in state.playlists) p.name]);

  Future<int> create(String name) => _editor.create(name);

  Future<void> rename(int playlistId, String name) => _editor.rename(playlistId, name);

  Future<DeletedPlaylist> delete(PlaylistRowItem playlist) =>
      _editor.delete(playlist.id, playlist.name);

  Future<int> undoDelete(DeletedPlaylist deleted) => _editor.restore(deleted);
}

final playlistsViewModelProvider = NotifierProvider.autoDispose<PlaylistsViewModel, PlaylistsState>(
  PlaylistsViewModel.new,
);
