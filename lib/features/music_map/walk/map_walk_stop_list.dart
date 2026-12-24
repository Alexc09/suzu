import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fading_scroll_edges.dart';
import '../../../core/widgets/min_touch_target.dart';
import '../../../core/widgets/sheet_layout.dart';
import '../../../data/music_map/map_kind.dart';
import '../map_kind_names.dart';

/// The stops chosen so far, numbered, each with ×, and a line that says how many there are (design
/// tonal-map.css `.mp-stops`).
class MapWalkStopList extends StatefulWidget {
  const MapWalkStopList({
    super.key,
    required this.stops,
    required this.isFull,
    required this.onRemove,
  });

  final List<MapKind> stops;

  /// No more stops fit in a walk.
  final bool isFull;
  final ValueChanged<int> onRemove;

  @override
  State<MapWalkStopList> createState() => _MapWalkStopListState();
}

class _MapWalkStopListState extends State<MapWalkStopList> {
  static const _margin = EdgeInsets.fromLTRB(16, 0, 16, 12);
  static const _side = 12.0;
  static const _end = 10.0;
  static const _lineGap = 8.0;

  /// A little more than three rows of stops, so that a row cut in half shows that more follow. The
  /// neighbourhoods below keep the rest of the sheet.
  static const _mostHeight = 150.0;

  final ScrollController _scroll = ScrollController();

  @override
  void didUpdateWidget(MapWalkStopList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stops.length <= oldWidget.stops.length) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final count = widget.stops.length;
    // With larger text the whole sheet scrolls, and a second scrolling box in it would only be in
    // the way.
    final hasOwnScroll =
        MediaQuery.textScalerOf(context).scale(1) <= SheetLayout.largestPinnedTextScale;
    return Padding(
      padding: _margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: AppRadii.cardRadius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (count == 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(_side, _end + 4, _side, 4),
                child: Text(
                  l10n.mapWalkNoStops,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium!.copyWith(color: colors.onSurfaceVariant),
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: hasOwnScroll ? _mostHeight : double.infinity,
                ),
                child: FadingScrollEdges(
                  hasTop: true,
                  hasBottom: true,
                  child: SingleChildScrollView(controller: _scroll, child: _chips(l10n)),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(_side, _lineGap, _side, _end),
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  widget.isFull ? l10n.mapWalkMostStops(count) : l10n.mapWalkStopCount(count),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chips(AppLocalizations l10n) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: l10n.mapWalkStopsLabel,
    child: MinTouchTargetArea(
      child: Padding(
        // Inside the scrolling part: the × needs this room for its touches.
        padding: const EdgeInsets.fromLTRB(_side, _end, _side, 0),
        child: Wrap(
          spacing: 4,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final (i, kind) in widget.stops.indexed)
              _Stop(
                number: i + 1,
                name: mapKindName(l10n, kind),
                onRemove: () => widget.onRemove(i),
              ),
          ],
        ),
      ),
    ),
  );
}

/// An arrow from the stop before, then the number, the name and × in a pill.
class _Stop extends StatelessWidget {
  const _Stop({required this.number, required this.name, required this.onRemove});

  final int number;
  final String name;
  final VoidCallback onRemove;

  static const _minHeight = 36.0;
  static const _radius = 18.0;
  static const _padding = EdgeInsetsDirectional.only(start: 4, end: 2);
  static const _gap = 6.0;
  static const _arrowGap = 4.0;
  static const _badge = 26.0;
  static const _removeSize = 32.0;
  static const _smallIcon = 18.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final text = Theme.of(context).textTheme.labelLarge!;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (number > 1) ...[
          Icon(AppIcons.arrowForward, size: _smallIcon, color: colors.onSurfaceVariant),
          const SizedBox(width: _arrowGap),
        ],
        Flexible(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(_radius),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Padding(
                padding: _padding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: _gap,
                  children: [
                    ExcludeSemantics(
                      child: SizedBox.square(
                        dimension: MediaQuery.textScalerOf(context).scale(_badge),
                        child: DecoratedBox(
                          decoration: BoxDecoration(shape: BoxShape.circle, color: colors.primary),
                          child: Center(
                            child: Text(
                              '$number',
                              style: context.appText.rowTrailing.copyWith(
                                color: colors.onPrimary,
                                fontWeight: FontWeight.w700,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(name, style: text.copyWith(color: colors.onSecondaryContainer)),
                    ),
                    MinTouchTarget(
                      child: IconButton(
                        tooltip: l10n.mapWalkRemoveStop(number, name),
                        onPressed: onRemove,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                          width: _removeSize,
                          height: _removeSize,
                        ),
                        style: IconButton.styleFrom(
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        icon: Icon(
                          AppIcons.close,
                          size: _smallIcon,
                          color: colors.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
