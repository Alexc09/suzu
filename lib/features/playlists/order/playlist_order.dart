import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/logic/entry_order.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/playlist_repository.dart';
import '../playlist_view_model.dart';

/// Moving songs on a playlist's page.
@immutable
class PlaylistOrder {
  const PlaylistOrder({this.isOn = false, this.entryIds});

  /// The page is in the mode where songs can be dragged.
  final bool isOn;

  /// The order the page shows in place of the saved one; null when they are the same. After the
  /// mode it stays until the database reports the new order, so no row jumps back in between.
  final List<int>? entryIds;
}

/// Songs move only on the page until [finish] saves them all at once.
class PlaylistOrderNotifier extends Notifier<PlaylistOrder> {
  PlaylistOrderNotifier(this.playlistId);

  final int playlistId;
  late PlaylistRepository _repository;

  @override
  PlaylistOrder build() {
    _repository = ref.watch(playlistRepositoryProvider);
    ref.listen(
      playlistViewModelProvider(playlistId).select((state) => state.entryIds),
      (_, saved) => _dropWhenSaved(saved),
    );
    return const PlaylistOrder();
  }

  /// The entries in the order the page shows.
  List<int> get _shown => withOrder(
    ref.read(playlistViewModelProvider(playlistId)).entryIds,
    state.entryIds ?? const [],
  );

  void _dropWhenSaved(List<int> saved) {
    final order = state.entryIds;
    if (state.isOn || order == null) return;
    if (const ListEquality<int>().equals(withOrder(saved, order), saved)) {
      state = const PlaylistOrder();
    }
  }

  void start() => state = PlaylistOrder(isOn: true, entryIds: state.entryIds);

  /// Moves the song of [entryId] to [place] among the songs on the page. Returns false when it is
  /// not there any more or stays where it is.
  bool move(int entryId, int place) {
    final order = _shown;
    final from = order.indexOf(entryId);
    if (!state.isOn || from < 0) return false;
    final to = place.clamp(0, order.length - 1);
    if (to == from) return false;
    order.insert(to, order.removeAt(from));
    state = PlaylistOrder(isOn: true, entryIds: order);
    return true;
  }

  /// Ends the mode and saves. Returns what undoes it, or null when the order is as it was.
  Future<VoidCallback?> finish() async {
    if (!state.isOn) return null;
    final order = state.entryIds;
    state = PlaylistOrder(entryIds: order);
    if (order == null) return null;
    final before = await _save(order);
    return before == null ? null : () => unawaited(_undo(before));
  }

  /// Also while songs are moved again: what was not saved yet is dropped. Works after the page has
  /// closed too.
  Future<void> _undo(List<int> before) async {
    if (ref.mounted) state = PlaylistOrder(entryIds: before);
    await _save(before);
  }

  /// The order from before, or null when it was the same.
  Future<List<int>?> _save(List<int> order) async {
    List<int>? before;
    try {
      return before = await _repository.reorder(playlistId, order);
    } finally {
      // Nothing new will come from the database: the page shows what is saved.
      if (before == null && ref.mounted && identical(state.entryIds, order) && !state.isOn) {
        state = const PlaylistOrder();
      }
    }
  }
}

final playlistOrderProvider = NotifierProvider.autoDispose
    .family<PlaylistOrderNotifier, PlaylistOrder, int>(PlaylistOrderNotifier.new);
