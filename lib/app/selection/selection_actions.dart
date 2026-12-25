import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/selection/song_selection.dart';
import '../../data/providers.dart';
import '../../features/playlists/add_to_playlist_sheet.dart';
import '../../features/playlists/playlist_editor.dart';
import '../../features/playlists/remove_from_playlist.dart';
import '../../features/tag_editor/tag_editor_view_model.dart';
import '../rescue/song_rescue_flow.dart';
import '../wiring/app_navigation.dart';
import '../wiring/feature_actions.dart';
import '../wiring/player_wiring.dart';
import '../../core/widgets/double_tap_guard.dart';

/// What selection mode's action bar does (design tonal-select.js `onBar`). Every action works
/// on the ticked songs in list order and leaves selection mode.
class SelectionActions {
  SelectionActions(this._ref);

  final Ref _ref;

  SongSelection get _selection => _ref.read(songSelectionProvider.notifier);

  List<int> get _pickedSongIds => _ref.read(songSelectionProvider).selectedInListOrder;

  /// Opens the Add to playlist sheet over [context]'s navigator; leaves once songs were
  /// added. Closing the sheet (Back, scrim) keeps the selection (review R2-G02).
  Future<void> addToPlaylist(BuildContext context) async {
    final songIds = _pickedSongIds;
    if (songIds.isEmpty) return;
    final songs = await _ref.read(libraryRepositoryProvider).songsByIds(songIds);
    // A file manager may have deleted a ticked song meanwhile.
    final titleById = {
      for (final song in songs)
        if (!song.isMissing) song.id: song.title,
    };
    final foundIds = [
      for (final id in songIds)
        if (titleById.containsKey(id)) id,
    ];
    if (foundIds.isEmpty || !context.mounted) {
      _selection.exit();
      return;
    }
    final isAdded = await showAddSongsToPlaylistSheet(
      context,
      songIds: foundIds,
      songTitles: [for (final id in foundIds) titleById[id]!],
    );
    // Other songs may be ticked by now: saving can take a while.
    if (isAdded && const ListEquality<int>().equals(songIds, _pickedSongIds)) _selection.exit();
  }

  /// Deletes the ticked songs from the phone. The delete flow leaves selection mode itself. A
  /// single song's Undo can sit where its row was, so it gets the list it came from.
  Future<void> delete(BuildContext context) async {
    final state = _ref.read(songSelectionProvider);
    final songIds = state.selectedInListOrder;
    if (songIds.isEmpty) return;
    final listKey = state.listKey;
    final place = songIds.length == 1 && listKey != null
        ? SongListPlace(listKey, state.listSongIds)
        : null;
    await _ref.read(deleteSongsProvider)(context, songIds, place: place);
  }

  /// The playlist whose page selection started on, or null on any other list.
  int? get selectingInPlaylist => playlistIdOfListKey(_ref.read(songSelectionProvider).listKey);

  /// Remove from playlist (on a playlist page): the ticked songs leave the playlist, with Undo
  /// on [context]; the files stay on the phone.
  Future<void> removeFromPlaylist(BuildContext context) async {
    final playlistId = selectingInPlaylist;
    final songIds = _pickedSongIds;
    if (playlistId == null || songIds.isEmpty) return;
    DoubleTapGuard.ignoreSecondTap(context);
    _selection.exit();
    final playlist = await _ref.read(playlistRepositoryProvider).playlistById(playlistId);
    if (playlist == null || !context.mounted) return;
    await removeSongsFromPlaylist(
      context,
      editor: _ref.read(playlistEditorProvider),
      playlistId: playlistId,
      playlistName: playlist.name,
      songIds: songIds,
    );
  }

  /// Play next (`isPlayNext`) or Add to end of queue, with the usual snackbar and Undo.
  Future<void> queue({required bool isPlayNext}) async {
    final songIds = _pickedSongIds;
    if (songIds.isEmpty) return;
    // Leaves first, so the snackbar rises above the nav bar that comes back.
    _selection.exit();
    await queueSongsWithSnackBar(_ref, songIds, isPlayNext: isPlayNext);
  }

  /// Opens the tag editor for the ticked songs, like Edit tags in a song menu.
  void editTags() {
    final songIds = _pickedSongIds;
    if (songIds.isEmpty) return;
    _selection.exit();
    final navigator = _ref.read(rootNavigatorKeyProvider).currentState;
    if (navigator == null) return;
    unawaited(
      openTagEditorOn(navigator, _ref.read(songRescueFlowProvider), TagEditorRequest(songIds)),
    );
  }
}

final selectionActionsProvider = Provider<SelectionActions>(SelectionActions.new);
