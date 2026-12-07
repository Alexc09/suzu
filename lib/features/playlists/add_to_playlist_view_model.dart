import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/playlist_repository.dart';
import 'add_to_playlist_writer.dart';
import 'playlist_names.dart';
import 'playlists_view_model.dart';

/// The song ids as a family key: the same ids in the same order are the same sheet.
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
class AddToPlaylistState {
  const AddToPlaylistState({
    required this.songCount,
    this.isLoading = true,
    this.loadError,
    this.playlists = const [],
    this.favouriteCount = 0,
    this.inCounts = const {},
    this.picks = const {},
  });

  /// How many songs the sheet is for.
  final int songCount;
  final bool isLoading;
  final Object? loadError;
  final List<PlaylistRowItem> playlists;
  final int favouriteCount;

  /// How many of the songs each list already holds (missing = none).
  final Map<AddTarget, int> inCounts;

  /// The ticks the user changed, in the order they were changed.
  final Map<AddTarget, bool> picks;

  int inCountOf(AddTarget target) => inCounts[target] ?? 0;

  bool holdsAll(AddTarget target) => inCountOf(target) == songCount;

  bool isTicked(AddTarget target) => picks[target] ?? holdsAll(target);

  /// Several songs are only added, so a list that holds them all can't be changed.
  bool canChange(AddTarget target) => songCount == 1 || !holdsAll(target);

  List<AddTarget> get addTo => _changedTo(true);

  List<AddTarget> get takeOutOf => _changedTo(false);

  /// Leaves out playlists that were deleted meanwhile and ticks that are already so.
  List<AddTarget> _changedTo(bool isTicked) => [
    for (final MapEntry(key: target, value: pick) in picks.entries)
      if (pick == isTicked &&
          pick != holdsAll(target) &&
          (target == null || playlists.any((p) => p.id == target)))
        target,
  ];

  AddToPlaylistState copyWith({
    bool? isLoading,
    Object? loadError,
    List<PlaylistRowItem>? playlists,
    int? favouriteCount,
    Map<AddTarget, int>? inCounts,
    Map<AddTarget, bool>? picks,
  }) => AddToPlaylistState(
    songCount: songCount,
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError ?? this.loadError,
    playlists: playlists ?? this.playlists,
    favouriteCount: favouriteCount ?? this.favouriteCount,
    inCounts: inCounts ?? this.inCounts,
    picks: picks ?? this.picks,
  );

  static const _counts = MapEquality<AddTarget, int>();
  static const _ticks = MapEquality<AddTarget, bool>();

  @override
  bool operator ==(Object other) =>
      other is AddToPlaylistState &&
      other.songCount == songCount &&
      other.isLoading == isLoading &&
      other.loadError == loadError &&
      listEquals(other.playlists, playlists) &&
      other.favouriteCount == favouriteCount &&
      _counts.equals(other.inCounts, inCounts) &&
      _ticks.equals(other.picks, picks);

  @override
  int get hashCode => Object.hash(
    songCount,
    isLoading,
    loadError,
    Object.hashAll(playlists),
    favouriteCount,
    _counts.hash(inCounts),
    _ticks.hash(picks),
  );
}

/// The Add to playlist sheet: Favourites and every playlist, how many of the songs each already
/// holds, and the user's ticks. It saves nothing; [AddToPlaylistWriter] does.
class AddToPlaylistViewModel extends Notifier<AddToPlaylistState> {
  AddToPlaylistViewModel(this.picked);

  final PickedSongs picked;

  final Set<String> _loaded = {};
  static const _parts = {'playlists', 'holding', 'favourites'};

  @override
  AddToPlaylistState build() {
    _loaded.clear();
    final playlists = ref.watch(playlistRepositoryProvider);
    final subscriptions = [
      playlists.watchPlaylists().listen(_onPlaylists, onError: _onError),
      playlists.watchPlaylistsHoldingAny(picked.ids).listen(_onHolding, onError: _onError),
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
    return AddToPlaylistState(songCount: picked.ids.length);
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

  void _onHolding(Map<int, Set<int>> holding) => state = state.copyWith(
    isLoading: _isLoadingAfter('holding'),
    inCounts: {
      null: state.inCountOf(null),
      for (final MapEntry(:key, :value) in holding.entries) key: value.length,
    },
  );

  void _onFavourites(List<int> ids) {
    final favourites = ids.toSet();
    state = state.copyWith(
      isLoading: _isLoadingAfter('favourites'),
      favouriteCount: ids.length,
      inCounts: {...state.inCounts, null: picked.ids.where(favourites.contains).length},
    );
  }

  void _onError(Object error) => state = state.copyWith(isLoading: false, loadError: error);

  /// Ticks or unticks [target]. Back to how the list is now is no change.
  void toggle(AddTarget target) {
    final isTicked = !state.isTicked(target);
    final others = {...state.picks}..remove(target);
    state = state.copyWith(
      picks: isTicked == state.holdsAll(target) ? others : {...others, target: isTicked},
    );
  }

  String suggestName(String baseName, String Function(int number) numberedName) =>
      suggestPlaylistName(baseName, numberedName, [for (final p in state.playlists) p.name]);
}

final addToPlaylistViewModelProvider = NotifierProvider.autoDispose
    .family<AddToPlaylistViewModel, AddToPlaylistState, PickedSongs>(AddToPlaylistViewModel.new);
