import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/repositories/playlist_repository.dart';
import 'playlist_editor.dart';
import 'playlist_song.dart';
import 'playlists_actions.dart';
import '../../core/shuffle/list_source.dart';

@immutable
class PlaylistState {
  const PlaylistState({
    this.isLoading = true,
    this.loadError,
    this.isGone = false,
    this.name = '',
    this.songs = const [],
    this.entryPositions = const [],
    this.isEditing = false,
  });

  final bool isLoading;
  final Object? loadError;

  /// The playlist was deleted (here or elsewhere): the page closes.
  final bool isGone;
  final String name;

  /// The songs in the playlist's order (a song may appear twice). Missing songs (file gone or
  /// deleted from the phone) are left out; their entries stay in the playlist.
  final List<PlaylistSongItem> songs;

  /// For each row of [songs], its entry's place in the whole playlist (hidden entries
  /// included), so edits change the right entry.
  final List<int> entryPositions;

  /// "Edit order" mode: ↑, ↓ and remove on each row (spec §4.7).
  final bool isEditing;

  Duration get duration => totalDuration(songs);

  PlaylistState copyWith({
    bool? isLoading,
    Object? loadError,
    bool? isGone,
    String? name,
    List<PlaylistSongItem>? songs,
    List<int>? entryPositions,
    bool? isEditing,
  }) => PlaylistState(
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError ?? this.loadError,
    isGone: isGone ?? this.isGone,
    name: name ?? this.name,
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
      const ListEquality<PlaylistSongItem>().equals(other.songs, songs) &&
      const ListEquality<int>().equals(other.entryPositions, entryPositions) &&
      other.isEditing == isEditing;

  @override
  int get hashCode => Object.hash(
    isLoading,
    loadError,
    isGone,
    name,
    Object.hashAll(songs),
    Object.hashAll(entryPositions),
    isEditing,
  );
}

/// A user playlist page (spec §4.7): its songs, Play, Edit order (move up or down, remove with
/// Undo), Rename and Delete. Rows are the present songs; every edit goes to the row's entry,
/// so hidden (missing) entries keep their places.
class PlaylistViewModel extends Notifier<PlaylistState> {
  PlaylistViewModel(this.playlistId);

  final int playlistId;

  PlaylistEditor get _editor => ref.read(playlistEditorProvider);

  @override
  PlaylistState build() {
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
    state = mine == null ? state.copyWith(isGone: true) : state.copyWith(name: mine.playlist.name);
  }

  void _onEntries(List<PlaylistEntrySong> entries) {
    final songs = <PlaylistSongItem>[];
    final positions = <int>[];
    for (var i = 0; i < entries.length; i++) {
      if (!entries[i].isPresent) continue;
      songs.add(PlaylistSongItem.fromEntry(entries[i]));
      positions.add(i);
    }
    state = state.copyWith(isLoading: false, songs: songs, entryPositions: positions);
  }

  void _onError(Object error) => state = state.copyWith(isLoading: false, loadError: error);

  List<int> get songIds => [for (final s in state.songs) s.songId];

  void play({int startIndex = 0}) {
    if (state.songs.isEmpty) return;
    ref
        .read(playlistsActionsProvider)
        .onPlaySongs(
          songIds,
          startIndex: startIndex,
          listName: state.name,
          source: ListSource.playlist,
        );
  }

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

  Future<void> rename(String name) => _editor.rename(playlistId, name);

  Future<DeletedPlaylist> delete() => _editor.delete(playlistId, state.name);
}

final playlistViewModelProvider = NotifierProvider.autoDispose
    .family<PlaylistViewModel, PlaylistState, int>(PlaylistViewModel.new);
