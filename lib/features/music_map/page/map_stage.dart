import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import '../town/town_painter.dart';
import '../town/town_life_painter.dart';
import 'map_cards.dart';
import 'map_clock.dart';
import 'map_stage_layout.dart';
import 'town_view.dart';

/// Everything under the title bar while there are songs on the map: grass, town, birds, the note
/// about songs that are missing and the bar. It scrolls only when the town would get too low.
class MapStage extends StatefulWidget {
  const MapStage({
    super.key,
    required this.map,
    required this.onVisit,
    required this.onWalk,
    required this.hasListButton,
  });

  final MusicMap map;
  final ValueChanged<MapKind> onVisit;

  /// Null hides "Walk between neighbourhoods", and so does a map with one neighbourhood.
  final VoidCallback? onWalk;

  /// Whether "Show as a list" is there for a screen reader to be sent to.
  final bool hasListButton;

  @override
  State<MapStage> createState() => _MapStageState();
}

class _MapStageState extends State<MapStage> {
  /// The town is at least this high, or its nine signs end up far from their neighbourhoods; at
  /// the signs' largest text, [_minTownHeightLargestText].
  static const _minTownHeight = 280.0;
  static const _minTownHeightLargestText = 400.0;
  static const _largestSignScale = 1.3;

  /// Narrower than this, a page on its side has no room for a column beside the town.
  static const _minSidewaysWidth = 600.0;

  /// Keeps the note's room when the last song joins, so that the town does not move.
  bool _hasShownNote = false;

  bool get _isNoteShown => widget.map.notYetSongIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _hasShownNote = _isNoteShown;
  }

  @override
  void didUpdateWidget(MapStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _hasShownNote = _hasShownNote || _isNoteShown;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final map = widget.map;
    final colors = MapColors.of(context);
    final songs = l10n.mapSongs(map.onMapCount);
    final hasWalk = map.songIdsByKind.length > 1;
    final signGrowth =
        (MediaQuery.textScalerOf(context).scale(1).clamp(1, _largestSignScale) - 1) /
        (_largestSignScale - 1);
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return MapClock(
      builder: (context, time) {
        final movingTime = AppMotion.isReduced(context) ? null : time;
        return LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: MapStageLayout(
                isSideways:
                    constraints.maxWidth >= _minSidewaysWidth &&
                    MediaQuery.orientationOf(context) == Orientation.landscape,
                minTownHeight: lerpDouble(_minTownHeight, _minTownHeightLargestText, signGrowth)!,
                bottomPadding: bottomPadding,
                grass: RepaintBoundary(child: CustomPaint(painter: GrassPainter(colors))),
                town: TownView(
                  map: map,
                  label: widget.hasListButton
                      ? l10n.mapTownLabelWithList(songs)
                      : l10n.mapTownLabel(songs),
                  time: movingTime,
                  onVisit: widget.onVisit,
                ),
                birds: movingTime == null
                    ? null
                    : IgnorePointer(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: BirdsPainter(colors: colors, time: movingTime),
                          ),
                        ),
                      ),
                note: _hasShownNote
                    ? Visibility(
                        visible: _isNoteShown,
                        maintainSize: true,
                        maintainAnimation: true,
                        maintainState: true,
                        child: MapNote(onMap: map.onMapCount, total: map.mappableCount),
                      )
                    : null,
                bar: MapTownBar(onWalk: hasWalk ? widget.onWalk : null),
              ),
            ),
          ),
        );
      },
    );
  }
}
