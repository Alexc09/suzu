import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/music_map/map_kind.dart';
import '../map_kind_look.dart';
import '../map_kind_names.dart';

/// The neighbourhoods to choose stops from, two beside each other where every word of their names
/// fits (design tonal-map.css `.mp-hoods`).
class MapWalkPlaces extends StatelessWidget {
  const MapWalkPlaces({
    super.key,
    required this.songCounts,
    required this.lastStop,
    required this.onAdd,
  });

  /// The neighbourhoods with songs, in the order they show.
  final Map<MapKind, int> songCounts;

  /// Can't be added again right away.
  final MapKind? lastStop;

  /// Null when no more stops fit.
  final ValueChanged<MapKind>? onAdd;

  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tiles = [
      for (final MapEntry(key: kind, value: songCount) in songCounts.entries)
        _PlaceTile(
          kind: kind,
          songCount: songCount,
          isLastStop: kind == lastStop,
          onTap: kind == lastStop || onAdd == null ? null : () => onAdd!(kind),
        ),
    ];
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.mapWalkPlacesLabel,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final perRow = _fitsBeside(context, l10n, (constraints.maxWidth - _gap) / 2) ? 2 : 1;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [
                for (var first = 0; first < tiles.length; first += perRow)
                  if (perRow == 1)
                    tiles[first]
                  else
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: _gap,
                        children: [
                          Expanded(child: tiles[first]),
                          Expanded(
                            child: first + 1 < tiles.length
                                ? tiles[first + 1]
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  bool _fitsBeside(BuildContext context, AppLocalizations l10n, double tileWidth) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var widestWord = 0.0;
    for (final kind in songCounts.keys) {
      painter
        ..text = TextSpan(text: mapKindName(l10n, kind), style: _PlaceTile.nameStyle(context))
        ..layout();
      widestWord = math.max(widestWord, painter.minIntrinsicWidth);
    }
    painter.dispose();
    return widestWord <= tileWidth - _PlaceTile.widthBesideName;
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.kind,
    required this.songCount,
    required this.isLastStop,
    required this.onTap,
  });

  final MapKind kind;
  final int songCount;
  final bool isLastStop;
  final VoidCallback? onTap;

  static const _minHeight = 56.0;
  static const _radius = BorderRadius.all(Radius.circular(14));
  static const _padding = EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8);
  static const _iconSize = 20.0;
  static const _gap = 8.0;
  static const _lineGap = 1.0;
  static const _offOpacity = 0.45;

  /// Everything in the row but the name and the count.
  static final double widthBesideName = _padding.horizontal + 2 * (_iconSize + _gap);

  static TextStyle nameStyle(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge!.copyWith(fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = mapKindName(l10n, kind);
    final songs = l10n.mapSongs(songCount);
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: isLastStop ? l10n.mapWalkAddLastStop(name) : l10n.mapWalkAddStop(name, songs),
      child: Opacity(
        opacity: onTap == null ? _offOpacity : 1,
        child: Pressable(
          borderRadius: _radius,
          onTap: onTap,
          child: ExcludeSemantics(
            child: Container(
              constraints: const BoxConstraints(minHeight: _minHeight),
              padding: _padding,
              decoration: BoxDecoration(
                borderRadius: _radius,
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Row(
                spacing: _gap,
                children: [
                  Icon(
                    mapKindLook(l10n, kind).icon,
                    size: _iconSize,
                    color: colors.onSurfaceVariant,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: nameStyle(context).copyWith(color: colors.onSurface)),
                        const SizedBox(height: _lineGap),
                        Text(
                          songs,
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Icon(AppIcons.add, size: _iconSize, color: colors.primary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
