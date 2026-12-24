import '../../core/l10n/app_localizations.dart';
import '../../data/logic/labels.dart' show shortStyleName;
import '../../data/music_map/map_kind.dart';

/// Styles whose word alone does not say what music it is, also because another genre has the same
/// word. Their names carry the genre: "Hardcore (Rock)".
const _unclearStyles = {
  'Abstract',
  'Acid',
  'Acoustic',
  'African',
  'Afrobeat',
  'Avantgarde',
  'Bassline',
  'Beat',
  'Beatdown',
  'Bleep',
  'Boogie',
  'Bounce',
  'Breaks',
  'Conscious',
  'Crust',
  'Cut-up/DJ',
  'Disco',
  'Drone',
  'Dub',
  'Educational',
  'Electro',
  'Ethereal',
  'Experimental',
  'Freestyle',
  'Fusion',
  'Ghetto',
  'Glam',
  'Gospel',
  'Grime',
  'Halftime',
  'Hardcore',
  'Hip Hop',
  'Impressionist',
  'Industrial',
  'Instrumental',
  'Juke',
  'Latin',
  'Leftfield',
  'Lounge',
  'Medieval',
  'Military',
  'Minimal',
  'Mod',
  'Modal',
  'Modern Classical',
  'Neofolk',
  'New Wave',
  'Noise',
  'Nordic',
  'Novelty',
  'Oi',
  'Pacific',
  'Parody',
  'Post-Modern',
  'Psychedelic',
  'Renaissance',
  'Rhythm & Blues',
  'Score',
  'Screw',
  'Ska',
  'Son',
  'Space-Age',
  'Story',
  'Surf',
  'Theme',
  'Tribal',
  'Trip Hop',
  'Twist',
  'Vocal',
};

/// The name of a neighbourhood on the map: a style in the words of the rest of the app, a genre in the
/// map's own plain words. No two neighbourhoods have the same one.
String mapKindName(AppLocalizations l10n, MapKind kind) {
  if (!kind.isStyle) return _genreName(l10n, kind);
  final style = shortStyleName(kind.tag);
  return switch (kind.tag) {
    'Classical---Contemporary' => l10n.mapKindContemporaryClassical,
    'Classical---Modern' => l10n.mapKindModernClassical,
    'Classical---Romantic' => l10n.mapKindRomanticClassical,
    _ when style == kind.genre => l10n.mapKindStyleNamedAsGenre(style),
    _ when _unclearStyles.contains(style) => l10n.mapKindStyleOfGenre(
      style,
      _genreName(l10n, kind.base),
    ),
    _ => style,
  };
}

String _genreName(AppLocalizations l10n, MapKind genre) => switch (genre.tag) {
  'Brass & Military' => l10n.mapKindBrass,
  "Children's" => l10n.mapKindChildren,
  'Folk, World, & Country' => l10n.mapKindFolk,
  'Funk / Soul' => l10n.mapKindFunk,
  'Hip Hop' => l10n.mapKindHipHop,
  'Stage & Screen' => l10n.mapKindStage,
  _ when genre == MapKind.other => l10n.mapKindOther,
  _ => genre.tag,
};
