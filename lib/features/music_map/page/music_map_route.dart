import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/list_place.dart';
import '../../../core/shuffle/list_source.dart';
import '../../../data/music_map/map_kind.dart';
import '../list/map_list_place.dart';
import '../music_map_host.dart';
import '../music_map_provider.dart';
import 'music_map_list_page.dart';
import 'music_map_page.dart';

/// What the map's route carries, whichever neighbourhood is open: the user goes from one to another
/// without a new route. `mapVisitRequestProvider` leads an open map to a neighbourhood.
const musicMapPlace = ListPlace(ListSource.mapKind, 'whole map');

/// The page of the music map. Every way to open it goes through this. [openAt] is the saved name of
/// the neighbourhood it opens at (the key of the list that is playing); null: the whole town.
Route<void> musicMapRoute({String? openAt}) => MaterialPageRoute<void>(
  settings: const RouteSettings(arguments: musicMapPlace),
  builder: (_) => _MusicMap(openAt: openAt),
);

class _MusicMap extends ConsumerWidget {
  const _MusicMap({required this.openAt});

  final String? openAt;

  /// Plays the whole neighbourhood in the map's order, from [songId] or from its first song.
  static void _play(WidgetRef ref, MapKind kind, {int? songId}) {
    final songIds = [
      for (final (:song, plays: _) in ref.read(mapSongsOfKindProvider(kind))) song.id,
    ];
    final startIndex = songId == null ? 0 : songIds.indexOf(songId);
    // The song, or the last one there, has just left the library.
    if (songIds.isEmpty || startIndex < 0) return;
    ref.read(musicMapHostProvider).playKind(kind, songIds, startIndex: startIndex);
  }

  static void _showList(BuildContext context, {MapListPlace? openAt}) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => MusicMapListPage(openAt: openAt)));

  @override
  Widget build(BuildContext context, WidgetRef ref) => MusicMapPage(
    openAt: openAt,
    onPlaySong: (kind, songId) => _play(ref, kind, songId: songId),
    onPlayKind: (kind) => _play(ref, kind),
    onShowKindList: (kind) => _showList(context, openAt: MapListKind(kind)),
    onShowList: () => _showList(context),
  );
}
