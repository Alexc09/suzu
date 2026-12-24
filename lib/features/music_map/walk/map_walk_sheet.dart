import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/own_route.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../data/providers.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import 'map_walk_places.dart';
import 'map_walk_stop_list.dart';
import 'walk_stops.dart';

/// Asks for the stops of a walk over [map], two or more in order. Null when the sheet is closed
/// without "Start the walk".
Future<List<MapKind>?> showMapWalkSheet(BuildContext context, MusicMap map) =>
    showAppBottomSheet<List<MapKind>>(
      context: context,
      builder: (_) => MapWalkSheet(map: map),
    );

/// "Walk between neighbourhoods": the way to a walk without drawing, also for a screen reader
/// (design tonal-map.js `openPick`).
class MapWalkSheet extends ConsumerStatefulWidget {
  const MapWalkSheet({super.key, required this.map});

  final MusicMap map;

  @override
  ConsumerState<MapWalkSheet> createState() => _MapWalkSheetState();
}

class _MapWalkSheetState extends ConsumerState<MapWalkSheet> {
  static const _leastStops = 2;

  List<MapKind> _stops = const [];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mostStops = ref.watch(tuningProvider).musicMap.mostWalkStops;
    final isFull = _stops.length >= mostStops;
    return BottomSheetFrame(
      title: l10n.mapWalkButton,
      subtitle: l10n.mapWalkIntro,
      pinned: MapWalkStopList(
        stops: _stops,
        isFull: isFull,
        onRemove: (index) => setState(() => _stops = withoutStop(_stops, index)),
      ),
      footer: SheetActions(
        children: [
          PillButton(
            label: l10n.mapWalkCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => closeOwnRoute(context),
          ),
          PillButton(
            label: l10n.mapWalkStart,
            onPressed: _stops.length < _leastStops ? null : () => closeOwnRoute(context, _stops),
          ),
        ],
      ),
      child: MapWalkPlaces(
        songCounts: {
          for (final MapEntry(key: kind, value: songIds) in widget.map.songIdsByKind.entries)
            if (songIds.isNotEmpty) kind: songIds.length,
        },
        lastStop: _stops.lastOrNull,
        onAdd: isFull ? null : (kind) => setState(() => _stops = withStop(_stops, kind)),
      ),
    );
  }
}
