import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../data/logic/labels.dart' show shortStyleName;
import '../../data/music_map/map_kind.dart';

/// The icon of a neighbourhood: a style has the icon of its genre.
IconData mapKindIcon(MapKind kind) => switch (kind.genre) {
  'Blues' => AppIcons.nightlight,
  'Brass & Military' => AppIcons.stadium,
  "Children's" => AppIcons.mood,
  'Classical' => AppIcons.piano,
  'Electronic' => AppIcons.graphicEq,
  'Folk, World, & Country' => AppIcons.languageIcon,
  'Funk / Soul' => AppIcons.favorite,
  'Hip Hop' => AppIcons.micExternalOn,
  'Jazz' => AppIcons.nightlife,
  'Latin' => AppIcons.wbTwilight,
  'Pop' => AppIcons.star,
  'Reggae' => AppIcons.waves,
  'Rock' => AppIcons.electricBolt,
  'Stage & Screen' => AppIcons.movie,
  _ => AppIcons.musicNote,
};

/// What a neighbourhood holds, in a few words. [hasStylesApart]: some styles of this genre have a
/// neighbourhood of their own (`MusicMap.hasStylesOf`).
String mapKindLine(AppLocalizations l10n, MapKind kind, {required bool hasStylesApart}) {
  if (kind == MapKind.other) return l10n.mapKindLineOther;
  if (kind.isStyle) return l10n.mapKindLineStyle(shortStyleName(kind.tag));
  return hasStylesApart ? l10n.mapKindLineGenreRest(kind.tag) : l10n.mapKindLineGenre(kind.tag);
}
