import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/map_saved_keys.dart';
import '../../../data/music_map/map_walk.dart';
import '../../../data/music_map/music_map.dart';
import '../../../data/providers.dart';
import '../../../shared/song_lists/library_songs.dart';
import '../../../shared/song_lists/playlist_length.dart';
import '../music_map_host.dart';
import '../music_map_provider.dart';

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

  /// Shows the walk over [stops] of [map]. False, and nothing happens, when fewer than two have
  /// songs.
  bool start(List<MapKind> stops, MusicMap map) {
    final walk = buildMapWalk(stops, map.songIdsByKind, ref.read(tuningProvider).musicMap);
    if (walk == null) return false;
    set(walk);
    return true;
  }

  /// Shows the walk that is playing, saved as [listKey], on [map]. When it can't be shown any more,
  /// no walk is left: another one would look like it.
  void showPlaying(String listKey, MusicMap map) {
    final songIds = ref.read(musicMapHostProvider).songIdsOfPlayingWalk(listKey);
    final walk = songIds == null ? null : savedWalk(listKey, songIds, map);
    walk == null ? forget() : set(walk);
  }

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

/// The walk to show, play and save: without songs that have left the library and stops whose
/// neighbourhood has gone from the map. Both come back with their Undo. Null without a walk, and when
/// fewer than two stops are left.
final shownMapWalkProvider = Provider.autoDispose<MapWalk?>((ref) {
  final walk = ref.watch(mapWalkProvider.select((state) => state.walk));
  if (walk == null) return null;
  final songs = ref.watch(librarySongsByIdProvider).value;
  final present = songs == null ? walk : walk.keepOnly(songs.containsKey);
  final map = ref.watch(musicMapProvider).value;
  return present == null || map == null ? present : walkOnMap(present, map);
});

/// How long the songs of the shown walk are together.
final mapWalkDurationProvider = Provider.autoDispose<Duration>((ref) {
  final walk = ref.watch(shownMapWalkProvider);
  if (walk == null) return Duration.zero;
  final songs = ref.watch(librarySongsByIdProvider).value ?? const {};
  return totalDuration([for (final id in walk.songIds) ?songs[id]]);
});
