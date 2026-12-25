import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import '../draw/walk_drawing.dart';
import '../draw/walk_drawing_painter.dart';
import '../draw/walk_drawing_touch.dart';
import '../layout/town_layout.dart' show TownPlace;
import '../map_kind_names.dart';
import '../town/playing_house.dart';
import '../town/town_life_painter.dart';
import '../town/town_painter.dart';
import '../town/town_scene.dart';
import '../town/town_signs.dart';
import '../town/town_walk.dart';

/// Close up, a patch leaves this much of the box's width and is this many of its radii wide.
const _closeUpSides = 24.0;
const _closeUpRadii = 2.1;

/// How much of the neighbourhoods off the walk, and of the words and edges of their signs, still
/// shows. The boards of the signs stay solid: the line of the walk runs under them.
const _offWalkShown = 0.42;

/// A walk is drawn over the town. [onStart]: a finger begins a line. [onDrawn]: it was lifted, after
/// these stops, which may be fewer than a walk needs.
typedef TownDrawing = ({VoidCallback onStart, ValueChanged<List<MapKind>> onDrawn});

/// The town, as high as it is given at least, or higher when its neighbourhoods need it: the drawing,
/// its signs and what a tap on it means. Screen readers get one button per neighbourhood instead of
/// the drawing.
class TownView extends StatefulWidget {
  const TownView({
    super.key,
    required this.map,
    required this.label,
    required this.time,
    required this.onVisit,
    this.walkStops = const [],
    this.drawing,
    this.visited,
    this.near = kAlwaysDismissedAnimation,
    this.visitedKey,
  });

  final MusicMap map;

  /// What a screen reader says for the whole town.
  final String label;

  /// Null leaves the small movements out.
  final ValueListenable<Duration>? time;
  final ValueChanged<MapKind> onVisit;

  /// The stops of the walk to show, in order; empty shows none. A walk that comes where there was
  /// none fades in.
  final List<MapKind> walkStops;

  /// Not null while the finger draws a walk: a touch then draws and visits nothing, and screen
  /// readers pass the town by. The stops reached so far have their numbers.
  final TownDrawing? drawing;

  /// The town glides towards this neighbourhood as [near] goes from 0 to 1: its patch comes to the
  /// middle and fills the box.
  final MapKind? visited;
  final Animation<double> near;

  /// On the button of [visited], to send a screen reader back there.
  final Key? visitedKey;

  @override
  State<TownView> createState() => _TownViewState();
}

class _TownViewState extends State<TownView> with SingleTickerProviderStateMixin {
  /// From 0, a new walk, to 1.
  late final AnimationController _walkIn;
  late final Animation<double> _lineOpacity = _walkIn.drive(CurveTween(curve: Curves.easeOut));
  late final Animation<double> _offWalkOpacity = _walkIn.drive(
    Tween(begin: 1.0, end: _offWalkShown).chain(
      CurveTween(
        curve: Interval(0, AppMotion.mapOffWalk.inMilliseconds / AppMotion.mapWalk.inMilliseconds),
      ),
    ),
  );

  final WalkDrawing _drawn = WalkDrawing();

  ({TownScene scene, List<TownSign> signs, TownWalk walk})? _walk;
  ({
    Size room,
    Set<MapKind> kinds,
    Set<MapKind> withSmallSign,
    TextScaler scaler,
    String language,
    TownScene scene,
  })?
  _town;
  ({
    TownScene scene,
    List<SignText> texts,
    List<MapKind> stops,
    MapColors colors,
    bool hasWalk,
    List<TownSign> signs,
    List<TownSign> offWalk,
  })?
  _hung;

  /// Where [TownView.visited] is, or was before it lost its last song.
  TownPlace? _visitedPlace;

  /// The patch of the open neighbourhood glides to the middle of [room]: what the screen shows of
  /// the town, which can be higher.
  Matrix4 _closeUp(Size room) {
    final place = _visitedPlace;
    final near = widget.near.value;
    if (place == null || near == 0) return Matrix4.identity();
    final fullScale =
        math.min(room.width - _closeUpSides, room.height) / (_closeUpRadii * place.radius);
    final scale = lerpDouble(1, fullScale, near)!;
    final centre = Offset.lerp(place.centre, room.center(Offset.zero), near)!;
    return Matrix4.identity()
      ..translateByDouble(centre.dx, centre.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-place.centre.dx, -place.centre.dy, 0, 1);
  }

  /// The same scene until the room, the words of the signs, the set of neighbourhoods or which of them
  /// have a small sign changes, so the town stands still while songs join it.
  TownScene _sceneIn(Size room, AppLocalizations l10n, SignStyle style) {
    final kinds = widget.map.songIdsByKind.keys.toSet();
    final withSmallSign = kinds.where(_hasSmallSign).toSet();
    final language = l10n.localeName;
    final town = _town;
    if (town != null &&
        town.room == room &&
        town.scaler == style.scaler &&
        town.language == language &&
        setEquals(town.kinds, kinds) &&
        setEquals(town.withSmallSign, withSmallSign)) {
      return town.scene;
    }
    final scene = TownScene.of(
      widget.map,
      signs: {
        for (final kind in kinds)
          kind: measureSign(
            name: mapKindName(l10n, kind),
            songs: widget.map.songIdsOf(kind).length,
            songsWords: l10n.mapSongs,
            smallWords: l10n.mapSmallSign,
            townWidth: room.width,
            style: style,
          ),
      },
      width: room.width,
      room: room.height,
    );
    _town = (
      room: room,
      kinds: kinds,
      withSmallSign: withSmallSign,
      scaler: style.scaler,
      language: language,
      scene: scene,
    );
    return scene;
  }

  bool _hasSmallSign(MapKind kind) => widget.map.songIdsOf(kind).length <= mostSongsOnSmallSign;

  @override
  void initState() {
    super.initState();
    _walkIn = AnimationController(vsync: this, duration: AppMotion.mapWalk, value: 1);
  }

  @override
  void didUpdateWidget(TownView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final isNew = oldWidget.walkStops.isEmpty && widget.walkStops.isNotEmpty;
    if (isNew && !AppMotion.isReduced(context)) {
      _walkIn.forward(from: 0);
    } else if (!listEquals(oldWidget.walkStops, widget.walkStops)) {
      _walkIn.value = 1;
    }
  }

  @override
  void dispose() {
    _walkIn.dispose();
    _drawn.dispose();
    super.dispose();
  }

  /// The same walk until the scene, the stops or the signs change. [signs] are those on it.
  TownWalk _walkOn(TownScene scene, Size box, List<TownSign> signs, List<TownSign> offWalk) {
    final stops = widget.walkStops;
    final last = _walk;
    if (last != null &&
        identical(last.scene, scene) &&
        identical(last.signs, signs) &&
        listEquals(last.walk.stops, stops)) {
      return last.walk;
    }
    final walk = TownWalk.over(scene, stops, box, [...signs, ...offWalk]);
    _walk = (scene: scene, signs: signs, walk: walk);
    return walk;
  }

  /// All signs, or with a walk ([hasWalk]) those on it and those off it.
  ({List<TownSign> signs, List<TownSign> offWalk}) _signsOn(
    TownScene scene,
    List<SignText> texts,
    List<MapKind> stops,
    MapColors colors,
    SignStyle style, {
    required bool hasWalk,
  }) {
    final hung = _hung;
    if (hung != null &&
        identical(hung.scene, scene) &&
        listEquals(hung.texts, texts) &&
        listEquals(hung.stops, stops) &&
        hung.colors == colors &&
        hung.hasWalk == hasWalk) {
      return (signs: hung.signs, offWalk: hung.offWalk);
    }
    final all = hangSigns(scene: scene, texts: texts, style: style, numbers: walkNumbers(stops));
    final signs = hasWalk ? all.where((sign) => sign.isOnWalk).toList() : all;
    final offWalk = hasWalk ? all.where((sign) => !sign.isOnWalk).toList() : const <TownSign>[];
    _hung = (
      scene: scene,
      texts: texts,
      stops: [...stops],
      colors: colors,
      hasWalk: hasWalk,
      signs: signs,
      offWalk: offWalk,
    );
    return (signs: signs, offWalk: offWalk);
  }

  /// A sign may reach out over the grass, where a tap means it too, also just above or under it.
  void _tap(Offset point, TownScene scene, List<TownSign> signs) {
    final sign = signs.where((sign) => sign.contains(point)).firstOrNull;
    final kind =
        sign?.kind ??
        scene.kindAt(point) ??
        signs.where((sign) => sign.touchArea.contains(point)).firstOrNull?.kind;
    if (kind != null) widget.onVisit(kind);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = MapColors.of(context);
    final styles = context.appText;
    final style = SignStyle(
      name: styles.mapSignName.copyWith(color: colors.onSurface),
      songs: styles.mapSignSongs.copyWith(color: colors.onSurfaceVariant),
      numbers: styles.mapSignNumbers.copyWith(color: colors.surface),
      small: styles.mapSmallSign.copyWith(color: colors.onSurface),
      scaler: MediaQuery.textScalerOf(context),
    );
    final drawing = widget.drawing;
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = Size(constraints.maxWidth, constraints.minHeight);
        final scene = _sceneIn(room, l10n, style);
        final box = constraints.constrain(Size(constraints.maxWidth, scene.height));
        final hasWalk = drawing == null && widget.walkStops.isNotEmpty;
        final stops = drawing == null ? widget.walkStops : _drawn.stopsIn(scene);
        final numbers = walkNumbers(stops);
        final texts = <SignText>[
          for (final kind in biggestFirst(widget.map))
            (
              kind: kind,
              name: mapKindName(l10n, kind),
              songs: l10n.mapSongs(widget.map.songIdsOf(kind).length),
              small: _hasSmallSign(kind)
                  ? l10n.mapSmallSign(mapKindName(l10n, kind), widget.map.songIdsOf(kind).length)
                  : null,
            ),
        ];
        final (:signs, :offWalk) = _signsOn(scene, texts, stops, colors, style, hasWalk: hasWalk);
        final walk = hasWalk ? _walkOn(scene, box, signs, offWalk) : null;
        final areas = {for (final n in scene.neighbourhoods) n.kind: n.tapArea};
        final time = widget.time;
        final visited = scene.neighbourhoods.where((n) => n.kind == widget.visited).firstOrNull;
        if (visited != null || widget.visited == null) _visitedPlace = visited?.place;
        final town = Semantics(
          container: true,
          explicitChildNodes: true,
          label: widget.label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: (tap) => _tap(tap.localPosition, scene, [...signs, ...offWalk]),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: TownPainter(scene: scene, colors: colors, walk: walk),
                    ),
                  ),
                ),
                if (walk != null)
                  _fading(_offWalkOpacity, OffWalkPainter(walk: walk, colors: colors)),
                if (time != null)
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: TownLifePainter(
                          scene: scene,
                          colors: colors,
                          time: time,
                          walk: walk,
                        ),
                      ),
                    ),
                  ),
                // Over the small movements: a window that flickers stays lit in this house.
                Positioned.fill(
                  child: PlayingHouse(scene: scene, walk: walk, offWalkOpacity: _offWalkOpacity),
                ),
                if (walk != null) ...[
                  _fading(_lineOpacity, TownWalkPainter(walk: walk, colors: colors)),
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: TownSignBoardsPainter(signs: offWalk, colors: colors),
                      ),
                    ),
                  ),
                  _fading(
                    _offWalkOpacity,
                    TownSignsPainter(signs: offWalk, colors: colors, hasBoards: false),
                  ),
                ],
                if (drawing != null)
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: WalkDrawingPainter(drawing: _drawn, signs: signs, colors: colors),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: TownSignsPainter(signs: signs, colors: colors),
                    ),
                  ),
                ),
                for (final (place, text) in texts.indexed)
                  if (areas[text.kind] case final area?)
                    Positioned.fromRect(
                      rect: area,
                      child: Semantics(
                        key: text.kind == widget.visited ? widget.visitedKey : null,
                        container: true,
                        button: true,
                        sortKey: OrdinalSortKey(place.toDouble()),
                        label: switch (numbers[text.kind]) {
                          final own? => l10n.mapVisitLabelOnWalk(
                            text.name,
                            text.songs,
                            own.length,
                            own.join(', '),
                          ),
                          null => l10n.mapVisitLabel(text.name, text.songs),
                        },
                        onTap: () => widget.onVisit(text.kind),
                        child: const SizedBox.expand(),
                      ),
                    ),
                if (drawing != null)
                  Positioned.fill(
                    child: WalkDrawingTouch(
                      drawing: _drawn,
                      scene: scene,
                      onStart: drawing.onStart,
                      onStop: () => setState(() {}),
                      onDrawn: drawing.onDrawn,
                    ),
                  ),
              ],
            ),
          ),
        );
        return AnimatedBuilder(
          animation: widget.near,
          builder: (context, child) => Transform(transform: _closeUp(room), child: child),
          child: SizedBox.fromSize(
            size: box,
            child: ExcludeSemantics(excluding: drawing != null, child: town),
          ),
        );
      },
    );
  }

  /// [painter] is painted once; only its layer fades.
  static Widget _fading(Animation<double> opacity, CustomPainter painter) => Positioned.fill(
    child: FadeTransition(
      opacity: opacity,
      child: RepaintBoundary(child: CustomPaint(painter: painter)),
    ),
  );
}
