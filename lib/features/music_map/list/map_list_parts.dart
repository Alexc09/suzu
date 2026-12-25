import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/map_colors.dart';
import '../../../core/widgets/option_rows.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/whole_words.dart';
import '../map_kind_look.dart';
import '../map_kind_names.dart';
import 'map_list_place.dart';

/// The name of a section on screen.
String mapListPlaceName(AppLocalizations l10n, MapListPlace place) => switch (place) {
  MapListKind(:final kind) => mapKindName(l10n, kind),
  MapListNotYet() => l10n.mapListNotYet,
  MapListFailed() => l10n.mapListFailed,
};

/// The text above the first section (design tonal-map.css `.mp-intro`).
class MapListIntro extends StatelessWidget {
  const MapListIntro({super.key, required this.hasKinds});

  /// False while no song is on the map: the list then only says why.
  final bool hasKinds;

  static const _padding = EdgeInsets.fromLTRB(AppSpacing.listSide, 8, AppSpacing.listSide, 12);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: _padding,
      child: Text(
        hasKinds ? l10n.mapListIntro : l10n.mapListIntroNoKinds,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
      ),
    );
  }
}

/// The way to a walk without drawing, also for a screen reader (design tonal-map.js `listHTML`).
class MapListWalkRow extends StatelessWidget {
  const MapListWalkRow({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OptionList(
      children: [
        MergeSemantics(
          child: Semantics(
            button: true,
            child: OptionRow(
              icon: AppIcons.directionsWalk,
              title: l10n.mapWalkButton,
              subtitle: l10n.mapListWalkLine,
              onTap: onTap,
            ),
          ),
        ),
      ],
    );
  }
}

/// The kind's colour, its name, "127 songs · All your Rock songs" and Play (design `.mp-area-h`).
class MapListHeading extends StatelessWidget {
  const MapListHeading({
    super.key,
    required this.place,
    required this.songCount,
    this.shade = 0,
    this.hasStylesApart = false,
    this.onPlay,
  });

  final MapListPlace place;
  final int songCount;

  /// As in [mapKindShades].
  final int shade;

  /// See [mapKindLine].
  final bool hasStylesApart;

  /// Null shows no Play button.
  final VoidCallback? onPlay;

  static const _padding = EdgeInsetsDirectional.fromSTEB(AppSpacing.listSide, 4, 8, 4);
  static const _dotSize = 12.0;
  static const _gap = 12.0;
  static const _lineGap = 2.0;
  static const _playIcon = 32.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = mapListPlaceName(l10n, place);
    String withCount(String line) => l10n.mapListKindMeta(l10n.mapSongs(songCount), line);
    final (dotColor, title, line) = switch (place) {
      MapListKind(:final kind) => (
        MapColors.of(context).ofGenre(kind.genre, shade: shade).base,
        name,
        withCount(mapKindLine(l10n, kind, hasStylesApart: hasStylesApart)),
      ),
      MapListNotYet() => (colors.outline, name, withCount(l10n.mapListNotYetLine)),
      MapListFailed() => (
        colors.outline,
        l10n.mapListFailedTitle(name, songCount),
        l10n.mapListFailedLine,
      ),
    };
    return Padding(
      padding: _padding,
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            child: const SizedBox.square(dimension: _dotSize),
          ),
          const SizedBox(width: _gap),
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                header: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WholeWords(
                      child: Text(
                        title,
                        style: context.appText.groupHeading.copyWith(color: colors.onSurface),
                      ),
                    ),
                    const SizedBox(height: _lineGap),
                    Text(
                      line,
                      style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (onPlay != null)
            IconButton(
              onPressed: onPlay,
              tooltip: l10n.mapListPlayKind(name),
              iconSize: _playIcon,
              color: colors.primary,
              icon: const Icon(AppIcons.playCircle, fill: 1),
            ),
        ],
      ),
    );
  }
}

/// "Show all 127 songs" under a section's first songs, "Show fewer" under all of them.
class MapListMoreButton extends StatelessWidget {
  const MapListMoreButton({
    super.key,
    required this.place,
    required this.songCount,
    required this.isOpen,
    required this.onPressed,
  });

  final MapListPlace place;
  final int songCount;
  final bool isOpen;
  final VoidCallback onPressed;

  static const _padding = EdgeInsets.fromLTRB(20, 8, 20, 4);
  static const _maxLines = 2;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = mapListPlaceName(l10n, place);
    return Padding(
      padding: _padding,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        // Up to ten of these are on the page: a screen reader also says which songs they mean.
        child: Semantics(
          button: true,
          excludeSemantics: true,
          label: isOpen
              ? l10n.mapListShowFewerLabel(name)
              : l10n.mapListShowAllLabel(songCount, name),
          onTap: onPressed,
          child: PillButton(
            style: PillButtonStyle.outline,
            isSmall: true,
            maxLines: _maxLines,
            icon: isOpen ? AppIcons.expandLess : AppIcons.expandMore,
            label: isOpen ? l10n.mapListShowFewer : l10n.mapListShowAll(songCount),
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }
}

/// "Long mixes aren't on the map (15): …", the last line of the list (design `.mp-note`).
class MapListMixesLine extends StatelessWidget {
  const MapListMixesLine({super.key, required this.count});

  final int count;

  static const _iconSize = 18.0;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.info, size: _iconSize, color: color),
          const SizedBox(width: _gap),
          Expanded(
            child: Text(
              AppLocalizations.of(context).mapListMixes(count),
              style: context.appText.note.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
