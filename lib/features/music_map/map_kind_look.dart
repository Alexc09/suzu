import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/map_colors.dart';
import '../../data/music_map/map_kind.dart';
import 'map_kind_names.dart';

/// The icon of a neighbourhood: a style has the icon of its genre.
IconData mapKindIcon(MapKind kind) => switch (kind.genre) {
  'Blues' => AppIcons.nightsStay,
  'Brass & Military' => AppIcons.militaryTech,
  "Children's" => AppIcons.toys,
  'Classical' => AppIcons.piano,
  'Electronic' => AppIcons.graphicEq,
  'Folk, World, & Country' => AppIcons.public,
  'Funk / Soul' => AppIcons.album,
  'Hip Hop' => AppIcons.mic,
  'Jazz' => AppIcons.nightlife,
  'Latin' => AppIcons.celebration,
  'Pop' => AppIcons.star,
  'Reggae' => AppIcons.sunny,
  'Rock' => AppIcons.electricBolt,
  'Stage & Screen' => AppIcons.movie,
  _ => AppIcons.musicNote,
};

/// What a neighbourhood holds, in a few words. [hasStylesApart]: some styles of this genre have a
/// neighbourhood of their own (`MusicMap.hasStylesOf`).
String mapKindLine(AppLocalizations l10n, MapKind kind, {required bool hasStylesApart}) {
  if (kind == MapKind.other) return l10n.mapKindLineOther;
  if (kind.isStyle) return l10n.mapKindLineStyle(mapKindName(l10n, kind.base));
  return hasStylesApart ? l10n.mapKindLineGenreRest : l10n.mapKindLineGenre;
}

/// The shade of its genre's colours that each of [kinds], the neighbourhoods of one town, has
/// (`MapColors.ofGenre`): 0 for a genre, 1, 2, 3 and then 1 again for its styles by name.
Map<MapKind, int> mapKindShades(Iterable<MapKind> kinds) {
  final stylesSeen = <String, int>{};
  return {
    for (final kind in kinds.toList()..sort())
      kind: kind.isStyle
          ? 1 +
                (stylesSeen.update(kind.genre, (n) => n + 1, ifAbsent: () => 0) %
                    MapColors.styleShades)
          : 0,
  };
}
