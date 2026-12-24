import 'package:flutter/widgets.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../data/music_map/map_kind.dart';
import 'map_kind_names.dart';

/// The icon of a neighbourhood and what it holds, in a few words. A part has the icon of its kind.
({IconData icon, String line}) mapKindLook(AppLocalizations l10n, MapKind kind) => switch (kind) {
  MapKind.calmPiano => (icon: AppIcons.piano, line: l10n.mapKindLineCalmPiano),
  MapKind.stringsAndOrchestra => (
    icon: AppIcons.musicNote,
    line: l10n.mapKindLineStringsAndOrchestra,
  ),
  MapKind.filmAndGame => (icon: AppIcons.movie, line: l10n.mapKindLineFilmAndGame),
  MapKind.ambientAndDrifting => (icon: AppIcons.cloud, line: l10n.mapKindLineAmbientAndDrifting),
  MapKind.softBallads => (icon: AppIcons.favorite, line: l10n.mapKindLineSoftBallads),
  MapKind.jazzAndAcoustic => (icon: AppIcons.nightlife, line: l10n.mapKindLineJazzAndAcoustic),
  MapKind.brightPop => (icon: AppIcons.star, line: l10n.mapKindLineBrightPop),
  MapKind.danceBeats => (icon: AppIcons.graphicEq, line: l10n.mapKindLineDanceBeats),
  MapKind.loudRock => (icon: AppIcons.electricBolt, line: l10n.mapKindLineLoudRock),
  _ => (
    icon: mapKindLook(l10n, kind.base).icon,
    line: l10n.mapKindLinePart(mapKindName(l10n, kind)),
  ),
};
