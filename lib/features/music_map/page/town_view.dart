import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import '../map_kind_names.dart';
import '../town/town_life_painter.dart';
import '../town/town_painter.dart';
import '../town/town_scene.dart';
import '../town/town_signs.dart';

/// The town in its box: the drawing, its signs and what a tap on it means. Screen readers get one
/// button per neighbourhood instead of the drawing.
class TownView extends StatefulWidget {
  const TownView({
    super.key,
    required this.map,
    required this.label,
    required this.time,
    required this.onVisit,
  });

  final MusicMap map;

  /// What a screen reader says for the whole town.
  final String label;

  /// Null leaves the small movements out.
  final ValueListenable<Duration>? time;
  final ValueChanged<MapKind> onVisit;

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
        return Semantics(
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
      },
    );
  }
}
