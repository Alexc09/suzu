import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/glass_top_buttons.dart';
import '../../../core/widgets/own_route.dart';
import '../../../data/music_map/music_map.dart';
import '../list/map_list_place.dart';
import '../list/map_list_view.dart';
import '../music_map_host.dart';
import '../walk/map_walk_sheet.dart';
import 'map_page_frame.dart';

/// The music map as a list, over the map: Back and the button at the top lead to the map as it was.
/// The route's result is a `List<MapKind>`, the stops of a walk chosen here, for the map to show.
class MusicMapListPage extends ConsumerWidget {
  const MusicMapListPage({super.key, this.openAt});

  /// The section the list starts at; null: its top.
  final MapListPlace? openAt;

  static Future<void> _chooseWalk(BuildContext context, MusicMap map) async {
    final stops = await showMapWalkSheet(context, map);
    if (stops != null && context.mounted) closeOwnRoute(context, stops);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.read(musicMapHostProvider);
    return MapPageFrame(
      // The Undo strip of the last song on the map is in the list.
      showsMapWithoutSongs: true,
      buttons: (_) => [
        TopButton(
          icon: AppIcons.bubbleChart,
          tooltip: AppLocalizations.of(context).mapShowAsMap,
          onPressed: (_) => Navigator.of(context).pop(),
        ),
      ],
      body: (map) => MapListView(
        map: map,
        openAt: openAt,
        onWalk: map.hasPlacesToWalk ? () => unawaited(_chooseWalk(context, map)) : null,
        onPlayKind: host.playKind,
        onPlaySong: (place, songIds, index) => switch (place) {
          MapListKind(:final kind) => host.playKind(kind, songIds, startIndex: index),
          MapListNotYet() => host.playNotOnMap(songIds, startIndex: index, hasFailed: false),
          MapListFailed() => host.playNotOnMap(songIds, startIndex: index, hasFailed: true),
        },
        onSongMenu: (rowContext, song) => host.showSongMenu(rowContext, ref, song),
      ),
    );
  }
}
