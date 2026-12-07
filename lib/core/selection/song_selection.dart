import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Selection mode (design tonal-select.js): a long-press on a song row starts it in that row's
/// list; taps then tick songs. Shared, so the shell's bars and every list's rows read one state.
@immutable
class SongSelectionState {
  const SongSelectionState({
    this.listKey,
    this.listSongIds = const [],
    this.selectedIds = const [],
  });

  /// The list selection started in (see `SelectableSongList.listKey`); null when not selecting.
  final Object? listKey;

  /// Every song of that list, in list order, for Select all.
  final List<int> listSongIds;

  /// The ticked songs, in the order they were ticked.
  final List<int> selectedIds;

  bool get isActive => listKey != null;

  bool isSelected(int songId) => selectedIds.contains(songId);

  bool get isAllSelected => listSongIds.isNotEmpty && listSongIds.every(selectedIds.contains);

  /// The ticked songs in list order (then any that left the list), for the actions.
  List<int> get selectedInListOrder {
    final picked = selectedIds.toSet();
    final inList = [
      for (final id in listSongIds)
        if (picked.remove(id)) id,
    ];
    return [...inList, ...selectedIds.where(picked.contains)];
  }

  @override
  bool operator ==(Object other) =>
      other is SongSelectionState &&
      other.listKey == listKey &&
      listEquals(other.listSongIds, listSongIds) &&
      listEquals(other.selectedIds, selectedIds);

  @override
  int get hashCode =>
      Object.hash(listKey, Object.hashAll(listSongIds), Object.hashAll(selectedIds));
}

class SongSelection extends Notifier<SongSelectionState> {
  @override
  SongSelectionState build() => const SongSelectionState();

  /// ⋮ › Select songs: selection mode with nothing ticked yet.
  void start(Object listKey, List<int> listSongIds) =>
      state = SongSelectionState(listKey: listKey, listSongIds: listSongIds);

  /// A long-press on [songId] in the list [listKey]: starts selection there with that song
  /// ticked, or toggles it when this list is already selecting. Another list starts afresh.
  void longPress(Object listKey, List<int> listSongIds, int songId) {
    if (state.isActive && state.listKey == listKey) {
      toggle(songId);
      return;
    }
    state = SongSelectionState(listKey: listKey, listSongIds: listSongIds, selectedIds: [songId]);
  }

  /// Ticks or unticks [songId]; unticking the last song leaves selection mode.
  void toggle(int songId) {
    if (!state.isActive) return;
    final ids = state.isSelected(songId)
        ? [
            for (final id in state.selectedIds)
              if (id != songId) id,
          ]
        : [...state.selectedIds, songId];
    state = ids.isEmpty
        ? const SongSelectionState()
        : SongSelectionState(
            listKey: state.listKey,
            listSongIds: state.listSongIds,
            selectedIds: ids,
          );
  }

  /// Keeps Select all in step when the list changes while selecting (a song deleted, a sort).
  void updateList(Object listKey, List<int> listSongIds) {
    if (!state.isActive || state.listKey != listKey) return;
    if (listEquals(state.listSongIds, listSongIds)) return;
    state = SongSelectionState(
      listKey: listKey,
      listSongIds: listSongIds,
      selectedIds: state.selectedIds,
    );
  }

  void selectAll() {
    if (!state.isActive) return;
    final ids = [...state.selectedIds];
    for (final id in state.listSongIds) {
      if (!ids.contains(id)) ids.add(id);
    }
    state = SongSelectionState(
      listKey: state.listKey,
      listSongIds: state.listSongIds,
      selectedIds: ids,
    );
  }

  /// Leaves selection mode (✕, Back, Deselect all, or after an action).
  void exit() => state = const SongSelectionState();
}

final songSelectionProvider = NotifierProvider<SongSelection, SongSelectionState>(
  SongSelection.new,
);
