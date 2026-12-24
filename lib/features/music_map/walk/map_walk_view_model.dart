import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/music_map/map_walk.dart';
import '../../../shared/song_lists/library_songs.dart';

@immutable
class MapWalkState {
  const MapWalkState({this.walk, this.cleared});

  /// As it was made, also with songs that have left the library since: [shownMapWalkProvider] is
  /// the walk to show.
  final MapWalk? walk;

  /// The walk that was just cleared, while Undo can bring it back.
  final MapWalk? cleared;
}

/// The walk on the open map. It is gone with the page: nothing watches it then.
final mapWalkProvider = NotifierProvider.autoDispose<MapWalkViewModel, MapWalkState>(
  MapWalkViewModel.new,
);

class MapWalkViewModel extends Notifier<MapWalkState> {
  @override
  MapWalkState build() => const MapWalkState();

  /// Shows [walk] in place of the one before. That one can't come back.
  void set(MapWalk walk) => state = MapWalkState(walk: walk);

  /// Takes the walk away, for [undo] to bring back.
  void clear() {
    if (state.walk case final walk?) state = MapWalkState(cleared: walk);
  }

  void undo() {
    if (state.cleared case final cleared?) state = MapWalkState(walk: cleared);
  }

  /// No walk and nothing to undo.
  void forget() => state = const MapWalkState();
}

/// The walk to show, play and save: without songs that have left the library, which come back with
/// their Undo. Null without a walk, and when songs of fewer than two stops are left.
final shownMapWalkProvider = Provider.autoDispose<MapWalk?>((ref) {
  final walk = ref.watch(mapWalkProvider.select((state) => state.walk));
  final songs = ref.watch(librarySongsByIdProvider).value;
  return songs == null ? walk : walk?.keepOnly(songs.containsKey);
});
