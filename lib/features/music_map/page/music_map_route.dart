import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/list_place.dart';
import '../../../core/shuffle/list_source.dart';
import '../../../data/music_map/map_kind.dart';
import '../list/map_list_place.dart';
import '../music_map_host.dart';
import '../music_map_provider.dart';
import '../news/map_news_view_model.dart';
import '../walk/map_walk_sheet.dart';
import '../walk/map_walk_view_model.dart';
import 'music_map_list_page.dart';
import 'music_map_page.dart';

/// What the map's route carries, whichever neighbourhood is open: the user goes from one to another
/// without a new route. `mapVisitRequestProvider` leads an open map to a neighbourhood or a walk.
const musicMapPlace = ListPlace(ListSource.mapKind, 'whole map');

/// The page of the music map. Every way to open it goes through this. [openAt] is the key of the
/// list that is playing: it opens at that neighbourhood, or with that walk. Null: the whole town.
Route<void> musicMapRoute({String? openAt}) => MaterialPageRoute<void>(
  settings: const RouteSettings(arguments: musicMapPlace),
  builder: (_) => _MusicMap(openAt: openAt),
);

class _MusicMap extends ConsumerWidget {
  const _MusicMap({required this.openAt});

  final String? openAt;

  /// Plays the whole neighbourhood in the map's order.
  static void _playKind(WidgetRef ref, MapKind kind) {
    final songIds = [
      for (final (:song, plays: _) in ref.read(mapSongsOfKindProvider(kind))) song.id,
    ];
    // The last song there has just left the library.
    if (songIds.isEmpty) return;
    ref.read(musicMapHostProvider).playKind(kind, songIds);
  }

  static Future<void> _chooseWalk(BuildContext context, WidgetRef ref) async {
    final map = ref.read(musicMapProvider).value;
    if (map == null) return;
    final stops = await showMapWalkSheet(context, map);
    if (stops == null || !context.mounted) return;
    _startWalk(ref, stops);
  }

  static void _startWalk(WidgetRef ref, List<MapKind> stops) {
    final map = ref.read(musicMapProvider).value;
    if (map != null) ref.read(mapWalkProvider.notifier).start(stops, map);
  }

  /// A walk chosen in the list closes it and shows on the map.
  static Future<void> _showList(BuildContext context, WidgetRef ref, {MapListPlace? openAt}) async {
    ref.read(mapNewsProvider.notifier).moveOn();
    final stops = await Navigator.of(
      context,
    ).push(MaterialPageRoute<List<MapKind>>(builder: (_) => MusicMapListPage(openAt: openAt)));
    if (stops != null && context.mounted) _startWalk(ref, stops);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Kept as long as the page is open, also while the town is not there: loading, or an error.
    ref.listen(mapNewsProvider, (_, _) {});
    return MusicMapPage(
      openAt: openAt,
      onPlaySong: ref.read(musicMapHostProvider).playSong,
      onPlayKind: (kind) => _playKind(ref, kind),
      onShowKindList: (kind) => unawaited(_showList(context, ref, openAt: MapListKind(kind))),
      onChooseFromList: () => _chooseWalk(context, ref),
      onShowNotYet: () => unawaited(_showList(context, ref, openAt: const MapListNotYet())),
      onShowList: () => unawaited(_showList(context, ref)),
    );
  }
}
