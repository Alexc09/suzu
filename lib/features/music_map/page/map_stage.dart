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
import 'map_inside.dart';
import 'map_stage_layout.dart';
import 'town_view.dart';

/// Everything under the title bar while there are songs on the map: grass, town, birds, the note
/// about songs that are missing and the bar. A tap on a neighbourhood opens it in the town's place;
/// Back closes it before it leaves the page. The stage scrolls only when the town would get too low.
class MapStage extends StatefulWidget {
  const MapStage({
    super.key,
    required this.map,
    this.onPlaySong,
    this.onPlayKind,
    this.onShowKindList,
    required this.onWalk,
    required this.hasListButton,
  });

  final MusicMap map;

  /// The open neighbourhood's taps, as on `MusicMapPage`.
  final void Function(MapKind kind, int songId)? onPlaySong;
  final ValueChanged<MapKind>? onPlayKind;
  final ValueChanged<MapKind>? onShowKindList;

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

  /// The open neighbourhood, and how many songs it has.
  MapKind? _kind;
  int _songCount = 0;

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
    if (_kind case final kind?) {
      final songCount = widget.map.songIdsOf(kind).length;
      if (songCount > 0) {
        _songCount = songCount;
      } else {
        _kind = null;
      }
    }
  }

  void _open(MapKind kind) => setState(() {
    _kind = kind;
    _songCount = widget.map.songIdsOf(kind).length;
  });

  void _close() => setState(() => _kind = null);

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
    final kind = _kind;
    final isOpen = kind != null;
    final stage = MapClock(
      isRunning: !isOpen,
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
                isOpen: isOpen,
                town: _keepingItsRoom(
                  isVisible: !isOpen,
                  child: TownView(
                    map: map,
                    label: widget.hasListButton
                        ? l10n.mapTownLabelWithList(songs)
                        : l10n.mapTownLabel(songs),
                    time: movingTime,
                    onVisit: _open,
                  ),
                ),
                inside: kind == null
                    ? null
                    : MapInside(
                        key: ValueKey(kind),
                        kind: kind,
                        songCount: _songCount,
                        onSongTap: _forKind(kind, widget.onPlaySong),
                        onMoreTap: _callFor(kind, widget.onShowKindList),
                        onClose: _close,
                      ),
                birds: movingTime == null || isOpen
                    ? null
                    : IgnorePointer(
                        child: RepaintBoundary(
                          child: CustomPaint(
                            painter: BirdsPainter(colors: colors, time: movingTime),
                          ),
                        ),
                      ),
                note: _hasShownNote
                    ? _keepingItsRoom(
                        isVisible: _isNoteShown,
                        child: MapNote(onMap: map.onMapCount, total: map.mappableCount),
                      )
                    : null,
                bar: _keepingItsRoom(
                  isVisible: !isOpen,
                  child: MapTownBar(onWalk: hasWalk ? widget.onWalk : null),
                ),
                insideBar: kind == null
                    ? null
                    : MapInsideBar(
                        kind: kind,
                        songCount: _songCount,
                        onClose: _close,
                        onPlay: _callFor(kind, widget.onPlayKind),
                      ),
              ),
            ),
          ),
        );
      },
    );
    return PopScope(
      canPop: !isOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isOpen) _close();
      },
      child: stage,
    );
  }

  static ValueChanged<int>? _forKind(MapKind kind, void Function(MapKind, int)? onPlaySong) =>
      onPlaySong == null ? null : (songId) => onPlaySong(kind, songId);

  static VoidCallback? _callFor(MapKind kind, ValueChanged<MapKind>? call) =>
      call == null ? null : () => call(kind);

  /// Not visible, [child] can't be touched or read out, but nothing moves into its place.
  static Widget _keepingItsRoom({required bool isVisible, required Widget child}) => Visibility(
    visible: isVisible,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: child,
  );
}
