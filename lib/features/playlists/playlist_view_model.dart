import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/queries/library_song.dart';

import '../../data/logic/song_sort.dart';
import '../../data/providers.dart';
import '../../data/repositories/playlist_repository.dart';
import 'playlist_editor.dart';

@immutable
class PlaylistState {
  const PlaylistState({
    this.isLoading = true,
    this.loadError,
    this.isGone = false,
    this.name = '',
    this.savedSort,
    this.songs = const [],
    this.entryPositions = const [],
    this.isEditing = false,
  });

  /// Until both the playlist's row and its songs are read, so the page never shows the songs in
  /// another sort than the saved one.
  final bool isLoading;
  final Object? loadError;

  /// The playlist was deleted (here or elsewhere): the page closes.
  final bool isGone;
  final String name;

  /// Null until the user picks a sort.
  final SongSortChoice? savedSort;

  /// The songs in the playlist's order (a song may appear twice). Missing songs (file gone or
  /// deleted from the phone) are left out; their entries stay in the playlist.
  final List<LibrarySong> songs;

  /// For each row of [songs], its entry's place in the whole playlist (hidden entries
  /// included), so edits change the right entry.
  final List<int> entryPositions;

  /// "Edit order" mode: ↑, ↓ and remove on each row (spec §4.7).
  final bool isEditing;

  PlaylistState copyWith({
    bool? isLoading,
    Object? loadError,
    bool? isGone,
    String? name,
    SongSortChoice? savedSort,
    List<LibrarySong>? songs,
    List<int>? entryPositions,
    bool? isEditing,
  }) => PlaylistState(
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError ?? this.loadError,
    isGone: isGone ?? this.isGone,
    name: name ?? this.name,
    savedSort: savedSort ?? this.savedSort,
    songs: songs ?? this.songs,
    entryPositions: entryPositions ?? this.entryPositions,
    isEditing: isEditing ?? this.isEditing,
  );

  @override
  bool operator ==(Object other) =>
      other is PlaylistState &&
      other.isLoading == isLoading &&
      other.loadError == loadError &&
      other.isGone == isGone &&
      other.name == name &&
      other.savedSort == savedSort &&
      const ListEquality<LibrarySong>().equals(other.songs, songs) &&
      const ListEquality<int>().equals(other.entryPositions, entryPositions) &&
      other.isEditing == isEditing;

  @override
  int get hashCode => Object.hash(
    isLoading,
    loadError,
    isGone,
    name,
    savedSort,
    Object.hashAll(songs),
    Object.hashAll(entryPositions),
    isEditing,
  );
}

/// A user playlist (spec §4.7): its songs in the user's order, and Edit order (move up or down,
/// remove with Undo). Rows are the present songs; every edit goes to the row's entry, so hidden
/// (missing) entries keep their places. What the page shows of them: `shownSongsProvider`.
class PlaylistViewModel extends Notifier<PlaylistState> {
  PlaylistViewModel(this.playlistId);

  final int playlistId;

  bool _hasRow = false;
  bool _hasEntries = false;

  PlaylistEditor get _editor => ref.read(playlistEditorProvider);

  @override
  PlaylistState build() {
    _hasRow = false;
    _hasEntries = false;
    final repository = ref.watch(playlistRepositoryProvider);
    final names = repository.watchPlaylists().listen(_onPlaylists, onError: _onError);
    final entries = repository.watchEntrySongs(playlistId).listen(_onEntries, onError: _onError);
    ref.onDispose(() {
      names.cancel();
      entries.cancel();
    });
    return const PlaylistState();
  }

  void _onPlaylists(List<PlaylistSummary> summaries) {
    final mine = summaries.firstWhereOrNull((s) => s.playlist.id == playlistId);
    _hasRow = true;
    state = mine == null
        ? state.copyWith(isLoading: !_hasEntries, isGone: true)
        : state.copyWith(
            isLoading: !_hasEntries,
            name: mine.playlist.name,
            savedSort: mine.playlist.sort,
          );
  }

  void _onEntries(List<PlaylistEntrySong> entries) {
    final songs = <LibrarySong>[];
    final positions = <int>[];
    for (var i = 0; i < entries.length; i++) {
      final song = entries[i].song;
      if (song == null) continue;
      songs.add(song);
      positions.add(i);
    }
    _hasEntries = true;
    state = state.copyWith(isLoading: !_hasRow, songs: songs, entryPositions: positions);
  }

  void _onError(Object error) => state = state.copyWith(isLoading: false, loadError: error);

  void setEditing(bool isEditing) => state = state.copyWith(isEditing: isEditing);

  /// Swaps row [index] with the row above. With hidden songs between them, the two entries
  /// trade places and the hidden ones stay where they are.
  Future<void> moveUp(int index) => index <= 0 ? Future.value() : _swapRows(index, index - 1);

  /// Swaps row [index] with the row below (see [moveUp]).
  Future<void> moveDown(int index) =>
      index >= state.songs.length - 1 ? Future.value() : _swapRows(index, index + 1);

  Future<void> _swapRows(int first, int second) {
    final positions = state.entryPositions;
    return _editor.swap(playlistId, positions[first], positions[second]);
  }

  /// Removes the entry of row [index]; Undo puts it back in the same place.
  Future<RemovedEntry> removeAt(int index) =>
      _editor.removeAt(playlistId, state.entryPositions[index]);

  Future<void> undoRemove(RemovedEntry removed) => _editor.restoreEntry(removed);
}

final playlistViewModelProvider = NotifierProvider.autoDispose
    .family<PlaylistViewModel, PlaylistState, int>(PlaylistViewModel.new);
