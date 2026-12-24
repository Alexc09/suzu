import '../../core/l10n/app_localizations.dart';
import '../../data/music_map/map_kind.dart';

/// The neighbourhood's name on screen.
String mapKindName(AppLocalizations l10n, MapKind kind) => switch (kind) {
  MapKind.calmPiano => l10n.mapKindCalmPiano,
  MapKind.stringsAndOrchestra => l10n.mapKindStringsAndOrchestra,
  MapKind.filmAndGame => l10n.mapKindFilmAndGame,
  MapKind.ambientAndDrifting => l10n.mapKindAmbientAndDrifting,
  MapKind.softBallads => l10n.mapKindSoftBallads,
  MapKind.jazzAndAcoustic => l10n.mapKindJazzAndAcoustic,
  MapKind.brightPop => l10n.mapKindBrightPop,
  MapKind.danceBeats => l10n.mapKindDanceBeats,
  MapKind.loudRock => l10n.mapKindLoudRock,
};
