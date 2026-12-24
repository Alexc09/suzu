import 'app_localizations.dart';

/// The on-screen name of a genre of the song analysis ("Stage & Screen"), in plain words. Only to
/// show: labels, rules, fixes and backups keep the analysis' own [genre]. A genre without a plain
/// name shows as it is. Never for the genre tag in a song's file, which is the user's own text.
String genreName(AppLocalizations l10n, String genre) => switch (genre) {
  'Brass & Military' => l10n.genreBrass,
  "Children's" => l10n.genreChildren,
  'Folk, World, & Country' => l10n.genreFolk,
  'Funk / Soul' => l10n.genreFunk,
  'Hip Hop' => l10n.genreHipHop,
  'Stage & Screen' => l10n.genreStage,
  _ => genre,
};

/// What a search finds [genre] by: its name on the screen and the analysis' own. None for null.
List<String> genreSearchNames(AppLocalizations l10n, String? genre) =>
    genre == null ? const [] : [genreName(l10n, genre), genre];
