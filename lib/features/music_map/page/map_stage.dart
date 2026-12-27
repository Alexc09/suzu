import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/map_colors.dart';
import '../../../core/widgets/keeps_its_room.dart';
import '../../../core/widgets/own_route.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/map_saved_keys.dart';
import '../../../data/music_map/music_map.dart';
import '../../../data/music_map/map_walk.dart';
import '../../../platform/now_playing_song.dart';
import '../draw/pinned_foot.dart';
import '../draw/walk_draw_bar.dart';
import '../map_kind_look.dart';
import '../map_visit_request.dart';
import '../music_map_host.dart';
import '../news/map_news_card.dart';
import '../town/town_painter.dart';
import '../town/town_life_painter.dart';
import '../walk/map_walk_card.dart';
import '../walk/map_walk_view_model.dart';
import 'map_cards.dart';
import 'map_clock.dart';
import 'map_glide.dart';
import 'map_inside.dart';
import 'map_stage_layout.dart';
import 'town_view.dart';

/// Everything under the title bar while there are songs on the map: grass, town, birds, the note
/// about songs that are missing and the bar, or the card of the walk in its place. A tap on a
/// neighbourhood opens it in the town's place;
/// Back closes it before it leaves the page. While [isDrawing], the finger draws a walk over the
/// town; Back leaves that first too. The stage scrolls only when the town would get too low.
class MapStage extends ConsumerStatefulWidget {
  const MapStage({
    super.key,
    required this.map,
    this.openAt,
    this.onPlaySong,
    this.onPlayKind,
    this.onShowKindList,
    this.onShowNotYet,
    required this.onChooseFromList,
    required this.hasListButton,
    required this.isDrawing,
    required this.onStopDrawing,
  });

  final MusicMap map;

  /// As on `MusicMapPage`. Read once, when the stage appears.
  final String? openAt;

  /// The open neighbourhood's taps, as on `MusicMapPage`.
  final void Function(MapKind kind, int songId)? onPlaySong;
  final ValueChanged<MapKind>? onPlayKind;
  final ValueChanged<MapKind>? onShowKindList;

  /// As on `MusicMapPage`.
  final VoidCallback? onShowNotYet;

  /// As on `MusicMapPage`.
  final VoidCallback? onChooseFromList;

  /// Whether "Show as a list" is there for a screen reader to be sent to.
  final bool hasListButton;

  /// A walk is being drawn over the town. When it begins inside a neighbourhood, that one closes.
  final bool isDrawing;

  /// Asks for the end of [isDrawing].
  final VoidCallback onStopDrawing;

  @override
  ConsumerState<MapStage> createState() => _MapStageState();
}

class _MapStageState extends ConsumerState<MapStage>
    with SingleTickerProviderStateMixin, OneActionAtATime {
  /// Narrower than this, a page on its side has no room for a column beside the town.
  static const _minSidewaysWidth = 600.0;

  /// Keeps the note's room when the last song joins, so that the town does not move.
  bool _hasShownNote = false;

  late final MapGlide _glide = MapGlide(this)..onArrived(_onArrived);
  final ScrollController _scroll = ScrollController();

  /// Where a screen reader goes: the open neighbourhood's sign, and its button in the town.
  final GlobalKey _sign = GlobalKey();
  final GlobalKey _townButton = GlobalKey();

  /// Where a screen reader goes when drawing begins: the way to a walk without it.
  final GlobalKey _drawButton = GlobalKey();

  /// How far the town was scrolled when a neighbourhood opened.
  double _townOffset = 0;

  /// The neighbourhood that is open, or still going out while [_isOpen] is false.
  MapKind? _kind;

  /// The one opened last, also after it has gone out.
  MapKind? _visited;
  bool _isOpen = false;

  /// Its songs; the last number while it goes out because it has none left.
  int _songCount = 0;

  /// Whether a song of the open neighbourhood was played from here since it opened.
  bool _hasPlayedHere = false;

  /// The last line drawn had too few stops.
  bool _hasTooFewStops = false;

  /// The town is higher than what shows of it.
  bool _canScroll = false;

  bool get _isDrawing => widget.isDrawing && widget.map.hasPlacesToWalk;

  bool get _isNoteShown => widget.map.notYetSongIds.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _hasShownNote = _isNoteShown;
    // The map was gone for a while, and with it the stage that was drawn on.
    if (widget.isDrawing) _afterFrame(_stopDrawing);
    final openAt = widget.openAt;
    if (openAt == null) return;
    if (isWalkKey(openAt)) {
      _showPlayingWalk(openAt);
    } else if (_savedKind(openAt) case final kind?) {
      _startOpening(kind, jumps: true);
    }
  }

  @override
  void didUpdateWidget(MapStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _hasShownNote = _hasShownNote || _isNoteShown;
    if (widget.isDrawing && !oldWidget.isDrawing) _startDrawing();
    if (widget.isDrawing && !widget.map.hasPlacesToWalk) _afterFrame(_stopDrawing);
    final kind = _kind;
    if (kind == null) return;
    final songCount = widget.map.songIdsOf(kind).length;
    if (songCount > 0) {
      _songCount = songCount;
    } else if (_isOpen) {
      _startClosing(jumps: AppMotion.isReduced(context));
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
    if (_kind == null) _townOffset = _scroll.offset;
    setState(() => _startOpening(kind, jumps: AppMotion.isReduced(context)));
  }

  void _startOpening(MapKind kind, {required bool jumps}) {
    _glide.open(isOther: kind != _kind, jumps: jumps);
    _kind = kind;
    _visited = kind;
    _isOpen = true;
    _songCount = widget.map.songIdsOf(kind).length;
    _hasPlayedHere = false;
    _scrollTo(0);
    _afterFrame(() => _readFrom(_sign));
  }

  /// "Playing from" while the map is open: straight there, also out of another neighbourhood.
  void _goTo(String? listKey) {
    if (listKey == null) return;
    if (isWalkKey(listKey)) {
      if (_isOpen) setState(() => _startClosing(jumps: true));
      _stopDrawing();
      return _showPlayingWalk(listKey);
    }
    final kind = _savedKind(listKey);
    if (kind == null || (_isOpen && kind == _kind)) return;
    _stopDrawing();
    setState(() => _startOpening(kind, jumps: true));
  }

  /// The neighbourhood saved as [name], or null when it has no songs now.
  MapKind? _savedKind(String name) {
    final kind = savedMapKind(name, widget.map);
    return kind == null || widget.map.songIdsOf(kind).isEmpty ? null : kind;
  }

  void _close() {
    if (_isOpen) setState(() => _startClosing(jumps: AppMotion.isReduced(context)));
  }

  /// After the frame: no provider can change while the page is built.
  void _showPlayingWalk(String listKey) =>
      _afterFrame(() => ref.read(mapWalkProvider.notifier).showPlaying(listKey, widget.map));

  void _startClosing({required bool jumps}) {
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

  void _scrollTo(double wanted) => _afterFrame(() => _scrollNow(wanted));

  void _scrollNow(double wanted) {
    if (!_scroll.hasClients) return;
    final offset = wanted.clamp(0.0, _scroll.position.maxScrollExtent);
    if (offset == _scroll.offset) return;
    if (AppMotion.isReduced(context)) return _scroll.jumpTo(offset);
    _scroll.animateTo(offset, duration: AppMotion.mapGlide, curve: AppMotion.mapGlideCurve);
  }

  bool _isSideways(double width) =>
      width >= _minSidewaysWidth && MediaQuery.orientationOf(context) == Orientation.landscape;

  void _onWalk(MapWalk? before, MapWalk? now) {
    if (before == null && now != null && !_isDrawing) _showFoot();
  }

  /// A walk chosen in the list shows in the town, also when the list was opened from inside a
  /// neighbourhood. One that Undo brings back leaves the user where they are.
  void _onMadeWalk(MapWalkState? before, MapWalkState now) {
    final walk = now.walk;
    if (walk == null || walk == before?.walk || walk == before?.cleared || _isDrawing) return;
    if (_isOpen) setState(() => _startClosing(jumps: true));
    _showFoot();
  }

  /// Scrolls to the bar, or the card of a walk: it hangs at the top beside the town, and is at the
  /// end under it.
  void _showFoot() {
    // The size can't be read before: a walk can come while the page is built.
    _afterFrame(() => _scrollNow(_isSideways(context.size!.width) ? 0 : double.infinity));
  }

  void _startDrawing() {
    _hasTooFewStops = false;
    if (_kind != null) _startClosing(jumps: true);
    _afterFrame(() {
      // Beside the town the bar scrolls with it: its first line says how to draw.
      if (_isSideways(context.size!.width)) _scrollNow(0);
      _readFrom(_drawButton);
    });
  }

  void _stopDrawing() {
    if (widget.isDrawing) widget.onStopDrawing();
  }

  bool _onScrollMetrics(ScrollMetricsNotification notification) {
    final canScroll = notification.metrics.maxScrollExtent > precisionErrorTolerance;
    if (notification.depth == 0 && canScroll != _canScroll) setState(() => _canScroll = canScroll);
    return false;
  }

  void _chooseFromList() {
    _stopDrawing();
    widget.onChooseFromList?.call();
  }

  /// The line went over [stops]: their walk shows, or the bar says that they are too few.
  void _onDrawn(List<MapKind> stops) {
    final isWalk = ref.read(mapWalkProvider.notifier).start(stops, widget.map);
    setState(() => _hasTooFewStops = !isWalk);
    if (isWalk) _stopDrawing();
    _showFoot();
  }

  MapWalkCard _walkCard(MapWalk walk) {
    final host = ref.read(musicMapHostProvider);
    return MapWalkCard(
      walk: walk,
      duration: ref.watch(mapWalkDurationProvider),
      onPlay: () => host.playWalk(walk),
      onSave: () => runAlone(() => host.saveWalkAsPlaylist(context, walk)),
      onClear: ref.read(mapWalkProvider.notifier).clear,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..listen(mapVisitRequestProvider, (_, listKey) => _goTo(listKey))
      ..listen<MapWalk?>(shownMapWalkProvider, _onWalk)
      ..listen(mapWalkProvider, _onMadeWalk);
    final walk = ref.watch(shownMapWalkProvider);
    final walkCard = walk == null ? null : _walkCard(walk);
    final l10n = AppLocalizations.of(context);
    final map = widget.map;
    final colors = MapColors.of(context);
    final songs = l10n.mapSongs(map.onMapCount);
    final townLabel = widget.hasListButton
        ? l10n.mapTownLabelWithList(songs)
        : l10n.mapTownLabel(songs);
    final shades = mapKindShades(map.songIdsByKind.keys);
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final kind = _kind;
    final isOpen = _isOpen;
    final isDrawing = _isDrawing;
    final stage = MapClock(
      isRunning: !isOpen && !isDrawing,
      builder: (context, time) {
        final movingTime = AppMotion.isReduced(context) ? null : time;
        return LayoutBuilder(
          builder: (context, constraints) {
            final isSideways = _isSideways(constraints.maxWidth);
            return ClipRect(
              // Close up, the town is bigger than the page: it must not come over the title bar.
              child: NotificationListener<ScrollMetricsNotification>(
                onNotification: _onScrollMetrics,
                child: SingleChildScrollView(
                  controller: _scroll,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: MapStageLayout(
                      isSideways: isSideways,
                      textScale: MediaQuery.textScalerOf(context).scale(1),
                      bottomPadding: bottomPadding,
                      grass: RepaintBoundary(child: CustomPaint(painter: GrassPainter(colors))),
                      isOpen: isOpen,
                      town: _fading(
                        _glide.town,
                        isInUse: !isOpen,
                        child: TownView(
                          map: map,
                          label: walk == null
                              ? townLabel
                              : l10n.mapTownWalkLabel(
                                  townLabel,
                                  l10n.mapSongs(walk.songIds.length),
                                  walk.stops.length,
                                ),
                          walkStops: [...?walk?.stops.map((stop) => stop.kind)],
                          drawing: isDrawing
                              ? (
                                  onStart: () => setState(() => _hasTooFewStops = false),
                                  onDrawn: _onDrawn,
                                )
                              : null,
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
                                shade: shades[kind] ?? 0,
                                songCount: _songCount,
                                onSongTap: widget.onPlaySong == null
                                    ? null
                                    : (songId) => _playSong(kind, songId),
                                onMoreTap: _callFor(kind, widget.onShowKindList),
                                onClose: _close,
                              ),
                            ),
                      birds: movingTime == null || isOpen || isDrawing || walk != null
                          ? null
                          : IgnorePointer(
                              child: RepaintBoundary(
                                child: CustomPaint(
                                  painter: BirdsPainter(colors: colors, time: movingTime),
                                ),
                              ),
                            ),
                      note: _hasShownNote
                          ? KeepsItsRoom(
                              isVisible: _isNoteShown,
                              child: MapNote(
                                onMap: map.onMapCount,
                                total: map.mappableCount,
                                onTap: widget.onShowNotYet,
                              ),
                            )
                          : null,
                      // Outermost: a widget around it would not let touches through outside its box.
                      bar: PinnedFoot(
                        // A column beside the town may be higher than the page: it scrolls.
                        scroll: isDrawing && !isSideways ? _scroll : null,
                        child: KeepsItsRoom(
                          isVisible: !isOpen,
                          child: MapWalkFoot(
                            card: walkCard,
                            isSideways: isSideways,
                            bar: MapNewsFoot(
                              newParts: map.newParts,
                              isInTown: !isOpen && !isDrawing,
                              isSideways: isSideways,
                              bar: const MapTownBar(),
                            ),
                            drawBar: map.hasPlacesToWalk
                                ? WalkDrawBar(
                                    canScroll: _canScroll,
                                    hasTooFewStops: _hasTooFewStops,
                                    onChooseFromList: widget.onChooseFromList == null
                                        ? null
                                        : _chooseFromList,
                                    onCancel: _stopDrawing,
                                    readFirst: _drawButton,
                                  )
                                : null,
                            isDrawing: isDrawing,
                          ),
                        ),
                      ),
                      insideBar: kind == null
                          ? null
                          : KeepsItsRoom(
                              isVisible: isOpen && !_isPlayingFrom(kind),
                              child: MapInsideBar(
                                kind: kind,
                                shade: shades[kind] ?? 0,
                                songCount: _songCount,
                                hasStylesApart: map.hasStylesOf(kind),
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
      },
    );
    return PopScope(
      canPop: !isOpen && !isDrawing,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _isDrawing ? _stopDrawing() : _close();
      },
      child: stage,
    );
  }

  /// Then the mini player is the only card on the page: a second one looked like a second player
  /// (user, 2026-12-25). The title bar's arrow, Back and a tap beside the covers still lead out.
  bool _isPlayingFrom(MapKind kind) {
    final hasSong = ref.watch(nowPlayingSongProvider.select((now) => now.value?.songId != null));
    return hasSong && (_hasPlayedHere || ref.watch(musicMapHostProvider).isPlayingFrom(ref, kind));
  }

  /// A song of the walk on the map plays the walk from there.
  void _playSong(MapKind kind, int songId) {
    setState(() => _hasPlayedHere = true);
    final walk = ref.read(shownMapWalkProvider);
    final placeInWalk = walk?.songIds.indexOf(songId) ?? -1;
    if (placeInWalk >= 0) {
      ref.read(musicMapHostProvider).playWalk(walk!, startIndex: placeInWalk);
    } else {
      widget.onPlaySong?.call(kind, songId);
    }
  }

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
}
