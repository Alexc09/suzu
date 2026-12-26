import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/genre_name.dart';
import '../../data/logic/labels.dart' show spelledStyleName, styleGroupName;

/// What a search finds the style [label] by, besides its `shownStyleName`: the AI's own name
/// ("Drum n Bass" for "Drum and bass") and its genre.
List<String> styleSearchNames(AppLocalizations l10n, String label) => [
  spelledStyleName(label),
  ...genreSearchNames(l10n, styleGroupName(label)),
];
