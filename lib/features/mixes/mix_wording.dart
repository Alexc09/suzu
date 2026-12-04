import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/mix_card.dart' as card;
import 'mixes_view_model.dart';

/// Words for a mix, from [MixView] facts. Kept apart from the widgets so every place names a mix
/// the same way.
extension MixWording on MixView {
  /// "Paper Lanterns, Ember Road & more".
  String namesTitle(AppLocalizations l10n) =>
      l10n.mixesNamesTitle(names.join(l10n.mixesNamesSeparator));

  /// "Energetic · Paper Lanterns, Ember Road & more", also the "Playing from" name.
  String fullTitle(AppLocalizations l10n) =>
      l10n.mixesFullTitle(moodWord(l10n), names.join(l10n.mixesNamesSeparator));

  String moodWord(AppLocalizations l10n) =>
      mood == MixMood.calm ? l10n.mixMoodCalm : l10n.mixMoodEnergetic;

  card.MixMood get cardMood =>
      mood == MixMood.calm ? card.MixMood.calm : card.MixMood.energetic;

  /// "Sounds like J-pop, Trance · mostly Japanese", or null when no guess covers enough songs.
  String? guessLine(AppLocalizations l10n) {
    const shownStyles = 2;
    final styles = styleGuesses
        .take(shownStyles)
        .map((g) => g.displayName)
        .join(l10n.mixesStylesSeparator);
    final language = languageGuesses.firstOrNull?.displayName;
    if (styles.isEmpty && language == null) return null;
    if (language == null) return l10n.mixesGuessStyles(styles);
    if (styles.isEmpty) return l10n.mixesGuessLanguage(language);
    return l10n.mixesGuessStylesAndLanguage(styles, language);
  }
}
