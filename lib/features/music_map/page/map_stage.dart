import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import '../town/town_painter.dart';
import '../town/town_life_painter.dart';
import 'map_cards.dart';
import 'map_clock.dart';
import 'map_glide.dart';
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

class _MapStageState extends State<MapStage> with SingleTickerProviderStateMixin {
  /// The town is at least this high, or its nine signs end up far from their neighbourhoods; at
  /// the signs' largest text, [_minTownHeightLargestText].
  static const _minTownHeight = 280.0;
  static const _minTownHeightLargestText = 400.0;
  static const _largestSignScale = 1.3;

  /// Narrower than this, a page on its side has no room for a column beside the town.
  static const _minSidewaysWidth = 600.0;

  /// Keeps the note's room when the last song joins, so that the town does not move.
  bool _hasShownNote = false;

  late final MapGlide _glide = MapGlide(this)..onArrived(_onArrived);
  final ScrollController _scroll = ScrollController();

  /// Where a screen reader goes: the open neighbourhood's sign, and its button in the town.
  final GlobalKey _sign = GlobalKey();
  final GlobalKey _townButton = GlobalKey();

  /// How far the town was scrolled when a neighbourhood opened.
  double _townOffset = 0;

  /// The neighbourhood that is open, or still going out while [_isOpen] is false.
  MapKind? _kind;

  /// The one opened last, also after it has gone out.
  MapKind? _visited;
  bool _isOpen = false;

  /// Its songs; the last number while it goes out because it has none left.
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
    final kind = _kind;
    if (kind == null) return;
    final songCount = widget.map.songIdsOf(kind).length;
    if (songCount > 0) {
      _songCount = songCount;
    } else if (_isOpen) {
      _startClosing();
    }
  }

  @override
  void dispose() {
    _glide.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _open(MapKind kind) {
    if (_isOpen) return;
    setState(() {
      if (_kind == null) _townOffset = _scroll.offset;
      _glide.open(isOther: kind != _kind, jumps: AppMotion.isReduced(context));
      _kind = kind;
      _visited = kind;
      _isOpen = true;
      _songCount = widget.map.songIdsOf(kind).length;
    });
    _scrollTo(0);
    _afterFrame(() => _readFrom(_sign));
  }

  void _close() {
    if (_isOpen) setState(_startClosing);
  }

  void _startClosing() {
    final jumps = AppMotion.isReduced(context);
    _isOpen = false;
    _glide.close(jumps: jumps);
    if (jumps) _kind = null;
    _scrollTo(_townOffset);
    _afterFrame(() {
      final words = AppLocalizations.of(context).mapBackInTown;
      SemanticsService.sendAnnouncement(View.of(context), words, Directionality.of(context));
      _readFrom(_townButton);
    });
  }

  void _onArrived() {
    if (!_isOpen && _kind != null) setState(() => _kind = null);
  }

  /// Once the parts are in their new places.
  void _afterFrame(VoidCallback call) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) call();
  });

  /// Sends a screen reader to [part]; nothing when it is gone.
  void _readFrom(GlobalKey part) =>
      part.currentContext?.findRenderObject()?.sendSemanticsEvent(const FocusSemanticEvent());

  void _scrollTo(double wanted) => _afterFrame(() {
    if (!_scroll.hasClients) return;
    final offset = wanted.clamp(0.0, _scroll.position.maxScrollExtent);
    if (offset == _scroll.offset) return;
    if (AppMotion.isReduced(context)) return _scroll.jumpTo(offset);
    _scroll.animateTo(offset, duration: AppMotion.mapGlide, curve: AppMotion.mapGlideCurve);
  });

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
    final isOpen = _isOpen;
    final stage = MapClock(
      isRunning: !isOpen,
      builder: (context, time) {
        final movingTime = AppMotion.isReduced(context) ? null : time;
        return LayoutBuilder(
          builder: (context, constraints) => ClipRect(
            // Close up, the town is bigger than the page: it must not come over the title bar.
            child: SingleChildScrollView(
              controller: _scroll,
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
                  town: _fading(
                    _glide.town,
                    isInUse: !isOpen,
                    child: TownView(
                      map: map,
                      label: widget.hasListButton
                          ? l10n.mapTownLabelWithList(songs)
                          : l10n.mapTownLabel(songs),
                      time: movingTime,
                      onVisit: _open,
                      visited: _visited,
                      visitedKey: _townButton,
                      near: _glide.near,
                    ),
                  ),
                  inside: kind == null
                      ? null
                      : _fading(
                          _glide.inside,
                          isInUse: isOpen,
                          child: MapInside(
                            key: ValueKey(kind),
                            signKey: _sign,
                            kind: kind,
                            songCount: _songCount,
                            onSongTap: _forKind(kind, widget.onPlaySong),
                            onMoreTap: _callFor(kind, widget.onShowKindList),
                            onClose: _close,
                          ),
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
                      : _keepingItsRoom(
                          isVisible: isOpen,
                          child: MapInsideBar(
                            kind: kind,
                            songCount: _songCount,
                            onClose: _close,
                            onPlay: _callFor(kind, widget.onPlayKind),
                          ),
                        ),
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
        if (!didPop) _close();
      },
      child: stage,
    );
  }

  static ValueChanged<int>? _forKind(MapKind kind, void Function(MapKind, int)? onPlaySong) =>
      onPlaySong == null ? null : (songId) => onPlaySong(kind, songId);

  static VoidCallback? _callFor(MapKind kind, ValueChanged<MapKind>? call) =>
      call == null ? null : () => call(kind);

  /// [isInUse] is false for the one that goes out: it can't be touched, focused or read out.
  static Widget _fading(
    Animation<double> opacity, {
    required bool isInUse,
    required Widget child,
  }) => IgnorePointer(
    ignoring: !isInUse,
    child: ExcludeFocus(
      excluding: !isInUse,
      child: ExcludeSemantics(
        excluding: !isInUse,
        child: FadeTransition(opacity: opacity, alwaysIncludeSemantics: true, child: child),
      ),
    ),
  );

  /// Not visible, [child] can't be touched or read out, but nothing moves into its place.
  static Widget _keepingItsRoom({required bool isVisible, required Widget child}) => Visibility(
    visible: isVisible,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: child,
  );
}
