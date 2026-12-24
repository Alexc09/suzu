import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import '../layout/town_layout.dart' show TownPlace;
import '../map_kind_names.dart';
import '../town/town_life_painter.dart';
import '../town/town_painter.dart';
import '../town/town_scene.dart';
import '../town/town_signs.dart';

/// Close up, a patch leaves this much of the box's width and is this many of its radii wide.
const _closeUpSides = 24.0;
const _closeUpRadii = 2.1;

/// The town in its box: the drawing, its signs and what a tap on it means. Screen readers get one
/// button per neighbourhood instead of the drawing.
class TownView extends StatefulWidget {
  const TownView({
    super.key,
    required this.map,
    required this.label,
    required this.time,
    required this.onVisit,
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

  /// The town glides towards this neighbourhood as [near] goes from 0 to 1: its patch comes to the
  /// middle and fills the box.
  final MapKind? visited;
  final Animation<double> near;

  /// On the button of [visited], to send a screen reader back there.
  final Key? visitedKey;

  @override
  State<TownView> createState() => _TownViewState();
}

class _TownViewState extends State<TownView> {
  ({Size box, Set<MapKind> kinds, TownScene scene})? _town;
  ({
    TownScene scene,
    List<SignText> texts,
    MapColors colors,
    TextScaler scaler,
    List<TownSign> signs,
  })?
  _hung;

  /// Where [TownView.visited] is, or was before it lost its last song.
  TownPlace? _visitedPlace;

  Matrix4 _closeUp(Size box) {
    final place = _visitedPlace;
    final near = widget.near.value;
    if (place == null || near == 0) return Matrix4.identity();
    final fullScale =
        math.min(box.width - _closeUpSides, box.height) / (_closeUpRadii * place.radius);
    final scale = lerpDouble(1, fullScale, near)!;
    final centre = Offset.lerp(place.centre, box.center(Offset.zero), near)!;
    return Matrix4.identity()
      ..translateByDouble(centre.dx, centre.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-place.centre.dx, -place.centre.dy, 0, 1);
  }

  /// The same scene until the room or the set of neighbourhoods changes, so the town stands still
  /// while songs join it.
  TownScene _sceneIn(Size box) {
    final kinds = widget.map.songIdsByKind.keys.toSet();
    final town = _town;
    if (town != null && town.box == box && setEquals(town.kinds, kinds)) return town.scene;
    final scene = TownScene.of(widget.map, box);
    _town = (box: box, kinds: kinds, scene: scene);
    return scene;
  }

  List<TownSign> _signsOn(
    TownScene scene,
    Size box,
    List<SignText> texts,
    MapColors colors,
    TextScaler scaler,
    AppTextStyles styles,
  ) {
    final hung = _hung;
    if (hung != null &&
        identical(hung.scene, scene) &&
        listEquals(hung.texts, texts) &&
        hung.colors == colors &&
        hung.scaler == scaler) {
      return hung.signs;
    }
    final signs = layoutTownSigns(
      scene: scene,
      texts: texts,
      width: box.width,
      height: box.height,
      nameStyle: styles.mapSignName.copyWith(color: colors.onSurface),
      songsStyle: styles.mapSignSongs.copyWith(color: colors.onSurfaceVariant),
      textScaler: scaler,
    );
    _hung = (scene: scene, texts: texts, colors: colors, scaler: scaler, signs: signs);
    return signs;
  }

  /// A sign may hang over a neighbour's patch: the finger means the sign.
  void _tap(Offset point, TownScene scene, List<TownSign> signs) {
    final sign = signs.where((sign) => sign.board.contains(point)).firstOrNull;
    final kind = sign?.kind ?? scene.kindAt(point);
    if (kind != null) widget.onVisit(kind);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = MapColors.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final styles = context.appText;
    final texts = <SignText>[
      for (final kind in biggestFirst(widget.map))
        (
          kind: kind,
          name: mapKindName(l10n, kind),
          songs: l10n.mapSongs(widget.map.songIdsOf(kind).length),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = constraints.biggest;
        final scene = _sceneIn(box);
        final signs = _signsOn(scene, box, texts, colors, scaler, styles);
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
            onTapUp: (tap) => _tap(tap.localPosition, scene, signs),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: TownPainter(scene: scene, colors: colors),
                    ),
                  ),
                ),
                if (time != null)
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: TownLifePainter(scene: scene, colors: colors, time: time),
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
                        label: l10n.mapVisitLabel(text.name, text.songs),
                        onTap: () => widget.onVisit(text.kind),
                        child: const SizedBox.expand(),
                      ),
                    ),
              ],
            ),
          ),
        );
        return AnimatedBuilder(
          animation: widget.near,
          builder: (context, child) => Transform(transform: _closeUp(box), child: child),
          child: town,
        );
      },
    );
  }
}
