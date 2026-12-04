import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/providers.dart';
import '../../data/repositories/playlist_repository.dart';
import 'playlist_editor.dart';
import 'playlist_song.dart';
import 'playlists_actions.dart';

@immutable
class PlaylistState {
  const PlaylistState({
    this.isLoading = true,
    this.loadError,
    this.isGone = false,
    this.name = '',
    this.songs = const [],
    this.isEditing = false,
  });

  final bool isLoading;
  final Object? loadError;

  /// The playlist was deleted (here or elsewhere): the page closes.
  final bool isGone;
  final String name;

  /// The songs in the playlist's order (a song may appear twice).
  final List<PlaylistSongItem> songs;

  /// "Edit order" mode: ↑, ↓ and remove on each row (spec §4.7).
  final bool isEditing;

  Duration get duration => totalDuration(songs);

  PlaylistState copyWith({
    bool? isLoading,
    Object? loadError,
    bool? isGone,
    String? name,
    List<PlaylistSongItem>? songs,
    bool? isEditing,
  }) => PlaylistState(
    isLoading: isLoading ?? this.isLoading,
    loadError: loadError ?? this.loadError,
    isGone: isGone ?? this.isGone,
    name: name ?? this.name,
    songs: songs ?? this.songs,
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
      other.isEditing == isEditing;

  @override
  int get hashCode => Object.hash(
    isLoading,
    loadError,
    isGone,
    name,
    Object.hashAll(songs),
    isEditing,
  );
}

/// A user playlist page (spec §4.7): its songs, Play, Edit order (move up or down, remove with
/// Undo), Rename and Delete.
class PlaylistViewModel extends Notifier<PlaylistState> {
  PlaylistViewModel(this.playlistId);

  final int playlistId;

  PlaylistEditor get _editor => ref.read(playlistEditorProvider);

  /// Bumped on every entries change, so a slow song load never overwrites a newer one.
  int _loadGeneration = 0;

  @override
  PlaylistState build() {
    final repository = ref.watch(playlistRepositoryProvider);
    final names = repository.watchPlaylists().listen(
      _onPlaylists,
      onError: _onError,
    );
    final entries = repository
        .watchEntries(playlistId)
        .listen(_onEntries, onError: _onError);
    ref.onDispose(() {
      names.cancel();
      entries.cancel();
    });
    return const PlaylistState();
  }

  void _onPlaylists(List<PlaylistSummary> summaries) {
    final mine = summaries.firstWhereOrNull((s) => s.playlist.id == playlistId);
    state = mine == null
        ? state.copyWith(isGone: true)
        : state.copyWith(name: mine.playlist.name);
  }

  Future<void> _onEntries(List<PlaylistSong> entries) async {
    final generation = ++_loadGeneration;
    try {
      final songs = await loadSongsInOrder(
        ref.read(libraryRepositoryProvider),
        [for (final e in entries) e.songId],
      );
      if (!ref.mounted || generation != _loadGeneration) return;
      state = state.copyWith(isLoading: false, songs: songs);
    } catch (error) {
      if (ref.mounted) _onError(error);
    }
  }

  void _onError(Object error) =>
      state = state.copyWith(isLoading: false, loadError: error);

  List<int> get _songIds => [for (final s in state.songs) s.songId];

  void play({int startIndex = 0, bool shuffle = false}) {
    if (state.songs.isEmpty) return;
    ref
        .read(playlistsActionsProvider)
        .onPlaySongs(_songIds, startIndex: startIndex, shuffle: shuffle);
  }

  void setEditing(bool isEditing) =>
      state = state.copyWith(isEditing: isEditing);

  Future<void> moveUp(int index) =>
      index <= 0 ? Future.value() : _editor.move(playlistId, index, index - 1);

  Future<void> moveDown(int index) => index >= state.songs.length - 1
      ? Future.value()
      : _editor.move(playlistId, index, index + 1);

  Future<RemovedEntry> removeAt(int index) =>
      _editor.removeAt(playlistId, index);

  Future<void> undoRemove(RemovedEntry removed) =>
      _editor.restoreEntry(removed);

  Future<void> rename(String name) => _editor.rename(playlistId, name);

  Future<DeletedPlaylist> delete() => _editor.delete(playlistId, state.name);
}

final playlistViewModelProvider = NotifierProvider.autoDispose
    .family<PlaylistViewModel, PlaylistState, int>(PlaylistViewModel.new);
