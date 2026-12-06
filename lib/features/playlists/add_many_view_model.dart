import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/playlist_repository.dart';
import 'add_many_writer.dart';
import 'playlist_names.dart';
import 'playlists_view_model.dart';

/// The picked song ids as a family key: the same ids in the same order are the same sheet.
@immutable
class PickedSongs {
  const PickedSongs(this.ids);
  final List<int> ids;

  @override
  bool operator ==(Object other) => other is PickedSongs && listEquals(other.ids, ids);

  @override
  int get hashCode => Object.hashAll(ids);
}

@immutable
class AddManyState {
  const AddManyState({
    this.isLoading = true,
    this.loadError,
    this.playlists = const [],
    this.inCounts = const {},
    this.favouriteCount = 0,
    this.favouritesInCount = 0,
  });

  final bool isLoading;
  final Object? loadError;
  final List<PlaylistRowItem> playlists;

  /// Playlist id → how many of the picked songs it already holds (missing = none).
  final Map<int, int> inCounts;
  final int favouriteCount;

  /// How many of the picked songs are already favourites.
  final int favouritesInCount;

  int inCountOf(int playlistId) => inCounts[playlistId] ?? 0;

  AddManyState copyWith({
    bool? isLoading,
    Object? loadError,
    List<PlaylistRowItem>? playlists,
    Map<int, int>? inCounts,
    int? favouriteCount,
    int? favouritesInCount,
  }) => AddManyState(
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError ?? this.loadError,
    playlists: playlists ?? this.playlists,
    inCounts: inCounts ?? this.inCounts,
    favouriteCount: favouriteCount ?? this.favouriteCount,
    favouritesInCount: favouritesInCount ?? this.favouritesInCount,
  );

  @override
  bool operator ==(Object other) =>
      other is AddManyState &&
      other.isLoading == isLoading &&
      other.loadError == loadError &&
      const ListEquality<PlaylistRowItem>().equals(other.playlists, playlists) &&
      const MapEquality<int, int>().equals(other.inCounts, inCounts) &&
      other.favouriteCount == favouriteCount &&
      other.favouritesInCount == favouritesInCount;

  @override
  int get hashCode => Object.hash(
    isLoading,
    loadError,
    Object.hashAll(playlists),
    const MapEquality<int, int>().hash(inCounts),
    favouriteCount,
    favouritesInCount,
  );
}

/// Add to playlist for several picked songs: Favourites and every playlist with how many of
/// the songs each already holds; a tap adds only the missing ones, in order.
class AddManyViewModel extends Notifier<AddManyState> {
  AddManyViewModel(this.picked);

  final PickedSongs picked;

  List<int> get _ids => picked.ids;

  /// Which picked songs each playlist holds, and which are favourites (for the taps).
  Map<int, Set<int>> _holding = const {};
  Set<int> _favourites = const {};

  final Set<String> _loaded = {};
  static const _parts = {'playlists', 'holding', 'favourites'};

  @override
  AddManyState build() {
    _loaded.clear();
    final playlists = ref.watch(playlistRepositoryProvider);
    final subscriptions = [
      playlists.watchPlaylists().listen(_onPlaylists, onError: _onError),
      playlists.watchPlaylistsHoldingAny(_ids).listen(_onHolding, onError: _onError),
      ref
          .watch(favouritesRepositoryProvider)
          .watchFavouriteSongIds()
          .listen(_onFavourites, onError: _onError),
    ];
    ref.onDispose(() {
      for (final s in subscriptions) {
        s.cancel();
      }
    });
    return const AddManyState();
  }

  bool _isLoadingAfter(String part) {
    _loaded.add(part);
    return !_loaded.containsAll(_parts);
  }

  void _onPlaylists(List<PlaylistSummary> summaries) => state = state.copyWith(
    isLoading: _isLoadingAfter('playlists'),
    playlists: [
      for (final s in summaries)
        PlaylistRowItem(id: s.playlist.id, name: s.playlist.name, songCount: s.songCount),
    ],
  );

  void _onHolding(Map<int, Set<int>> holding) {
    _holding = holding;
    state = state.copyWith(
      isLoading: _isLoadingAfter('holding'),
      inCounts: {for (final e in holding.entries) e.key: e.value.length},
    );
  }

  void _onFavourites(List<int> ids) {
    _favourites = ids.toSet();
    state = state.copyWith(
      isLoading: _isLoadingAfter('favourites'),
      favouriteCount: ids.length,
      favouritesInCount: _ids.where(_favourites.contains).length,
    );
  }

  void _onError(Object error) => state = state.copyWith(isLoading: false, loadError: error);

  String suggestName(String baseName, String Function(int number) numberedName) =>
      suggestPlaylistName(baseName, numberedName, [for (final p in state.playlists) p.name]);

  /// Adds the picked songs the playlist does not hold yet, in order.
  Future<AddedManyToPlaylist> addToPlaylist(PlaylistRowItem playlist) {
    final holding = _holding[playlist.id] ?? const <int>{};
    return ref
        .read(addManyWriterProvider)
        .addToPlaylist(
          playlistId: playlist.id,
          name: playlist.name,
          missing: [
            for (final id in _ids)
              if (!holding.contains(id)) id,
          ],
          total: _ids.length,
        );
  }

  /// Makes the picked songs favourites, leaving out the ones already there.
  Future<AddedManyToFavourites> addToFavourites(String favouritesName) => ref
      .read(addManyWriterProvider)
      .addFavourites(
        name: favouritesName,
        missing: [
          for (final id in _ids)
            if (!_favourites.contains(id)) id,
        ],
        total: _ids.length,
      );
}

final addManyViewModelProvider = NotifierProvider.autoDispose
    .family<AddManyViewModel, AddManyState, PickedSongs>(AddManyViewModel.new);
