import '../../../core/l10n/app_localizations.dart';
import '../../../data/music_map/map_kind.dart';

/// What the neighbourhood holds, in a few words.
String mapKindLine(AppLocalizations l10n, MapKind kind) => switch (kind) {
  MapKind.calmPiano => l10n.mapKindLineCalmPiano,
  MapKind.stringsAndOrchestra => l10n.mapKindLineStringsAndOrchestra,
  MapKind.filmAndGame => l10n.mapKindLineFilmAndGame,
  MapKind.ambientAndDrifting => l10n.mapKindLineAmbientAndDrifting,
  MapKind.softBallads => l10n.mapKindLineSoftBallads,
  MapKind.jazzAndAcoustic => l10n.mapKindLineJazzAndAcoustic,
  MapKind.brightPop => l10n.mapKindLineBrightPop,
  MapKind.danceBeats => l10n.mapKindLineDanceBeats,
  MapKind.loudRock => l10n.mapKindLineLoudRock,
};
